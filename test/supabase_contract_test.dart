// Kiểm tra phần gọi Supabase bằng một máy chủ giả trên máy (giống REST API của Supabase).
// Chạy riêng:
//   flutter test test/supabase_contract_test.dart \
//     --dart-define=SUPABASE_URL=http://127.0.0.1:54329 --dart-define=SUPABASE_ANON_KEY=test-anon-key
// Không truyền --dart-define thì bộ test này tự bỏ qua.
import 'dart:convert';
import 'dart:io';

import 'package:disgret/data/store.dart';
import 'package:disgret/logic/clip_source.dart';
import 'package:disgret/logic/clips.dart';
import 'package:disgret/ui/focus/reel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> row(String id, {String title = 'Tiêu đề', int sec = 20}) => {
  'id': id,
  'video': '$id.mp4',
  'title': title,
  'author': '—',
  'theme': 'study',
  'sport': null,
  'motive': ['career'],
  'format': 'speech',
  'energy': 'warm',
  'need': 'push',
  'lang': 'vi',
  'sec': sec,
  'moment': ['start'],
  'flags': <String>[],
};

void main() {
  // Tạo ClipSource (và HttpClient thật của nó) trước khi flutter_test cài HttpClient giả trả 400.
  ClipSource.instance;
  // Chỉ chạy khi trỏ vào server giả trên máy (127.0.0.1), không bao giờ gọi Supabase thật.
  final skip = !const String.fromEnvironment('SUPABASE_URL').startsWith('http://127.0.0.1');
  HttpServer? server;
  final hits = <String>[]; // id được hỏi từng dòng
  final db = {
    for (final id in ['a1', 'a2', 'a3']) id: row(id),
  };

  setUpAll(() async {
    if (skip) return;
    final port = Uri.parse(const String.fromEnvironment('SUPABASE_URL')).port;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    server!.listen((req) async {
      final q = req.uri.queryParameters;
      final ok = req.headers.value('apikey') == const String.fromEnvironment('SUPABASE_ANON_KEY');
      if (!ok) {
        req.response.statusCode = 401;
      } else if (req.uri.path == '/rest/v1/clips') {
        expect(q['select'], ClipSource.columns);
        final id = q['id'];
        List<Map<String, Object?>> out;
        if (id != null) {
          final key = id.replaceFirst('eq.', '');
          hits.add(key);
          out = [if (db[key] != null) db[key]!];
        } else {
          expect(q['active'], 'eq.true');
          out = db.values.toList();
        }
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(out));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });
  });

  tearDownAll(() async => server?.close(force: true));

  test('lấy toàn bộ nhãn clip từ bảng clips', () async {
    final rows = await ClipSource.instance.fetchAllRows();
    expect(rows.map((r) => r['id']), ['a1', 'a2', 'a3']);
    final lib = ClipLibrary.fromRows(rows);
    expect(lib.byId['a2']!.video, 'a2.mp4');
  }, skip: skip);

  test('đọc một clip theo id, id không có thì trả null', () async {
    db['a1'] = row('a1', title: 'Tiêu đề mới sửa trên database');
    final c = await ClipSource.instance.fetchOne('a1');
    expect(c!.title, 'Tiêu đề mới sửa trên database');
    expect(await ClipSource.instance.fetchOne('khong-co'), isNull);
  }, skip: skip);

  test('link video trỏ vào bucket công khai', () {
    final c = ClipItem.fromJson(row('k001'));
    expect(ClipSource.instance.videoUrl(c), '${const String.fromEnvironment('SUPABASE_URL')}/storage/v1/object/public/clips/k001.mp4');
  }, skip: skip);

  test('AppState cập nhật kho clip từ database, giữ lịch sử xem', () async {
    final s = AppState(persist: false)..library = ClipLibrary.fromRows([row('cu')]);
    s.clipState.liked.add('a2');
    expect(await s.refreshLibrary(), isTrue);
    expect(s.library!.clips.map((c) => c.id), ['a1', 'a2', 'a3']);
    expect(s.clipState.liked, {'a2'});
    expect(
      s.rec.pick(
        1,
        s.profile
          ..lang = 'any'
          ..maxLen = 999,
      ),
      hasLength(1),
    );
  }, skip: skip);

  testWidgets('mỗi lần lướt tới một reel, app hỏi database đúng clip đó', (t) async {
    hits.clear();
    final s = AppState(persist: false)..library = ClipLibrary.fromRows(db.values.toList());
    var done = false;
    await t.pumpWidget(
      AppScope(
        state: s,
        child: MaterialApp(
          home: ReelScreen(clips: s.library!.clips, onDone: () => done = true),
        ),
      ),
    );
    // Máy test không có trình phát video thật, nên lướt bằng nút "Clip tiếp" (mũi tên).
    Future<void> settle() async {
      for (var k = 0; k < 20; k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
    }

    await settle();
    expect(hits, ['a1']);
    await t.tap(find.byIcon(Icons.arrow_forward));
    await settle();
    expect(hits, ['a1', 'a2']);
    await t.tap(find.byIcon(Icons.arrow_forward));
    await settle();
    expect(hits, ['a1', 'a2', 'a3']);
    await t.tap(find.byIcon(Icons.arrow_forward));
    await t.pump();
    expect(done, isTrue);
    // Cho bộ đếm giữ kết nối (keep-alive 15 giây) của HttpClient chạy hết.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 16));
  }, skip: skip);
}
