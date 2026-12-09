import 'package:disgret/data/day.dart';
import 'package:disgret/data/models.dart';
import 'package:disgret/data/store.dart';
import 'package:disgret/logic/ics.dart';
import 'package:disgret/logic/reminders.dart';
import 'package:disgret/logic/stats.dart';
import 'package:flutter_test/flutter_test.dart';

AppState at(DateTime t) => AppState(clock: () => t, persist: false)
  ..profile.onboarded = true
  ..profile.notifAllowed = true;

void main() {
  test('ngày khoá lúc 03:00', () {
    expect(keyOf(dayOf(DateTime(2026, 12, 10, 2, 59))), '2026-12-09');
    expect(keyOf(dayOf(DateTime(2026, 12, 10, 3, 0))), '2026-12-10');
  });

  test('chỉ tick được hôm nay; ngày hoàn hảo +10', () {
    final s = at(DateTime(2026, 12, 9, 10));
    final h = Habit(id: 'h', name: 'Đọc sách', startKey: '2026-12-01');
    s.addHabit(h);
    s.toggleHabit(h);
    expect(s.isTicked(h, '2026-12-09'), isTrue);
    expect(s.pearls, 1 + 10);
    s.toggleHabit(h);
    expect(s.pearls, 10); // bỏ tick trừ 1, không trừ thưởng ngày hoàn hảo
  });

  test('tâm trạng thấp: giọng nhẹ, mức nhắc giảm', () {
    final s = at(DateTime(2026, 12, 9, 8))
      ..profile.tone = 'direct'
      ..profile.level = 'hard';
    s.setMood('2026-12-08', Mood(score: 2));
    expect(s.toneToday, 'gentle');
    expect(s.levelToday, 'mid');
    s.setMood('2026-12-08', Mood(score: 4));
    expect(s.toneToday, 'direct');
    expect(s.levelToday, 'hard');
  });

  test('lời nhắc: không trong giờ bận, không trong giờ im lặng, tối đa 3 bước mỗi việc', () {
    final s = at(DateTime(2026, 12, 9, 7, 30))..profile.level = 'hard';
    s.events.add(CalEvent(id: 'e', title: 'Học trên trường', days: [3], start: 8 * 60, end: 11 * 60 + 30, fromKey: '2026-12-01'));
    s.addTask(Task(id: 't', title: 'Nộp bài Toán', dueKey: '2026-12-09', minutes: 30));
    final plans = planDay(s);
    for (final p in plans.where((p) => p.id >= 10 && p.id < 100)) {
      final m = p.at.hour * 60 + p.at.minute;
      expect(m >= 8 * 60 && m < 11 * 60 + 30, isFalse, reason: 'nhắc trong giờ học ${clock(p.at)}');
      expect(isQuiet(m), isFalse);
    }
    expect(plans.where((p) => p.id >= 10 && p.id < 100).length, lessThanOrEqualTo(3));
    expect(plans.any((p) => p.body.contains('15 phút nữa')), isTrue);
  });

  test('đang Focus: không nhắc việc', () {
    final s = at(DateTime(2026, 12, 9, 13));
    s.addTask(Task(id: 't', title: 'Sửa slide', dueKey: '2026-12-09'));
    expect(planDay(s, inFocus: true).where((p) => p.id >= 10 && p.id < 100), isEmpty);
  });

  test('đọc file .ics lặp hằng tuần', () {
    const ics =
        'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nSUMMARY:Tư duy tính toán\r\nDTSTART:20260907T073000\r\nDTEND:20260907T093000\r\n'
        'RRULE:FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261231T000000Z\r\nLOCATION:B4-201\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n';
    final evs = parseIcs(ics);
    expect(evs, hasLength(1));
    expect(evs.single.days, [1, 3]);
    expect(evs.single.start, 450);
    expect(evs.single.place, 'B4-201');
  });

  test('phân tích tuần: tỉ lệ, ngày hoàn hảo, chuỗi', () {
    final s = at(DateTime(2026, 12, 9, 20));
    final h = Habit(id: 'h', name: 'Đọc sách', startKey: '2026-12-01');
    s.habits.add(h);
    s.ticks['h'] = {'2026-12-07', '2026-12-08', '2026-12-09'};
    final r = statRange(s, DateTime(2026, 12, 7), DateTime(2026, 12, 13));
    expect(r.due, 3); // chỉ tính tới hôm nay
    expect(r.rate, 1.0);
    expect(r.perfect, 3);
    expect(r.longestStreak, 3);
  });

  test('lưu và đọc lại toàn bộ trạng thái', () {
    final s = at(DateTime(2026, 12, 9, 10));
    s.addHabit(Habit(id: 'h', name: 'Uống nước', startKey: '2026-12-09'));
    s.addTask(Task(id: 't', title: 'Mua giấy', dueKey: '2026-12-09'));
    s.setMood('2026-12-08', Mood(score: 4, reasons: ['Ngủ đủ'], text: 'Vui'));
    final s2 = at(DateTime(2026, 12, 9, 10))..fromJson(s.toJson());
    expect(s2.habits.single.name, 'Uống nước');
    expect(s2.tasks.single.title, 'Mua giấy');
    expect(s2.moods['2026-12-08']!.text, 'Vui');
  });
}
