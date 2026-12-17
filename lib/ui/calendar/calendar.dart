// Lịch kiểu Google Calendar: Ngày, 3 ngày, Tuần, Tháng. Không nhập giờ cho việc lẻ;
// Dizzy dùng giờ trống trong lịch để nhắc.
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../data/day.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../logic/ics.dart';
import '../../logic/reminders.dart';
import '../../theme.dart';
import '../widgets/common.dart';

const kindLabel = {'study': 'Lịch học', 'teach': 'Lịch dạy', 'sport': 'Tập luyện', 'task': 'Việc lẻ'};

Color kindColor(BuildContext c, String kind) => switch (kind) {
  'teach' => const Color(0xFF3A9A55),
  'sport' => const Color(0xFFB7791F),
  'task' => const Color(0xFF7F90FA),
  _ => context2slate(c),
};

Color context2slate(BuildContext c) => c.tok.dark ? const Color(0xFF5C93A0) : const Color(0xFF34535A);

Future<int> importIcs(BuildContext context) async {
  final app = context.appRead;
  try {
    final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: false);
    final path = r?.files.single.path;
    if (path == null) return 0;
    final evs = parseIcs(await File(path).readAsString());
    app.events.addAll(evs);
    app.changed();
    await Reminders.reschedule(app);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(evs.isEmpty ? 'Không đọc được buổi nào trong file này.' : 'Đã nhập ${evs.length} buổi.')));
    }
    return evs.length;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không mở được file. Thử xuất lại file .ics nhé.')));
    }
    return 0;
  }
}

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});
  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  int view = 1; // 0 Ngày, 1 3 ngày, 2 Tuần, 3 Tháng
  DateTime? anchor;
  static const startH = 7, endH = 22, hourH = 52.0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final a = anchor ?? app.today;
    final n = [1, 3, 7][min(view, 2)];
    final days = [for (var i = 0; i < n; i++) addDays(view == 2 ? addDays(a, -(a.weekday - 1)) : a, i)];
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Lbl('Thời khoá biểu'),
                      Text('Tháng ${a.month}', style: context.tx.headlineMedium),
                    ],
                  ),
                ),
                RoundIcon(Icons.today_outlined, tooltip: 'Hôm nay', onTap: () => setState(() => anchor = null)),
                const SizedBox(width: 8),
                RoundIcon(
                  Icons.add,
                  tooltip: 'Thêm lịch',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CalAddScreen())),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Segmented(items: const ['Ngày', '3 ngày', 'Tuần', 'Tháng'], index: view, onChanged: (v) => setState(() => view = v)),
          ),
          if (view == 3)
            Expanded(child: _month(context, a))
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(tooltip: 'Trước', onPressed: () => setState(() => anchor = addDays(a, -n)), icon: const Icon(Icons.chevron_left)),
                  for (final d in days)
                    Expanded(
                      child: Column(
                        children: [
                          Text(weekdayShort[d.weekday - 1], style: context.tx.labelSmall),
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: keyOf(d) == app.todayK ? t.pri : null, shape: BoxShape.circle),
                            child: Text('${d.day}', style: context.tx.titleSmall?.copyWith(color: keyOf(d) == app.todayK ? t.onPri : t.ink)),
                          ),
                        ],
                      ),
                    ),
                  IconButton(tooltip: 'Sau', onPressed: () => setState(() => anchor = addDays(a, n)), icon: const Icon(Icons.chevron_right)),
                ],
              ),
            ),
            _dueStrip(context, days),
            Expanded(child: _timeline(context, days)),
          ],
        ],
      ),
    );
  }

  Widget _dueStrip(BuildContext context, List<DateTime> days) {
    final app = context.app;
    final t = context.tok;
    final items = <Widget>[];
    for (final d in days) {
      final k = keyOf(d);
      final ts = app.tasks.where((x) => x.doneAt == null && (x.dueKey == k || (k == app.todayK && x.dueKey.compareTo(k) < 0))).toList();
      items.add(
        Expanded(
          child: Column(
            children: [
              for (final x in ts.take(2))
                Container(
                  margin: const EdgeInsets.all(2),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(color: x.dueKey.compareTo(app.todayK) < 0 ? t.redT : t.amberT, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    '${x.dueKey.compareTo(app.todayK) < 0 ? '' : 'Hạn: '}${x.title}${x.dueKey.compareTo(app.todayK) < 0 ? ' · quá hạn' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: x.dueKey.compareTo(app.todayK) < 0 ? t.red : t.amber),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(48, 0, 48, 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: items),
    );
  }

  Widget _timeline(BuildContext context, List<DateTime> days) {
    final app = context.app;
    final t = context.tok;
    final plans = planDay(app);
    return ListView(
      padding: const EdgeInsets.only(bottom: 120),
      children: [
        SizedBox(
          height: (endH - startH + 1) * hourH,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                child: Stack(
                  children: [
                    for (var h = startH; h <= endH; h++)
                      Positioned(
                        top: (h - startH) * hourH - 7,
                        right: 6,
                        child: Text('$h:00', style: context.tx.bodySmall?.copyWith(fontSize: 11)),
                      ),
                  ],
                ),
              ),
              for (final d in days)
                Expanded(
                  child: Stack(
                    children: [
                      for (var h = startH; h <= endH; h++)
                        Positioned(
                          top: (h - startH) * hourH,
                          left: 0,
                          right: 0,
                          child: Divider(height: 1, color: t.line),
                        ),
                      for (final e in app.eventsOn(d)) _block(context, d, e),
                      if (keyOf(d) == app.todayK)
                        for (final p in plans.where((p) => p.id >= 10 && p.id < 100 || p.id == 2))
                          Positioned(
                            top: ((p.at.hour * 60 + p.at.minute) - startH * 60) * hourH / 60,
                            left: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: t.amberT,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: t.amber.withValues(alpha: .4)),
                              ),
                              child: Text(
                                '${clock(p.at)} Nhắc',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: t.amber),
                              ),
                            ),
                          ),
                      if (keyOf(d) == app.todayK) _nowLine(context),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final k in ['study', 'teach', 'sport'])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: kindColor(context, k), borderRadius: BorderRadius.circular(3)),
                    ),
                    const SizedBox(width: 6),
                    Text(kindLabel[k]!, style: context.tx.bodySmall),
                  ],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: t.amber, borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(width: 6),
                  Text('Dizzy nhắc', style: context.tx.bodySmall),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hôm nay Dizzy sẽ nhắc', style: context.tx.titleLarge),
                const SizedBox(height: 8),
                if (plans.isEmpty) Text('Không còn lời nhắc nào hôm nay.', style: context.tx.bodySmall),
                for (final p in plans.take(6))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 52, child: Text(clock(p.at), style: context.tx.titleSmall)),
                        Expanded(
                          child: Text(p.body, style: context.tx.bodySmall?.copyWith(color: t.ink)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  app.profile.notifAllowed ? 'Không nhắc trong giờ bận, lúc Focus và từ 22:00 đến 07:00.' : 'Thông báo đang tắt. Bật trong Cài đặt › Nhắc nhở.',
                  style: context.tx.bodySmall,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SmallButton(
            'Thời khoá biểu tuần mẫu',
            icon: Icons.edit_calendar_outlined,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WeekTemplateScreen())),
          ),
        ),
      ],
    );
  }

  Widget _nowLine(BuildContext context) {
    final n = context.app.now();
    final m = n.hour * 60 + n.minute;
    if (m < startH * 60 || m > endH * 60) return const SizedBox.shrink();
    return Positioned(
      top: (m - startH * 60) * hourH / 60,
      left: 0,
      right: 0,
      child: Container(height: 2, color: context.tok.red),
    );
  }

  Widget _block(BuildContext context, DateTime d, CalEvent e) {
    final top = (e.start - startH * 60) * hourH / 60;
    final h = max(22.0, (e.end - e.start) * hourH / 60);
    final c = kindColor(context, e.kind);
    return Positioned(
      top: max(0, top),
      left: 2,
      right: 2,
      height: h,
      child: GestureDetector(
        onTap: () => _eventSheet(context, d, e),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 3, 4, 3),
          decoration: BoxDecoration(
            color: c.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: c, width: 3)),
          ),
          child: Text(
            '${e.title}${e.place.isEmpty ? '' : '\n${e.place}'}',
            overflow: TextOverflow.fade,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.tok.ink, height: 1.2),
          ),
        ),
      ),
    );
  }

  void _eventSheet(BuildContext context, DateTime d, CalEvent e) {
    final app = context.appRead;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.title, style: ctx.tx.titleLarge),
              Text('${kindLabel[e.kind]} · ${hhmm(e.start)}–${hhmm(e.end)}${e.place.isEmpty ? '' : ' · ${e.place}'}', style: ctx.tx.bodySmall),
              const SizedBox(height: 16),
              if (e.days.isNotEmpty)
                BigButton(
                  'Bỏ buổi này (${shortDate(d)})',
                  outline: true,
                  onPressed: () {
                    e.skip = [...e.skip, keyOf(d)];
                    app.changed();
                    Reminders.reschedule(app);
                    Navigator.pop(ctx);
                  },
                ),
              const SizedBox(height: 8),
              BigButton(
                'Sửa',
                outline: true,
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CalAddScreen(edit: e)));
                },
              ),
              const SizedBox(height: 8),
              BigButton(
                'Xoá lịch này',
                color: ctx.tok.red,
                fg: Colors.white,
                onPressed: () {
                  app.events.remove(e);
                  app.changed();
                  Reminders.reschedule(app);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _month(BuildContext context, DateTime a) {
    final app = context.app;
    final t = context.tok;
    final first = DateTime(a.year, a.month, 1);
    final start = addDays(first, -(first.weekday - 1));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Tháng trước',
              onPressed: () => setState(() => anchor = DateTime(a.year, a.month - 1, 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Center(child: Text('Tháng ${a.month}, ${a.year}', style: context.tx.titleMedium)),
            ),
            IconButton(tooltip: 'Tháng sau', onPressed: () => setState(() => anchor = DateTime(a.year, a.month + 1, 1)), icon: const Icon(Icons.chevron_right)),
          ],
        ),
        Row(
          children: [
            for (final w in weekdayShort)
              Expanded(
                child: Center(child: Text(w, style: context.tx.labelSmall)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var w = 0; w < 6; w++)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Builder(
                  builder: (context) {
                    final day = addDays(start, w * 7 + d);
                    final n = app.eventsOn(day).length;
                    final inMonth = day.month == a.month;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          anchor = day;
                          view = 0;
                        }),
                        child: Container(
                          height: 54,
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: keyOf(day) == app.todayK ? t.pri : (inMonth ? t.card : Colors.transparent),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: inMonth ? t.line : Colors.transparent),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${day.day}',
                                style: context.tx.titleSmall?.copyWith(color: keyOf(day) == app.todayK ? t.onPri : (inMonth ? t.ink : t.miss)),
                              ),
                              if (n > 0)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (var k = 0; k < min(n, 3); k++)
                                      Container(
                                        width: 4,
                                        height: 4,
                                        margin: const EdgeInsets.all(1),
                                        decoration: BoxDecoration(color: t.green, shape: BoxShape.circle),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class CalAddScreen extends StatefulWidget {
  const CalAddScreen({super.key, this.edit, this.weekday});
  final CalEvent? edit;
  final int? weekday;
  @override
  State<CalAddScreen> createState() => _CalAddScreenState();
}

class _CalAddScreenState extends State<CalAddScreen> {
  late final title = TextEditingController(text: widget.edit?.title ?? '');
  late final place = TextEditingController(text: widget.edit?.place ?? '');
  late String kind = widget.edit?.kind ?? 'study';
  late List<int> days = [...?widget.edit?.days, if (widget.edit == null && widget.weekday != null) widget.weekday!];
  late int start = widget.edit?.start ?? 7 * 60 + 30;
  late int end = widget.edit?.end ?? 9 * 60 + 30;
  late bool quiet = widget.edit?.quiet ?? true;
  late bool prep = widget.edit?.prep ?? true;
  DateTime? oneDay;

  @override
  void dispose() {
    title.dispose();
    place.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final v = isStart ? start : end;
    final r = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: v ~/ 60, minute: v % 60),
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
    );
    if (r == null) return;
    setState(() {
      final m = r.hour * 60 + r.minute;
      if (isStart) {
        start = m;
        if (end <= start) end = start + 45;
      } else {
        end = m <= start ? start + 15 : m;
      }
    });
  }

  void _save() {
    final app = context.appRead;
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đặt tên cho lịch trước nhé.')));
      return;
    }
    // Tìm lại theo id: dữ liệu từ tài khoản có thể vừa thay bản ghi trong lúc bảng này mở.
    final old = app.events.where((x) => x.id == widget.edit?.id).firstOrNull;
    final e = old ?? CalEvent(id: newId(), title: '', start: start, end: end);
    e
      ..title = title.text.trim()
      ..place = place.text.trim()
      ..kind = kind
      ..days = days
      ..dateKey = days.isEmpty ? keyOf(oneDay ?? app.today) : null
      ..start = start
      ..end = end
      ..quiet = quiet
      ..prep = prep
      ..fromKey = days.isEmpty ? null : (e.fromKey ?? app.todayK);
    if (old == null) app.events.add(e);
    app.changed();
    Reminders.reschedule(app);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return StepScaffold(
      actions: [SmallButton('Lưu', filled: true, onPressed: _save)],
      title: widget.edit == null ? 'Lịch mới' : 'Sửa lịch',
      children: [
        TextField(
          controller: title,
          maxLength: 40,
          decoration: const InputDecoration(hintText: 'Tên lịch, ví dụ: Tập đàn'),
        ),
        const Lbl('Loại lịch'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final k in kindLabel.entries) ChoiceChipX(k.value, selected: kind == k.key, onTap: () => setState(() => kind = k.key))],
        ),
        const SizedBox(height: 16),
        const Lbl('Lặp lại hằng tuần'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var d = 1; d <= 7; d++)
              ChoiceChipX(weekdayShort[d - 1], selected: days.contains(d), onTap: () => setState(() => days.contains(d) ? days.remove(d) : days.add(d))),
          ],
        ),
        if (days.isEmpty) ...[
          const SizedBox(height: 8),
          SmallButton(
            'Một lần vào ${shortDate(oneDay ?? app.today)}',
            icon: Icons.event,
            onPressed: () async {
              final r = await showDatePicker(context: context, firstDate: app.today, lastDate: addDays(app.today, 365), initialDate: oneDay ?? app.today);
              if (r != null) setState(() => oneDay = r);
            },
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SmallButton('Từ ${hhmm(start)}', icon: Icons.schedule, onPressed: () => _pick(true)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SmallButton('Đến ${hhmm(end)}', icon: Icons.schedule, onPressed: () => _pick(false)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: place,
          maxLength: 40,
          decoration: const InputDecoration(hintText: 'Địa điểm (không bắt buộc)', prefixIcon: Icon(Icons.place_outlined)),
        ),
        const Lbl('Dizzy dùng lịch này thế nào'),
        const SizedBox(height: 8),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: quiet,
                onChanged: (v) => setState(() => quiet = v),
                title: Text('Đang bận, Dizzy im lặng', style: context.tx.titleSmall),
                subtitle: Text('Không nhắc việc khác trong giờ này', style: context.tx.bodySmall),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: prep,
                onChanged: (v) => setState(() => prep = v),
                title: Text('Nhắc chuẩn bị trước 15 phút', style: context.tx.titleSmall),
                subtitle: Text('Một thông báo trước khi bắt đầu', style: context.tx.bodySmall),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tự nhập tuần mẫu: lặp tới hết học kỳ.
class WeekTemplateScreen extends StatelessWidget {
  const WeekTemplateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final weekly = app.events.where((e) => e.days.isNotEmpty).toList();
    final empty = [
      for (var d = 1; d <= 7; d++)
        if (!weekly.any((e) => e.days.contains(d))) d,
    ];
    return StepScaffold(
      title: 'Thời khoá biểu',
      bottom: BigButton(
        'Lưu tuần mẫu',
        onPressed: () {
          Reminders.reschedule(app);
          Navigator.of(context).pop();
        },
      ),
      children: [
        OptionTile(
          title: 'Nhập file lịch (.ics)',
          sub: 'Xuất từ Google Calendar hoặc cổng thông tin trường',
          icon: Icons.upload_file,
          selected: false,
          multi: false,
          onTap: () => importIcs(context),
        ),
        const SizedBox(height: 8),
        const Lbl('Hoặc tự nhập tuần mẫu'),
        const SizedBox(height: 8),
        for (var d = 1; d <= 7; d++)
          if (weekly.any((e) => e.days.contains(d)))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CardBox(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(weekdayLong[d - 1], style: context.tx.titleSmall),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Thêm buổi ${weekdayLong[d - 1]}',
                          icon: const Icon(Icons.add),
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CalAddScreen(weekday: d))),
                        ),
                      ],
                    ),
                    for (final e in (weekly.where((e) => e.days.contains(d)).toList()..sort((a, b) => a.start.compareTo(b.start))))
                      InkWell(
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CalAddScreen(edit: e))),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(width: 96, child: Text('${hhmm(e.start)}–${hhmm(e.end)}', style: context.tx.bodySmall)),
                              Expanded(child: Text(e.title, style: context.tx.bodyMedium)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        if (empty.isNotEmpty) Text('${empty.map((d) => weekdayLong[d - 1]).join(', ')}: chưa có buổi nào', style: context.tx.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in empty)
              SmallButton(
                '+ ${weekdayShort[d - 1]}',
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CalAddScreen(weekday: d))),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Tuần mẫu lặp tới hết học kỳ. Nghỉ một buổi: chạm buổi đó trên lịch, chọn “Bỏ buổi này”.', style: context.tx.bodySmall),
      ],
    );
  }
}
