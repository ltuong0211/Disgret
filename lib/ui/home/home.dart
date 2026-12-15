// Trang chủ: tiến độ hôm nay, thói quen, việc lẻ. Vuốt việc lẻ để xoá (có Hoàn tác) hoặc dời sang mai.
import 'package:flutter/material.dart';

import '../../data/day.dart';
import '../../data/models.dart';
import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/reminders.dart';
import '../../theme.dart';
import '../habits/habits.dart';
import '../settings/settings.dart';
import '../widgets/common.dart';

/// Icon được lưu dưới dạng mã số; tra lại trong danh sách icon cố định để giữ tree-shaking.
const habitIcons = <IconData>[
  Icons.check_circle_outline,
  Icons.timer_outlined,
  Icons.menu_book_outlined,
  Icons.water_drop_outlined,
  Icons.fitness_center,
  Icons.directions_run,
  Icons.bedtime_outlined,
  Icons.self_improvement,
  Icons.edit_note,
  Icons.language,
  Icons.music_note_outlined,
  Icons.cleaning_services_outlined,
];

IconData habitIcon(Habit h) {
  for (final i in [...habitIcons, ...habitPresets.map((p) => p.icon)]) {
    if (i.codePoint.toString() == h.icon) return i;
  }
  return Icons.check_circle_outline;
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, this.tourStep, this.onTourNext});
  final int? tourStep;
  final VoidCallback? onTourNext;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final now = app.now();
    final total = app.todayTotal;
    final done = app.todayDone;
    final slot = app.nextFreeSlot();
    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.zero,
          children: [
            Sea(
              height: 220,
              scene: app.scene,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Pearl(),
                            const SizedBox(width: 6),
                            Text(
                              pearlText(app.pearls),
                              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1D2B30)),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Semantics(
                        label: 'Cài đặt',
                        child: RoundIcon(
                          Icons.settings_outlined,
                          tooltip: 'Cài đặt',
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -70),
              child: Column(
                children: [
                  Dizzy(face: done == total && total > 0 ? DizzyFace.proud : DizzyFace.happy, size: 96, wear: app.wear),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Lbl(longDate(now)),
                        const SizedBox(height: 2),
                        Text('${greeting(now)}${app.profile.name.isEmpty ? '' : ', ${app.profile.name}'}.', style: context.tx.headlineMedium),
                        const SizedBox(height: 14),
                        CardBox(
                          child: Row(
                            children: [
                              ProgressRing(
                                value: total == 0 ? 0 : done / total,
                                size: 56,
                                color: t.green,
                                child: Text('$done/$total', style: context.tx.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      total == 0
                                          ? 'Chưa có việc nào hôm nay'
                                          : (done == total ? 'Xong hết rồi! +${pearlText(pearlPerfect)} ngọc trai' : 'Còn ${total - done} việc hôm nay'),
                                      style: context.tx.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      !app.profile.notifAllowed
                                          ? 'Thông báo đang tắt'
                                          : slot == null
                                          ? 'Hôm nay không còn giờ rảnh để nhắc'
                                          : 'Dizzy sẽ nhắc lúc ${hhmm(slot.$1)}, khi bạn rảnh',
                                      style: context.tx.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (app.lowStreak3) ...[
                          const SizedBox(height: 10),
                          CardBox(
                            color: t.amberT,
                            child: Row(
                              children: [
                                const Dizzy(face: DizzyFace.hug, size: 46, bob: false),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Mấy hôm nay nặng nề ha. Hôm nay chỉ cần một việc nhỏ thôi. Cần người nghe: Tổng đài 111 (miễn phí).',
                                    style: context.tx.bodySmall?.copyWith(color: t.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        _header(context, 'Thói quen hôm nay', 'Thêm thói quen', () => showHabitSheet(context)),
                        if (app.todayHabits.isEmpty) _empty(context, 'Chưa có thói quen cho hôm nay.'),
                        for (final h in app.todayHabits) _HabitRow(h),
                        const SizedBox(height: 18),
                        _header(context, 'Việc lẻ hôm nay', 'Thêm việc lẻ', () => showTaskSheet(context)),
                        if (app.todayTasks.isEmpty) _empty(context, 'Không có việc lẻ. Bấm + để thêm.'),
                        for (final x in app.todayTasks) _TaskRow(x, key: ValueKey(x.id)),
                        const SizedBox(height: 8),
                        if (app.todayTasks.any((x) => x.doneAt == null)) InfoLine(Icons.swipe_left_outlined, 'Vuốt trái để xoá, vuốt phải để dời sang mai'),
                        const SizedBox(height: 10),
                        const _FocusPearls(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (tourStep != null) _Tour(step: tourStep!, onNext: onTourNext!),
      ],
    );
  }

  Widget _header(BuildContext context, String title, String tip, VoidCallback onAdd) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(title, style: context.tx.titleLarge)),
        RoundIcon(Icons.add, size: 36, tooltip: tip, onTap: onAdd),
      ],
    ),
  );

  Widget _empty(BuildContext context, String s) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(s, style: context.tx.bodySmall),
  );
}

/// Tiến độ tới phần thưởng Focus của ngày.
class _FocusPearls extends StatelessWidget {
  const _FocusPearls();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final m = app.focusMinutesOn(app.todayK);
    return CardBox(
      child: Row(
        children: [
          ProgressRing(value: (m / pearlFocusGoal).clamp(0.0, 1.0), size: 44, color: context.tok.green, child: const Pearl()),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Focus hôm nay $m/$pearlFocusGoal phút', style: context.tx.titleSmall),
                Text(
                  app.focusPaid.contains(app.todayK)
                      ? 'Đã nhận +${pearlText(pearlFocusDay)} ngọc trai'
                      : 'Đủ $pearlFocusGoal phút được +${pearlText(pearlFocusDay)} ngọc trai',
                  style: context.tx.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow(this.h);
  final Habit h;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final done = app.isTicked(h, app.todayK);
    final many = h.goal > 1;
    final n = app.countOf(h);
    final unit = h.unit.isEmpty ? 'lần' : h.unit;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        onTap: () => showHabitSheet(context, edit: h),
        child: Row(
          children: [
            IconBox(habitIcon(h)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h.name, style: context.tx.titleSmall?.copyWith(decoration: done ? TextDecoration.lineThrough : null)),
                  if (many || h.anchor.isNotEmpty)
                    Text([if (many) '$n/${h.goal} $unit', if (h.anchor.isNotEmpty) h.anchor].join(' · '), style: context.tx.bodySmall),
                  if (many) Pips(n: n, goal: h.goal),
                ],
              ),
            ),
            if (many && n > 0 && !done) ...[
              const SizedBox(width: 6),
              RoundIcon(Icons.remove, size: 32, tooltip: 'Bớt 1 $unit', onTap: () => context.appRead.undoCount(h)),
            ],
            if (many)
              CounterButton(n: n, goal: h.goal, unit: unit, label: h.name, onTap: () => context.appRead.toggleHabit(h))
            else
              TickCircle(done: done, label: h.name, onTap: () => context.appRead.toggleHabit(h)),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow(this.x, {super.key});
  final Task x;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final many = x.goal > 1;
    final n = app.taskCount(x);
    final unit = x.unit.isEmpty ? 'lần' : x.unit;
    final overdue = x.doneAt == null && x.dueKey.compareTo(app.todayK) < 0;
    final sub = x.doneAt != null
        ? 'Xong lúc ${clock(x.doneAt!)}'
        : overdue
        ? (x.dueKey == app.yesterdayK ? 'Quá hạn từ hôm qua' : 'Quá hạn từ ${shortDate(parseKey(x.dueKey))}')
        : 'Hạn hôm nay${x.minutes == null ? '' : ' · khoảng ${x.minutes! >= 60 ? '${x.minutes! ~/ 60} giờ' : '${x.minutes} phút'}'}';
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Row(
          children: [
            IconBox(overdue ? Icons.priority_high_rounded : Icons.description_outlined, bg: overdue ? t.redT : null, fg: overdue ? t.red : null),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(x.title, style: context.tx.titleSmall?.copyWith(decoration: x.doneAt != null ? TextDecoration.lineThrough : null)),
                  Text(many ? '$n/${x.goal} $unit · $sub' : sub, style: context.tx.bodySmall?.copyWith(color: overdue ? t.red : null)),
                  if (many) Pips(n: n, goal: x.goal),
                ],
              ),
            ),
            if (many && n > 0 && x.doneAt == null) ...[
              const SizedBox(width: 6),
              RoundIcon(Icons.remove, size: 32, tooltip: 'Bớt 1 $unit', onTap: () => context.appRead.undoTask(x)),
            ],
            if (many)
              CounterButton(n: n, goal: x.goal, unit: unit, label: x.title, onTap: () => context.appRead.toggleTask(x))
            else
              TickCircle(done: x.doneAt != null, label: x.title, onTap: () => context.appRead.toggleTask(x)),
          ],
        ),
      ),
    );
    return Dismissible(
      key: ValueKey('d${x.id}'),
      direction: x.doneAt == null ? DismissDirection.horizontal : DismissDirection.endToStart,
      background: _bg(context, Icons.event_repeat, 'Dời mai', t.amber, Alignment.centerLeft),
      secondaryBackground: _bg(context, Icons.delete_outline, 'Xoá', t.red, Alignment.centerRight),
      onDismissed: (dir) {
        final a = context.appRead;
        final m = ScaffoldMessenger.of(context);
        m.clearSnackBars();
        if (dir == DismissDirection.startToEnd) {
          final old = x.dueKey;
          a.postponeTask(x);
          m.showSnackBar(
            SnackBar(
              content: Text('Đã dời “${x.title}” sang mai'),
              action: SnackBarAction(
                label: 'Hoàn tác',
                onPressed: () {
                  x.dueKey = old;
                  a.changed();
                },
              ),
            ),
          );
        } else {
          final i = a.removeTask(x);
          m.showSnackBar(
            SnackBar(
              content: Text('Đã xoá “${x.title}”'),
              action: SnackBarAction(label: 'Hoàn tác', onPressed: () => a.restoreTask(x, i)),
            ),
          );
        }
        Reminders.reschedule(a);
      },
      child: row,
    );
  }

  Widget _bg(BuildContext context, IconData ic, String l, Color c, Alignment a) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 20),
    alignment: a,
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(R.card)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ic, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          l,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

Future<void> showTaskSheet(BuildContext context) => showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const _TaskSheet());

class _TaskSheet extends StatefulWidget {
  const _TaskSheet();
  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  final name = TextEditingController();
  final unit = TextEditingController(text: 'lần');
  int goal = 1;
  int due = 0; // 0 hôm nay, 1 mai, 2 chọn ngày
  DateTime? picked;
  int? minutes = 30;
  bool unknown = false;

  @override
  void dispose() {
    name.dispose();
    unit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final slot = app.nextFreeSlot();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Thêm việc lẻ', style: context.tx.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: name,
              autofocus: true,
              maxLength: 60,
              decoration: const InputDecoration(hintText: 'Tên việc'),
            ),
            const Lbl('Hạn'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChipX('Hôm nay', selected: due == 0, onTap: () => setState(() => due = 0)),
                ChoiceChipX('Ngày mai', selected: due == 1, onTap: () => setState(() => due = 1)),
                ChoiceChipX(
                  due == 2 && picked != null ? shortDate(picked!) : 'Chọn ngày',
                  selected: due == 2,
                  onTap: () async {
                    final r = await showDatePicker(
                      context: context,
                      firstDate: app.today,
                      lastDate: addDays(app.today, 365),
                      initialDate: picked ?? addDays(app.today, 2),
                    );
                    if (r != null) {
                      setState(() {
                        due = 2;
                        picked = r;
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Lbl('Mất khoảng'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final m in [15, 30, 60])
                  ChoiceChipX(
                    m == 60 ? '1 giờ' : '$m phút',
                    selected: !unknown && minutes == m,
                    onTap: () => setState(() {
                      unknown = false;
                      minutes = m;
                    }),
                  ),
                ChoiceChipX('Không rõ', selected: unknown, onTap: () => setState(() => unknown = true)),
              ],
            ),
            const SizedBox(height: 16),
            GoalPicker(goal: goal, unit: unit, onGoal: (g) => setState(() => goal = g)),
            const SizedBox(height: 14),
            InfoLine(
              Icons.auto_awesome_outlined,
              'Không cần chọn giờ. Dizzy xem lịch và nhắc vào giờ rảnh.${slot == null ? '' : ' Gần nhất: ${hhmm(slot.$1)} đến ${hhmm(slot.$2)}.'}',
            ),
            const SizedBox(height: 14),
            BigButton(
              'Thêm việc',
              icon: Icons.add,
              onPressed: () {
                final n = name.text.trim();
                if (n.isEmpty) return;
                final d = switch (due) {
                  0 => app.today,
                  1 => addDays(app.today, 1),
                  _ => picked ?? app.today,
                };
                app.addTask(
                  Task(id: newId(), title: n, dueKey: keyOf(d), minutes: unknown ? null : minutes, goal: goal, unit: goal > 1 ? unit.text.trim() : ''),
                );
                Reminders.reschedule(app);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Tour extends StatelessWidget {
  const _Tour({required this.step, required this.onNext});
  final int step;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Giữ nút này 3 giây để vào học', 'Bạn sẽ xem 3 clips động lực rồi chọn thời gian. Ngoài lời nhắc động lực, đây là chỗ duy nhất có clip.'),
      ('Thêm hoặc xoá việc ngay tại đây', 'Bấm + để thêm, vuốt trái để xoá. Không cần ghi giờ, Dizzy tự tìm giờ rảnh trong lịch để nhắc.'),
      ('Cài đặt nằm ở đây', 'Đổi giọng Dizzy, mức nhắc, app bị chặn. Muốn xem lại hướng dẫn này: Cài đặt › Xem lại hướng dẫn.'),
    ];
    final it = items[step];
    final align = switch (step) {
      0 => Alignment.bottomCenter,
      1 => Alignment.center,
      _ => Alignment.topCenter,
    };
    return Positioned.fill(
      child: Material(
        color: Colors.black54,
        child: SafeArea(
          child: Align(
            alignment: align,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, step == 2 ? 70 : 20, 20, step == 0 ? 24 : 20),
              child: CardBox(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Dizzy(face: DizzyFace.wink, size: 44, bob: false),
                        const SizedBox(width: 10),
                        Lbl('Hướng dẫn ${step + 1}/3'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(it.$1, style: context.tx.titleLarge),
                    const SizedBox(height: 4),
                    Text(it.$2, style: context.tx.bodyMedium),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SmallButton(step == 2 ? 'Xong' : 'Tiếp', filled: true, onPressed: onNext),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
