// Lấy danh mục clip từ Firebase Realtime Database và tải video từ kho trên mạng.
// Clip đã xem được giữ trong bộ nhớ tạm của app: xem lại không tốn mạng, đầy thì bỏ clip lâu chưa xem nhất.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

const _db = 'https://disgret-video-default-rtdb.asia-southeast1.firebasedatabase.app/catalog';

HttpClient _client() => HttpClient()..connectionTimeout = const Duration(seconds: 10);

/// Danh mục mới dạng JSON nếu khác phiên bản đang dùng. null khi không có gì mới hoặc không hỏi được.
Future<Map<String, Object?>?> fetchCatalog(String current, {String db = _db}) async {
  final http = _client();
  Future<Object?> read(String url) async {
    final res = await (await http.getUrl(Uri.parse(url))).close().timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}', uri: Uri.parse(url));
    return jsonDecode(await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 15)));
  }

  try {
    final version = await read('$db/version.json');
    if (version is! String || version == current) return null;
    final all = await read('$db.json');
    return all is Map<String, Object?> ? all : null;
  } catch (_) {
    return null;
  } finally {
    http.close(force: true);
  }
}

class ClipCache {
  ClipCache(this._dir, {this.maxBytes = 200 * 1024 * 1024});
  static ClipCache instance = ClipCache(() async => Directory('${(await getApplicationCacheDirectory()).path}/clips'));

  final Future<Directory> Function() _dir;
  final int maxBytes;
  final _loading = <String, Future<File>>{};

  /// File video trong máy, tải về nếu chưa có. Ném lỗi khi không tải được.
  Future<File> get(String url) => _loading[url] ??= _get(url).whenComplete(() {
    _loading.remove(url); // không trả Future này ra ngoài, nếu không nó sẽ chờ chính nó
  });

  Future<File> _get(String url) async {
    final dir = await (await _dir()).create(recursive: true);
    final file = File('${dir.path}/${Uri.parse(url).pathSegments.last}');
    if (await file.exists()) {
      await file.setLastModified(DateTime.now());
      return file;
    }
    final part = File('${file.path}.part');
    final http = _client();
    try {
      // Xin bản không nén: video vốn đã nén, và Content-Length của bản gzip không phải cỡ file thật.
      final req = await http.getUrl(Uri.parse(url))
        ..headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}', uri: Uri.parse(url));
      await res.timeout(const Duration(seconds: 20)).pipe(part.openWrite());
      if (res.contentLength >= 0 && await part.length() != res.contentLength) throw HttpException('Tải thiếu', uri: Uri.parse(url));
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    } finally {
      http.close(force: true);
    }
    await _trim(dir, file.path);
    return file;
  }

  Future<void> _trim(Directory dir, String keep) async {
    final files = [
      await for (final f in dir.list())
        if (f is File && f.path.endsWith('.mp4')) (f, await f.stat()),
    ]..sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    var total = files.fold(0, (s, f) => s + f.$2.size);
    for (final (f, st) in files) {
      if (total <= maxBytes) break;
      if (f.uri.pathSegments.last == Uri.file(keep).pathSegments.last) continue;
      await f.delete();
      total -= st.size;
    }
  }
}
