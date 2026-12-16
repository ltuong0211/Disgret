import 'dart:convert';
import 'dart:io';

import 'package:disgret/data/store.dart';
import 'package:disgret/logic/clip_store.dart';
import 'package:disgret/logic/clips.dart';
import 'package:flutter_test/flutter_test.dart';

// Realtime Database bỏ hẳn ô null và danh sách rỗng, nên dữ liệu thật có thể thiếu sport, motive, flags.
Map<String, Object?> row(String id) => {
  'id': id, 'file': 'clips/$id.mp4', 'title': id, 'author': '—', 'theme': 'study', 'format': 'speech',
  'energy': 'warm', 'need': 'push', 'lang': 'vi', 'sec': 20, 'moment': ['start'],
};
Map<String, Object?> catalog(String version, List<String> ids) => {
  'version': version, 'base': 'https://kho.example/', 'clips': {for (final id in ids) id: row(id)},
};

void main() {
  late HttpServer server;
  late Directory dir;
  late String url;
  late List<String> hits;
  late void Function(HttpRequest) reply;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('kho');
    server = await HttpServer.bind('127.0.0.1', 0);
    url = 'http://127.0.0.1:${server.port}/';
    hits = [];
    reply = (r) => r.response
      ..add(List.filled(1000, 7))
      ..close();
    server.listen((r) {
      hits.add(r.uri.path);
      reply(r);
    });
  });
  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });
  ClipCache cache({int max = 1 << 20}) => ClipCache(() async => dir, maxBytes: max);
  List<String> saved() => [for (final f in dir.listSync()) f.uri.pathSegments.last]..sort();

  group('danh mục', () {
    test('đọc được clip thiếu sport, motive, flags', () {
      final lib = ClipLibrary.fromCatalog(catalog('v1', ['k1']))!;
      expect(lib.clips.single.sport, isNull);
      expect([...lib.clips.single.motive, ...lib.clips.single.flags], isEmpty);
      expect(lib.urlOf(lib.clips.single), 'https://kho.example/clips/k1.mp4');
    });
    test('clip hỏng bị bỏ qua, clip tốt vẫn dùng được', () {
      final j = jsonDecode(jsonEncode(catalog('v1', ['k1']))) as Map<String, Object?>;
      (j['clips'] as Map)['k2'] = {'id': 'k2'};
      (j['clips'] as Map)['k3'] = {...row('k3'), 'energy': 'lạ'};
      (j['clips'] as Map)['k4'] = 'hỏng';
      expect([for (final c in ClipLibrary.fromCatalog(j)!.clips) c.id], ['k1']);
    });
    test('danh mục không dùng được thì trả về null', () {
      for (final j in [null, 'x', <String, Object?>{}, catalog('v1', []), {...catalog('v1', ['k1']), 'base': 'http://khong-an-toan/'}]) {
        expect(ClipLibrary.fromCatalog(j), isNull);
      }
    });
    test('phiên bản mới thì lấy danh mục mới, không đổi thì chỉ hỏi phiên bản', () async {
      reply = (r) => r.response
        ..write(jsonEncode(r.uri.path.endsWith('version.json') ? 'v2' : catalog('v2', ['n1', 'n2'])))
        ..close();
      expect((await fetchCatalog('v1', db: '${url}catalog'))!['version'], 'v2');
      hits.clear();
      expect(await fetchCatalog('v2', db: '${url}catalog'), isNull);
      expect(hits, ['/catalog/version.json']);
    });
    test('mất mạng hoặc máy chủ báo lỗi thì trả về null', () async {
      reply = (r) => r.response
        ..statusCode = 401
        ..close();
      expect(await fetchCatalog('v1', db: '${url}catalog'), isNull);
      await server.close(force: true);
      expect(await fetchCatalog('v1', db: '${url}catalog'), isNull);
    });
  });

  test('app đổi sang danh mục mới rồi mở lại vẫn còn, không cần mạng', () async {
    final s = AppState(persist: false)..library = ClipLibrary([ClipItem.tryParse(row('cu'))!], version: 'v1');
    s.rec; // bộ gợi ý đã tạo với danh mục cũ
    final file = File('${dir.path}/catalog.json');
    await s.refreshLibrary(file, fetch: (v) async => v == 'v1' ? catalog('v2', ['moi']) : null);
    expect([for (final c in s.rec.pick(1, s.profile)) c.id], ['moi']);
    expect((await AppState.savedLibrary(file))!.version, 'v2');
  });
  test('danh mục đã lưu bị hỏng thì bỏ qua', () async {
    final file = File('${dir.path}/catalog.json')..writeAsStringSync('{hỏng');
    expect(await AppState.savedLibrary(file), isNull);
  });

  group('giữ clip trong máy', () {
    test('xem lại không tải lại', () async {
      final c = cache();
      expect(await (await c.get('${url}a.mp4')).length(), 1000);
      await c.get('${url}a.mp4');
      expect(hits, ['/a.mp4']);
    });
    // Firebase Hosting nén cả video khi app nhận gzip, và Content-Length khi đó là cỡ đã nén.
    test('máy chủ biết nén gzip vẫn tải được đủ clip', () async {
      reply = (r) {
        final zip = (r.headers.value('accept-encoding') ?? '').contains('gzip');
        final body = zip ? gzip.encode(List.filled(1000, 7)) : List.filled(1000, 7);
        if (zip) r.response.headers.set('content-encoding', 'gzip');
        r.response
          ..contentLength = body.length
          ..add(body)
          ..close();
      };
      expect(await (await cache().get('${url}a.mp4')).readAsBytes(), List.filled(1000, 7));
    });
    test('hai nơi cùng cần một clip thì chỉ tải một lần', () async {
      final c = cache();
      await Future.wait([c.get('${url}a.mp4'), c.get('${url}a.mp4')]);
      expect(hits, ['/a.mp4']);
    });
    test('tải lỗi thì báo lỗi, không để lại file dở, lần sau tải lại được', () async {
      final c = cache();
      final ok = reply;
      reply = (r) => r.response
        ..statusCode = 404
        ..close();
      await expectLater(c.get('${url}a.mp4'), throwsA(isA<HttpException>()));
      expect(saved(), isEmpty);
      reply = ok;
      expect(await (await c.get('${url}a.mp4')).length(), 1000);
    });
    test('đứt mạng giữa chừng thì không giữ file thiếu', () async {
      reply = (r) async {
        final s = await r.response.detachSocket(writeHeaders: false);
        s.add(utf8.encode('HTTP/1.1 200 OK\r\nContent-Length: 1000\r\n\r\nthieu'));
        await s.flush();
        s.destroy();
      };
      await expectLater(cache().get('${url}a.mp4'), throwsA(anything));
      expect(saved(), isEmpty);
    });
    test('quá dung lượng thì bỏ clip lâu chưa xem nhất, giữ clip vừa xem', () async {
      final c = cache(max: 2500);
      final old = DateTime.now().subtract(const Duration(days: 2));
      await (await c.get('${url}a.mp4')).setLastModified(old);
      await (await c.get('${url}b.mp4')).setLastModified(old.add(const Duration(days: 1)));
      await c.get('${url}a.mp4'); // xem lại a, nên b thành clip lâu chưa xem nhất
      await c.get('${url}c.mp4');
      expect(saved(), ['a.mp4', 'c.mp4']);
    });
  });
}
