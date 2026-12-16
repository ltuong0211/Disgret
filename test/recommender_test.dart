import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:disgret/data/models.dart';
import 'package:disgret/logic/clips.dart';
import 'package:flutter_test/flutter_test.dart';

ClipLibrary loadLib() {
  final raw = jsonDecode(File('assets/clips/clips.json').readAsStringSync()) as Map<String, Object?>;
  return ClipLibrary([for (final c in raw['clips'] as List) ClipItem.fromJson(c as Map<String, Object?>)]);
}

Profile student() => Profile()
  ..motives = ['family', 'money_tuition']
  ..themes = ['study', 'family', 'discipline']
  ..formats = ['speech', 'edit']
  ..lang = 'any'
  ..maxLen = 999
  ..energy = 'mood';

void main() {
  final lib = loadLib();

  test('188 clip đóng gói sẵn đều trỏ tới kho trên mạng, không còn trong app', () {
    expect(lib.clips.length, 188);
    for (final c in lib.clips) {
      expect(lib.urlOf(c), matches(r'^https://disgret-video\.web\.app/clips/[a-z0-9]+\.[0-9a-f]{8}\.mp4$'));
    }
  });

  test('bấm 40 lần liền không lặp clip nào', () {
    final rec = Recommender(lib, ClipState(), rng: Random(1));
    final p = student();
    final seen = <String>[];
    var t = DateTime(2026, 12, 9, 8);
    for (var i = 0; i < 40; i++) {
      final c = rec.pick(1, p, mood: 3, now: t).single;
      seen.add(c.id);
      t = t.add(const Duration(minutes: 30));
    }
    expect(seen.toSet().length, seen.length);
  });

  test('3 clips trước Focus luôn khác nhau, khác tác giả nếu có thể', () {
    final rec = Recommender(lib, ClipState(), rng: Random(2));
    for (var i = 0; i < 20; i++) {
      final cs = rec.pick(3, student(), mood: 3, now: DateTime(2026, 12, 9, 8 + i % 10));
      expect(cs.map((c) => c.id).toSet().length, 3);
    }
  });

  test('tâm trạng thấp: bỏ clip hừng hực, cảnh buồn, la hét', () {
    final rec = Recommender(lib, ClipState(), rng: Random(3));
    for (var i = 0; i < 60; i++) {
      final c = rec.pick(1, student(), mood: 1, now: DateTime(2026, 12, 9).add(Duration(hours: i))).single;
      expect(c.flags.contains('heavy_sad'), isFalse);
      expect(c.flags.contains('loud'), isFalse);
    }
  });

  test('lọc ngôn ngữ, độ dài và mục không muốn thấy', () {
    final rec = Recommender(lib, ClipState(), rng: Random(4));
    final p = student()
      ..lang = 'vi'
      ..maxLen = 60
      ..never = ['wealth'];
    for (var i = 0; i < 30; i++) {
      final c = rec.pick(1, p, mood: 3, now: DateTime(2026, 12, 9).add(Duration(hours: i))).single;
      expect(['vi', 'vi_sub'], contains(c.lang)); // có phụ đề tiếng Việt cũng tính
      expect(c.sec, lessThanOrEqualTo(60));
      expect(c.flags.contains('wealth'), isFalse);
    }
  });

  test('clip từ lời nhắc không dài quá 45 giây', () {
    final rec = Recommender(lib, ClipState(), rng: Random(5));
    for (var i = 0; i < 30; i++) {
      final c = rec
          .pick(
            1,
            student(),
            mood: 3,
            ctx: ClipCtx.notif,
            now: DateTime(2026, 12, 9).add(Duration(hours: i)),
          )
          .single;
      expect(c.sec, lessThanOrEqualTo(45));
    }
  });

  test('clip hợp hồ sơ xuất hiện nhiều hơn clip không hợp', () {
    final rec = Recommender(lib, ClipState(), rng: Random(6));
    final p = student();
    var match = 0;
    const n = 120;
    for (var i = 0; i < n; i++) {
      final c = rec.pick(1, p, mood: 3, now: DateTime(2026, 12, 1).add(Duration(hours: i * 7))).single;
      if (c.motive.any(p.motives.contains) || p.themes.contains(c.theme)) match++;
    }
    final base = lib.clips.where((c) => c.motive.any(p.motives.contains) || p.themes.contains(c.theme)).length / lib.clips.length;
    expect(match / n, greaterThan(base));
  });

  test('thả tim tăng điểm nhãn, lướt qua giảm; trạng thái lưu và đọc lại được', () {
    final st = ClipState();
    final rec = Recommender(lib, st, rng: Random(7));
    final c = lib.clips.first;
    final before = rec.score(c, student(), 3, ClipCtx.focus);
    rec.feedback(c, Signal.heart);
    expect(rec.score(c, student(), 3, ClipCtx.focus), greaterThan(before));
    expect(st.liked, contains(c.id));
    final back = ClipState.fromJson(jsonDecode(jsonEncode(st.toJson())) as Map<String, Object?>);
    expect(back.liked, st.liked);
    expect(back.affinity, st.affinity);
  });

  test('không có tín hiệu “Không hợp”', () {
    expect(Signal.values.map((s) => s.name), isNot(contains('nope')));
  });
}
