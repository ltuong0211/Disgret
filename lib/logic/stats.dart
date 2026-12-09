// Số liệu cho Phân tích: chỉ tính ngày đã qua (và hôm nay), chỉ các thói quen đến hạn ngày đó.
import '../data/day.dart';
import '../data/models.dart';
import '../data/store.dart';

class DayStat {
  DayStat(this.day, this.due, this.done);
  final DateTime day;
  final int due;
  final int done;
  double get rate => due == 0 ? 0 : done / due;
  bool get perfect => due > 0 && done == due;
}

class HabitStat {
  HabitStat(this.habit, this.due, this.done, this.missedWeekend);
  final Habit habit;
  final int due;
  final int done;
  final int missedWeekend;
  double get rate => due == 0 ? 0 : done / due;
}

class RangeStat {
  RangeStat(this.days, this.habits, this.focusMinutes);
  final List<DayStat> days;
  final List<HabitStat> habits;
  final int focusMinutes;

  int get due => days.fold(0, (a, d) => a + d.due);
  int get done => days.fold(0, (a, d) => a + d.done);
  double get rate => due == 0 ? 0 : done / due;
  int get perfect => days.where((d) => d.perfect).length;
  int get longestStreak {
    var best = 0, cur = 0;
    for (final d in days) {
      if (d.due == 0) continue;
      cur = d.done > 0 ? cur + 1 : 0;
      if (cur > best) best = cur;
    }
    return best;
  }

  /// Tỉ lệ theo thứ (1 = Thứ Hai).
  Map<int, double> byWeekday() {
    final due = <int, int>{}, done = <int, int>{};
    for (final d in days) {
      due[d.day.weekday] = (due[d.day.weekday] ?? 0) + d.due;
      done[d.day.weekday] = (done[d.day.weekday] ?? 0) + d.done;
    }
    return {
      for (final w in due.keys)
        if (due[w]! > 0) w: done[w]! / due[w]!,
    };
  }
}

RangeStat statRange(AppState s, DateTime from, DateTime to) {
  final last = to.isAfter(s.today) ? s.today : to;
  final days = <DayStat>[];
  final hs = <String, List<int>>{}; // id -> [due, done, missedWeekend]
  for (var d = from; !d.isAfter(last); d = addDays(d, 1)) {
    final k = keyOf(d);
    var due = 0, done = 0;
    for (final h in s.habits) {
      if (!h.onWeekday(d.weekday) || k.compareTo(h.startKey) < 0) continue;
      if (h.archived && !(s.ticks[h.id]?.isNotEmpty ?? false)) continue;
      due++;
      final t = s.isTicked(h, k);
      if (t) done++;
      final e = hs.putIfAbsent(h.id, () => [0, 0, 0]);
      e[0]++;
      if (t) e[1]++;
      if (!t && d.weekday >= 6) e[2]++;
    }
    days.add(DayStat(d, due, done));
  }
  final fromMs = DateTime(from.year, from.month, from.day, 3);
  final toMs = DateTime(last.year, last.month, last.day + 1, 3);
  final focus = s.focusLogs.where((l) => !l.start.isBefore(fromMs) && l.start.isBefore(toMs)).fold(0, (a, l) => a + l.done);
  return RangeStat(
    days,
    [
      for (final h in s.habits)
        if (hs[h.id] != null) HabitStat(h, hs[h.id]![0], hs[h.id]![1], hs[h.id]![2]),
    ]..sort((a, b) => b.rate.compareTo(a.rate)),
    focus,
  );
}

/// Số ngày đã có dữ liệu (từ thói quen đầu tiên). Dizzy chỉ nhận xét khi đủ 14 ngày.
int daysTracked(AppState s) {
  if (s.habits.isEmpty) return 0;
  final first = s.habits.map((h) => h.startKey).reduce((a, b) => a.compareTo(b) < 0 ? a : b);
  return s.today.difference(parseKey(first)).inDays + 1;
}

String pct(double r) => '${(r * 100).round()}%';

/// Nhận xét ngắn, chỉ dựa trên số liệu thật.
List<String> comments(RangeStat r) {
  final out = <String>[];
  final wd = r.byWeekday();
  if (wd.length >= 4) {
    final sorted = wd.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = sorted.first, worst = sorted.last;
    if (best.value - worst.value >= .2) {
      out.add('Bạn làm tốt nhất vào ${weekdayLong[best.key - 1]} (${pct(best.value)}).');
      out.add('Hay hụt vào ${weekdayLong[worst.key - 1]} (chỉ ${pct(worst.value)}).');
    } else {
      out.add('Các ngày trong tuần khá đều nhau, quanh ${pct(r.rate)}. Giữ nhịp này nhé.');
    }
  }
  if (r.habits.isNotEmpty) {
    final top = r.habits.first;
    if (top.rate >= .7) out.add('${top.habit.name} đạt ${pct(top.rate)} (${top.done}/${top.due} ngày). Thói quen vững nhất của bạn.');
    final low = r.habits.last;
    if (low != top && low.rate < .6) {
      out.add('${low.habit.name} mới đạt ${pct(low.rate)} (${low.done}/${low.due} ngày).');
    }
  }
  final s = suggestion(r);
  if (s != null) out.add('Gợi ý: ${s.$2}');
  return out;
}

/// Gợi ý cho thói quen yếu nhất: dùng bản nhỏ, hoặc bỏ cuối tuần nếu hụt chủ yếu vào cuối tuần.
(Habit, String)? suggestion(RangeStat r) {
  if (r.habits.length < 2) return null;
  final low = r.habits.last;
  if (low.rate >= .6) return null;
  final missed = low.due - low.done;
  if (missed > 0 && low.missedWeekend / missed >= .6 && low.habit.days.length == 7) {
    return (low.habit, 'chỉ đặt ${low.habit.name} vào ngày thường để giữ chuỗi, đỡ nản.');
  }
  if (low.habit.small.isNotEmpty) return (low.habit, 'hôm bận, làm bản nhỏ “${low.habit.small}” cho ${low.habit.name} cũng được tick.');
  return (low.habit, 'thêm bản nhỏ cho ${low.habit.name} (ví dụ 10 phút) để ngày bận vẫn giữ được.');
}
