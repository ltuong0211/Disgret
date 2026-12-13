// Nguồn clip trên mạng: database Supabase.
//
// - Bảng `clips` (Postgres) giữ nhãn của từng clip: tiêu đề, chủ đề, động lực, độ dài, tên file video...
// - Bucket Storage `clips` giữ file .mp4. App phát thẳng từ link công khai, không tải cả kho về máy.
//
// App gọi database ở 2 chỗ:
// 1. Lúc mở app: lấy danh sách nhãn (1 lần, nhẹ, ~60 KB) cho bộ gợi ý, rồi lưu bản sao trên máy để lần sau mở nhanh.
// 2. Mỗi lần lướt tới một reel: đọc đúng dòng của clip đó trong bảng `clips` rồi phát video từ Storage.
//
// Chưa điền cấu hình (lib/config.dart) thì [enabled] = false và app dùng clips.json + video trong assets như cũ.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:video_player/video_player.dart';

import '../config.dart';
import 'clips.dart';

class ClipSource {
  ClipSource._();
  static final instance = ClipSource._();

  /// Các cột app cần, khớp với khoá trong clips.json (cột `video` thay cho `file`).
  static const columns = 'id,video,title,author,theme,sport,motive,format,energy,need,lang,sec,moment,flags';
  static const timeout = Duration(seconds: 8);

  final HttpClient _http = HttpClient()..connectionTimeout = const Duration(seconds: 6);

  bool get enabled => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  String get _base => supabaseUrl.endsWith('/') ? supabaseUrl.substring(0, supabaseUrl.length - 1) : supabaseUrl;

  Future<Object?> _getJson(String pathAndQuery) => _send(pathAndQuery).timeout(timeout);

  Future<Object?> _send(String pathAndQuery) async {
    final req = await _http.getUrl(Uri.parse('$_base$pathAndQuery'));
    req.headers.set('apikey', supabaseAnonKey);
    // Khoá anon kiểu cũ là JWT (bắt đầu bằng eyJ) thì gửi kèm Authorization; khoá publishable kiểu mới chỉ cần apikey.
    if (supabaseAnonKey.startsWith('eyJ')) req.headers.set('Authorization', 'Bearer $supabaseAnonKey');
    req.headers.set('Accept', 'application/json');
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) throw HttpException('Supabase ${res.statusCode}: $body');
    return jsonDecode(body);
  }

  /// Toàn bộ nhãn clip đang bật (active = true), dạng dòng JSON để còn lưu bản sao trên máy.
  Future<List<Map<String, Object?>>> fetchAllRows() async {
    final rows = await _getJson('/rest/v1/clips?select=$columns&active=eq.true&order=id.asc') as List;
    return [for (final r in rows) (r as Map).cast<String, Object?>()];
  }

  /// Đọc một clip theo id. Trả về null nếu không có hoặc lỗi mạng (khi đó app dùng nhãn đang có).
  Future<ClipItem?> fetchOne(String id) async {
    if (!enabled) return null;
    try {
      final rows = await _getJson('/rest/v1/clips?select=$columns&id=eq.${Uri.encodeQueryComponent(id)}&limit=1') as List;
      if (rows.isEmpty) return null;
      return ClipItem.fromJson((rows.first as Map).cast<String, Object?>());
    } catch (_) {
      return null;
    }
  }

  /// Link công khai của file video trong bucket.
  String videoUrl(ClipItem c) => '$_base/storage/v1/object/public/$supabaseClipBucket/${Uri.encodeComponent(c.video)}';

  /// Bộ phát cho clip: từ Supabase nếu đã cấu hình, không thì từ assets.
  VideoPlayerController controllerFor(ClipItem c) =>
      enabled ? VideoPlayerController.networkUrl(Uri.parse(videoUrl(c))) : VideoPlayerController.asset(c.file);

  /// Đọc dòng mới nhất của clip trong database rồi khởi tạo bộ phát.
  /// Lỗi khởi tạo thì giải phóng bộ phát và ném lỗi ra.
  Future<(ClipItem, VideoPlayerController)> prepare(ClipItem c) async {
    final fresh = await fetchOne(c.id) ?? c;
    final vc = controllerFor(fresh);
    try {
      await vc.initialize();
    } catch (_) {
      await vc.dispose();
      rethrow;
    }
    return (fresh, vc);
  }
}
