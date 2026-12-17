// Thói quen: bảng tuần (chỉ tick hôm nay), cả tháng, tâm trạng tháng; Phân tích Tuần/Tháng/Năm.
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/day.dart';
import '../../data/models.dart';
import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/reminders.dart';
import '../../logic/stats.dart';
import '../../theme.dart';
import '../home/home.dart';
import '../mood/mood.dart';
import '../widgets/common.dart';

class HabitsTab extends StatefulWidget {
  const HabitsTab({super.key});
  @override
  State<HabitsTab> createState() => _HabitsTabState();
}

class _HabitsTabState extends State<HabitsTab> {
  int seg = 0;
  int weekOffset = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Lbl('Thói quen và thống kê'),
                    Text('Thói quen', style: context.tx.headlineMedium),
                  ],
                ),
              ),
              SmallButton('Thêm', icon: Icons.add, filled: true, onPressed: () => showHabitSheet(context)),
            ],
          ),
          const SizedBox(height: 12),
          Segmented(items: const ['Bảng tháng', 'Phân tích'], index: seg, onChanged: (v) => setState(() => seg = v)),
          const SizedBox(height: 14),
          if (seg == 0) ..._board(context) else const AnalyticsView(),
        ],
      ),
    );
  }

  List<Widget> _board(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final end = addDays(app.today, weekOffset * 7);
    final days = [for (var i = 6; i >= 0; i--) addDays(end, -i)];
    final monthStart = DateTime(app.today.year, app.today.month, 1);
    final month = statRange(app, monthStart, app.today);
    final habits = app.activeHabits;
    return [
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Tháng ${end.month}, ${end.year}', style: context.tx.titleMedium)),
                IconButton(tooltip: 'Tuần trước', onPressed: () => setState(() => weekOffset--), icon: const Icon(Icons.chevron_left)),
                Text('${days.first.day} – ${days.last.day}/${days.last.month}', style: context.tx.bodySmall),
                IconButton(tooltip: 'Tuần sau', onPressed: weekOffset < 0 ? () => setState(() => weekOffset++) : null, icon: const Icon(Icons.chevron_right)),
              ],
            ),
            Row(
              children: [
                const SizedBox(width: 92),
                for (final d in days)
                  Expanded(
                    child: Column(
                      children: [
                        Text(weekdayShort[d.weekday - 1], style: context.tx.labelSmall),
                        Text('${d.day}', style: context.tx.bodySmall?.copyWith(fontWeight: keyOf(d) == app.todayK ? FontWeight.w800 : null)),
                      ],
                    ),
                  ),
                const SizedBox(width: 34),
              ],
            ),
            const SizedBox(height: 6),
            if (habits.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Chưa có thói quen. Bấm Thêm để tạo.', style: context.tx.bodySmall),
              ),
            for (final h in habits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: InkWell(
                        onTap: () => showHabitSheet(context, edit: h),
                        child: Text(
                          h.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.tx.bodySmall?.copyWith(color: t.ink, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    for (final d in days) Expanded(child: Center(child: _cell(context, h, d))),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${month.habits.where((x) => x.habit.id == h.id).map((x) => x.done).firstOrNull ?? 0}',
                        textAlign: TextAlign.right,
                        style: context.tx.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _legend(context, t.green, 'Đã làm'),
                _legend(context, t.cell, 'Chưa làm'),
                _legend(context, Colors.transparent, 'Hôm nay, chạm để tick', ring: t.ring),
              ],
            ),
            const SizedBox(height: 8),
            InfoLine(Icons.lock_clock_outlined, 'Chỉ tick được hôm nay. Ngày khoá lúc 03:00 sáng hôm sau.'),
          ],
        ),
      ),
      const SizedBox(height: 12),
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cả tháng ${app.today.month}', style: context.tx.titleMedium),
            const SizedBox(height: 8),
            for (final hs in month.habits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(hs.habit.name, style: context.tx.bodyMedium)),
                        Text('${hs.done}/${hs.due} ngày', style: context.tx.bodySmall),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: hs.rate, minHeight: 6, color: t.green, backgroundColor: t.cell),
                    ),
                  ],
                ),
              ),
            if (month.habits.isEmpty) Text('Chưa có số liệu tháng này.', style: context.tx.bodySmall),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const MoodMonthCard(),
    ];
  }

  Widget _legend(BuildContext context, Color c, String l, {Color? ring}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: ring == null ? null : Border.all(color: ring, width: 2),
        ),
      ),
      const SizedBox(width: 4),
      Text(l, style: context.tx.bodySmall),
    ],
  );

  Widget _cell(BuildContext context, Habit h, DateTime d) {
    final app = context.app;
    final t = context.tok;
    final k = keyOf(d);
    final isToday = k == app.todayK;
    if (!h.onWeekday(d.weekday) || k.compareTo(h.startKey) < 0) {
      return Text('–', style: context.tx.bodySmall);
    }
    final done = app.isTicked(h, k);
    final n = isToday && h.goal > 1 && !done ? app.countOf(h) : 0;
    final box = Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: done ? t.green : t.cell,
        shape: BoxShape.circle,
        border: isToday && !done ? Border.all(color: t.ring, width: 2) : null,
      ),
      child: done
          ? const Icon(Icons.check, size: 15, color: Colors.white)
          : n > 0
          ? Center(
              child: Text(
                '$n',
                style: context.tx.bodySmall?.copyWith(fontSize: 11, height: 1, fontWeight: FontWeight.w800, color: t.green),
              ),
            )
          : null,
    );
    if (!isToday) return Semantics(label: '${h.name} ${shortDate(d)}: ${done ? 'đã làm' : 'chưa làm'}', child: box);
    return Semantics(
      button: true,
      label:
          '${h.name} hôm nay: ${done
              ? 'đã làm, chạm để bỏ'
              : h.goal > 1
              ? '$n/${h.goal}, chạm để thêm 1'
              : 'chạm để tick'}',
      child: InkResponse(
        onTap: () => app.toggleHabit(h),
        radius: 20,
        child: Padding(padding: const EdgeInsets.all(6), child: box),
      ),
    );
  }
}

class MoodMonthCard extends StatefulWidget {
  const MoodMonthCard({super.key});
  @override
  State<MoodMonthCard> createState() => _MoodMonthCardState();
}

class _MoodMonthCardState extends State<MoodMonthCard> {
  String? sel;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final first = DateTime(app.today.year, app.today.month, 1);
    final daysIn = DateTime(first.year, first.month + 1, 0).day;
    final pts = <int, int>{};
    for (var i = 1; i <= daysIn; i++) {
      final m = app.moods[keyOf(DateTime(first.year, first.month, i))];
      if (m != null) pts[i] = m.score;
    }
    final asked = min(app.today.day - 1, daysIn);
    final selMood = sel == null ? null : app.moods[sel];
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tâm trạng tháng ${first.month}', style: context.tx.titleMedium),
                    Text('Mỗi sáng Dizzy hỏi về ngày hôm qua', style: context.tx.bodySmall),
                  ],
                ),
              ),
              SmallButton('Ghi', icon: Icons.edit_outlined, onPressed: () => openMoodAsk(context)),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth - 28;
              return GestureDetector(
                onTapUp: (d) {
                  final day = ((d.localPosition.dx - 28) / w * (daysIn - 1)).round() + 1;
                  var best = -1;
                  for (final k in pts.keys) {
                    if (best < 0 || (k - day).abs() < (best - day).abs()) best = k;
                  }
                  if (best > 0) setState(() => sel = keyOf(DateTime(first.year, first.month, best)));
                },
                child: SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: CustomPaint(painter: _MoodPainter(pts, daysIn, t, sel == null ? null : parseKey(sel!).day)),
                ),
              );
            },
          ),
          if (selMood != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                MoodFace(selMood.score, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${shortDate(parseKey(sel!))} · ${moodLabels[selMood.score - 1]}'
                    '${selMood.text.isNotEmpty ? ' “${selMood.text}”' : (selMood.reasons.isNotEmpty ? ' · ${selMood.reasons.join(', ')}' : '')}',
                    style: context.tx.bodySmall?.copyWith(color: t.ink),
                  ),
                ),
                IconButton(
                  tooltip: 'Sửa',
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => openMoodAsk(context, dayKey: sel),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Text('Chạm một điểm để xem lý do bạn ghi. Đã ghi ${pts.length}/$asked ngày. Dizzy chỉ nhận xét khi đủ 14 ngày.', style: context.tx.bodySmall),
        ],
      ),
    );
  }
}

class _MoodPainter extends CustomPainter {
  _MoodPainter(this.pts, this.daysIn, this.t, this.sel);
  final Map<int, int> pts;
  final int daysIn;
  final Tok t;
  final int? sel;

  @override
  void paint(Canvas c, Size s) {
    const left = 28.0, bottom = 18.0;
    final w = s.width - left, h = s.height - bottom - 6;
    final grid = Paint()..color = t.line;
    for (var v = 1; v <= 5; v++) {
      final y = 6 + h - (v - 1) / 4 * h;
      c.drawLine(Offset(left, y), Offset(s.width, y), grid);
    }
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (final d in [1, 8, 15, 22, 29]) {
      if (d > daysIn) continue;
      tp.text = TextSpan(
        text: '$d',
        style: TextStyle(fontSize: 10, color: t.slate),
      );
      tp.layout();
      tp.paint(c, Offset(left + (d - 1) / (daysIn - 1) * w - tp.width / 2, s.height - 14));
    }
    for (final (v, l) in [(5, '☺'), (1, '☹')]) {
      tp.text = TextSpan(
        text: l,
        style: TextStyle(fontSize: 14, color: t.slate),
      );
      tp.layout();
      tp.paint(c, Offset(4, 6 + h - (v - 1) / 4 * h - 9));
    }
    Offset at(int d, int v) => Offset(left + (d - 1) / (daysIn - 1) * w, 6 + h - (v - 1) / 4 * h);
    final keys = pts.keys.toList()..sort();
    final line = Paint()
      ..color = t.pri
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (var i = 1; i < keys.length; i++) {
      if (keys[i] - keys[i - 1] > 1) continue; // không nối qua ngày trống
      c.drawLine(at(keys[i - 1], pts[keys[i - 1]]!), at(keys[i], pts[keys[i]]!), line);
    }
    for (final k in keys) {
      final v = pts[k]!;
      final col = v <= 2 ? t.red : (v == 3 ? t.amber : t.green);
      c.drawCircle(at(k, v), k == sel ? 7 : 4.5, Paint()..color = col);
      if (k == sel) c.drawCircle(at(k, v), 9, Paint()..color = col.withValues(alpha: .3));
    }
  }

  @override
  bool shouldRepaint(_MoodPainter o) => true;
}

class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});
  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  int range = 0; // Tuần, Tháng, Năm
  int offset = 0;

  (DateTime, DateTime, String, DateTime, DateTime) _span(DateTime today) {
    switch (range) {
      case 0:
        final mon = addDays(today, -(today.weekday - 1) + offset * 7);
        final sun = addDays(mon, 6);
        return (mon, sun, '${mon.day}/${mon.month} – ${sun.day}/${sun.month}', addDays(mon, -7), addDays(mon, -1));
      case 1:
        final f = DateTime(today.year, today.month + offset, 1);
        final l = DateTime(f.year, f.month + 1, 0);
        return (f, l, 'Tháng ${f.month}/${f.year}', DateTime(f.year, f.month - 1, 1), DateTime(f.year, f.month, 0));
      default:
        final f = DateTime(today.year + offset, 1, 1);
        return (f, DateTime(f.year, 12, 31), 'Năm ${f.year}', DateTime(f.year - 1, 1, 1), DateTime(f.year - 1, 12, 31));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final tracked = daysTracked(app);
    final (from, to, label, pFrom, pTo) = _span(app.today);
    final r = statRange(app, from, to);
    final prev = statRange(app, pFrom, pTo);
    final name = ['tuần', 'tháng', 'năm'][range];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Segmented(
          items: const ['Tuần', 'Tháng', 'Năm'],
          index: range,
          onChanged: (v) => setState(() {
            range = v;
            offset = 0;
          }),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(tooltip: 'Trước', onPressed: () => setState(() => offset--), icon: const Icon(Icons.chevron_left)),
            Text(label, style: context.tx.titleSmall),
            IconButton(tooltip: 'Sau', onPressed: offset < 0 ? () => setState(() => offset++) : null, icon: const Icon(Icons.chevron_right)),
          ],
        ),
        if (tracked < 14) _empty(context, tracked),
        if (r.due == 0 && tracked >= 14)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('Không có số liệu trong $name này.', style: context.tx.bodySmall),
          ),
        if (r.due > 0) ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tổng quan $name', style: context.tx.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ProgressRing(
                      value: r.rate,
                      size: 72,
                      stroke: 7,
                      color: t.green,
                      child: Text(pct(r.rate), style: context.tx.titleMedium),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Hoàn thành', style: context.tx.titleSmall),
                          if (prev.due > 0)
                            Text(
                              '${r.rate >= prev.rate ? '↑' : '↓'} ${pct((r.rate - prev.rate).abs())} so với $name trước',
                              style: context.tx.bodySmall?.copyWith(color: r.rate >= prev.rate ? t.green : t.red),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.25,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: [
                    _kpi(context, Icons.local_fire_department_outlined, '${r.longestStreak} ngày', 'Chuỗi dài nhất'),
                    _kpi(context, Icons.star_outline, '${r.perfect} ngày', 'Ngày hoàn hảo'),
                    _kpi(context, Icons.timer_outlined, '${(r.focusMinutes / 60).toStringAsFixed(1).replaceAll('.', ',')} giờ', 'Tập trung'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (tracked >= 14) _comments(context, r, name),
          const SizedBox(height: 12),
          CardBox(child: _bars(context, r)),
          const SizedBox(height: 12),
          CardBox(child: _detail(context, r)),
        ],
      ],
    );
  }

  Widget _empty(BuildContext context, int tracked) => CardBox(
    child: Column(
      children: [
        const Dizzy(face: DizzyFace.think, size: 90),
        const SizedBox(height: 8),
        Text('Chưa đủ dữ liệu để nhận xét', style: context.tx.titleMedium),
        const SizedBox(height: 4),
        Text('Dizzy cần 14 ngày để thấy nhịp của bạn. Đã có $tracked/14 ngày.', textAlign: TextAlign.center, style: context.tx.bodySmall),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: tracked / 14, minHeight: 8, color: context.tok.green, backgroundColor: context.tok.cell),
        ),
      ],
    ),
  );

  Widget _kpi(BuildContext context, IconData ic, String v, String l) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: context.tok.cell, borderRadius: BorderRadius.circular(R.tile)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(ic, size: 18, color: context.tok.slate),
        Text(v, style: context.tx.titleSmall),
        Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tx.bodySmall?.copyWith(fontSize: 11)),
      ],
    ),
  );

  Widget _comments(BuildContext context, RangeStat r, String name) {
    final cs = comments(r);
    final sug = suggestion(r);
    if (cs.isEmpty) return const SizedBox.shrink();
    return CardBox(
      color: context.tok.amberT,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Dizzy(face: DizzyFace.think, size: 36, bob: false),
              const SizedBox(width: 8),
              Text('Nhận xét $name này', style: context.tx.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          for (final c in cs)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('• $c', style: context.tx.bodyMedium),
            ),
          if (sug != null)
            Align(
              alignment: Alignment.centerLeft,
              child: SmallButton(
                'Áp dụng gợi ý',
                icon: Icons.auto_fix_high_outlined,
                filled: true,
                onPressed: () => showHabitSheet(context, edit: sug.$1, hint: sug.$2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bars(BuildContext context, RangeStat r) {
    final t = context.tok;
    final List<(String, double, bool)> bars;
    String title;
    if (range == 0) {
      title = 'Độ hoàn thành theo thứ';
      bars = [for (final d in r.days) (weekdayShort[d.day.weekday - 1], d.rate, d.due > 0)];
    } else if (range == 1) {
      title = 'Tỉ lệ hoàn thành theo tuần';
      bars = [];
      for (var i = 0; i < r.days.length; i += 7) {
        final chunk = r.days.skip(i).take(7);
        final due = chunk.fold(0, (a, d) => a + d.due), done = chunk.fold(0, (a, d) => a + d.done);
        bars.add(('Tuần ${i ~/ 7 + 1}', due == 0 ? 0 : done / due, due > 0));
      }
    } else {
      title = 'Tỉ lệ hoàn thành 12 tháng';
      bars = [
        for (var m = 1; m <= 12; m++)
          () {
            final ds = r.days.where((d) => d.day.month == m);
            final due = ds.fold(0, (a, d) => a + d.due), done = ds.fold(0, (a, d) => a + d.done);
            return ('T$m', due == 0 ? 0.0 : done / due, due > 0);
          }(),
      ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.tx.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final b in bars)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (b.$3) Text(pct(b.$2), style: context.tx.bodySmall?.copyWith(fontSize: 9.5)),
                        const SizedBox(height: 2),
                        Container(
                          height: max(3, 96 * b.$2),
                          decoration: BoxDecoration(
                            color: !b.$3 ? t.cell : (b.$2 < .5 ? t.red : (b.$2 < .75 ? t.amber : t.green)),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(b.$1, maxLines: 1, style: context.tx.bodySmall?.copyWith(fontSize: 10)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detail(BuildContext context, RangeStat r) {
    final t = context.tok;
    final good = r.habits.where((h) => h.rate >= .7).toList();
    final bad = r.habits.where((h) => h.rate < .6).toList();
    Widget row(HabitStat h) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('${h.habit.name} · ${pct(h.rate)} (${h.done}/${h.due} ngày)', style: context.tx.bodyMedium),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Chi tiết thói quen', style: context.tx.titleMedium),
        const SizedBox(height: 8),
        if (good.isNotEmpty) ...[Lbl('Làm tốt nhất', color: t.green), for (final h in good) row(h), const SizedBox(height: 8)],
        if (bad.isNotEmpty) ...[Lbl('Cần chú ý', color: t.red), for (final h in bad) row(h)],
        if (good.isEmpty && bad.isEmpty)
          for (final h in r.habits) row(h),
      ],
    );
  }
}

Future<void> showHabitSheet(BuildContext context, {Habit? edit, String? hint}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _HabitSheet(edit: edit, hint: hint),
);

class _HabitSheet extends StatefulWidget {
  const _HabitSheet({this.edit, this.hint});
  final Habit? edit;
  final String? hint;
  @override
  State<_HabitSheet> createState() => _HabitSheetState();
}

class _HabitSheetState extends State<_HabitSheet> {
  late final name = TextEditingController(text: widget.edit?.name ?? '');
  late final anchor = TextEditingController(text: widget.edit?.anchor ?? '');
  late final small = TextEditingController(text: widget.edit?.small ?? '');
  late final unit = TextEditingController(text: (widget.edit?.unit ?? '').isEmpty ? 'lần' : widget.edit!.unit);
  late int goal = widget.edit?.goal ?? 1;
  late List<int> days = [
    ...(widget.edit?.days ?? const [1, 2, 3, 4, 5, 6, 7]),
  ];
  late int icon = int.tryParse(widget.edit?.icon ?? '') ?? habitIcons.first.codePoint;

  int get repeat => days.length == 7 ? 0 : (days.length == 5 && !days.contains(6) && !days.contains(7) ? 1 : 2);

  @override
  void dispose() {
    name.dispose();
    anchor.dispose();
    small.dispose();
    unit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.edit == null ? 'Thêm thói quen tháng ${app.today.month}' : 'Sửa thói quen', style: context.tx.titleLarge),
            if (widget.hint != null) ...[const SizedBox(height: 8), InfoLine(Icons.auto_awesome_outlined, 'Gợi ý: ${widget.hint}')],
            const SizedBox(height: 12),
            TextField(
              controller: name,
              maxLength: 40,
              decoration: const InputDecoration(hintText: 'Tên thói quen, ví dụ: Đọc sách 20 phút'),
            ),
            TextField(
              controller: anchor,
              maxLength: 40,
              decoration: const InputDecoration(hintText: 'Làm sau việc gì, ví dụ: Sau khi ăn trưa'),
            ),
            const Lbl('Lặp lại'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChipX('Mỗi ngày', selected: repeat == 0, onTap: () => setState(() => days = [1, 2, 3, 4, 5, 6, 7])),
                ChoiceChipX('Ngày thường', selected: repeat == 1, onTap: () => setState(() => days = [1, 2, 3, 4, 5])),
                ChoiceChipX('Tự chọn', selected: repeat == 2, onTap: () => setState(() => days = [1, 3, 5])),
              ],
            ),
            if (repeat == 2) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (var d = 1; d <= 7; d++)
                    ChoiceChipX(
                      weekdayShort[d - 1],
                      selected: days.contains(d),
                      onTap: () => setState(() {
                        if (days.contains(d)) {
                          if (days.length > 1) days.remove(d);
                        } else {
                          days.add(d);
                        }
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            GoalPicker(goal: goal, unit: unit, onGoal: (g) => setState(() => goal = g)),
            const SizedBox(height: 12),
            TextField(
              controller: small,
              maxLength: 40,
              decoration: const InputDecoration(hintText: 'Bản nhỏ khi bận, ví dụ: Đọc 2 trang'),
            ),
            const Lbl('Biểu tượng'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final ic in habitIcons)
                  InkWell(
                    onTap: () => setState(() => icon = ic.codePoint),
                    borderRadius: BorderRadius.circular(12),
                    child: IconBox(ic, bg: icon == ic.codePoint ? context.tok.pri : null, fg: icon == ic.codePoint ? context.tok.onPri : null),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.edit == null)
              InfoLine(
                Icons.info_outline,
                'Tính từ hôm nay (${app.today.day}/${app.today.month}). ${goal > 1 ? 'Ngày nào đủ $goal lần thì ô ngày đó được tick.' : 'Mỗi ngày chỉ có tick hoặc trống.'}',
              ),
            const SizedBox(height: 12),
            BigButton(
              widget.edit == null ? 'Thêm thói quen' : 'Lưu',
              icon: widget.edit == null ? Icons.add : Icons.check,
              onPressed: () {
                final n = name.text.trim();
                if (n.isEmpty) return;
                // Tìm lại theo id: dữ liệu từ tài khoản có thể vừa thay bản ghi trong lúc bảng này mở.
                final e = app.habits.where((h) => h.id == widget.edit?.id).firstOrNull;
                if (e == null) {
                  app.addHabit(
                    Habit(
                      id: newId(),
                      name: n,
                      anchor: anchor.text.trim(),
                      days: days..sort(),
                      small: small.text.trim(),
                      icon: '$icon',
                      startKey: app.todayK,
                      goal: goal,
                      unit: goal > 1 ? unit.text.trim() : '',
                    ),
                  );
                } else {
                  e
                    ..name = n
                    ..anchor = anchor.text.trim()
                    ..days = (days..sort())
                    ..small = small.text.trim()
                    ..icon = '$icon'
                    ..goal = goal
                    ..unit = goal > 1 ? unit.text.trim() : '';
                  app.changed();
                }
                Reminders.reschedule(app);
                Navigator.of(context).pop();
              },
            ),
            if (widget.edit != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  app.removeHabit(widget.edit!);
                  Navigator.of(context).pop();
                },
                icon: Icon(Icons.delete_outline, color: context.tok.red),
                label: Text('Xoá thói quen (giữ lịch sử)', style: TextStyle(color: context.tok.red)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
