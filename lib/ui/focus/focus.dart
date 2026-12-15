// Luồng Focus: giữ 3 giây → 3 clips → chọn thời gian → đang Focus → xong phiên.
// Khoảng dừng 10 giây hiện khi mở app giải trí giữa phiên (Android, qua dịch vụ trợ năng).
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/day.dart';
import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/clips.dart';
import '../../logic/focus.dart';
import '../../logic/native.dart';
import '../../logic/voice.dart';
import '../../theme.dart';
import '../widgets/common.dart';
import 'reel.dart';

/// Gọi sau khi giữ nút giữa 3 giây.
Future<void> startFocusFlow(BuildContext context) async {
  final nav = Navigator.of(context);
  final s = FocusSession.instance;
  if (s.active) {
    await nav.push(MaterialPageRoute<void>(builder: (_) => const FocusRunScreen()));
    return;
  }
  final app = context.appRead;
  final clips = app.rec.pick(3, app.profile, mood: app.moodToday, ctx: ClipCtx.focus);
  if (clips.isEmpty) {
    await nav.push(MaterialPageRoute<void>(builder: (_) => const FocusSetupScreen()));
    return;
  }
  final seenAt = DateTime.now();
  await nav.push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (ctx) => ReelScreen(
        clips: clips,
        onDone: () => Navigator.of(ctx).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => FocusSetupScreen(seen: clips, seenAt: seenAt),
          ),
        ),
      ),
    ),
  );
}

class FocusSetupScreen extends StatefulWidget {
  const FocusSetupScreen({super.key, this.seen = const [], this.seenAt});
  final List<ClipItem> seen;
  final DateTime? seenAt;
  @override
  State<FocusSetupScreen> createState() => _FocusSetupScreenState();
}

class _FocusSetupScreenState extends State<FocusSetupScreen> {
  late final p = context.appRead.profile;
  late int minutes = p.focusMinutes;
  late int breakMin = p.breakMinutes;
  late int rounds = p.rounds;
  late String sound = p.sound;
  late bool pause = p.focusPause;
  late bool dnd = p.focusDnd;
  late bool water = p.focusWater;
  String? task;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final now = DateTime.now();
    final total = minutes * rounds + breakMin * (rounds - 1);
    final labels = <String>{...app.todayHabits.where((h) => h.autoFocus).map((h) => h.name), ...app.openTasks.map((x) => x.title)}.take(4).toList();
    task ??= labels.isEmpty ? 'Việc khác' : labels.first;
    final blockedNames = app.profile.blocked.map((id) => blockApps.where((a) => a.id == id).map((a) => a.name).firstOrNull ?? id).join(', ');
    return StepScaffold(
      title: 'Học bao lâu?',
      sub: 'Phiên Focus',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BigButton('Bắt đầu $minutes phút', icon: Icons.play_arrow_rounded, onPressed: _start),
          const SizedBox(height: 6),
          Text('App nhớ lựa chọn lần này cho lần sau.', style: context.tx.bodySmall),
        ],
      ),
      children: [
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoundIcon(Icons.remove, tooltip: 'Bớt 5 phút', onTap: () => setState(() => minutes = max(5, minutes - 5))),
              const SizedBox(width: 18),
              Column(
                children: [
                  Text(
                    '$minutes',
                    style: context.tx.displayMedium?.copyWith(fontWeight: FontWeight.w800, color: t.ink),
                  ),
                  Text('phút · xong lúc ${clock(now.add(Duration(minutes: minutes)))}', style: context.tx.bodySmall),
                ],
              ),
              const SizedBox(width: 18),
              RoundIcon(Icons.add, tooltip: 'Thêm 5 phút', onTap: () => setState(() => minutes = min(180, minutes + 5))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final m in [15, 25, 45, 60, 90]) ChoiceChipX('$m', selected: minutes == m, onTap: () => setState(() => minutes = m)),
          ],
        ),
        const SizedBox(height: 20),
        const Lbl('Làm việc gì'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final l in [...labels, 'Việc khác']) ChoiceChipX(l, selected: task == l, onTap: () => setState(() => task = l)),
          ],
        ),
        const SizedBox(height: 20),
        const Lbl('Nghỉ giữa các vòng'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final b in [5, 10, 15]) ChoiceChipX('$b phút', selected: breakMin == b, onTap: () => setState(() => breakMin = b)),
          ],
        ),
        const SizedBox(height: 12),
        CardBox(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Số vòng: $rounds', style: context.tx.titleSmall),
                    Text('Tổng $total phút · xong lúc ${clock(now.add(Duration(minutes: total)))}', style: context.tx.bodySmall),
                  ],
                ),
              ),
              IconButton(tooltip: 'Bớt vòng', onPressed: rounds > 1 ? () => setState(() => rounds--) : null, icon: const Icon(Icons.remove_circle_outline)),
              IconButton(tooltip: 'Thêm vòng', onPressed: rounds < 6 ? () => setState(() => rounds++) : null, icon: const Icon(Icons.add_circle_outline)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Lbl('Âm thanh nền'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in const [('none', 'Im lặng'), ('sea', 'Sóng biển'), ('rain', 'Mưa')])
              ChoiceChipX(s.$2, selected: sound == s.$1, onTap: () => setState(() => sound = s.$1)),
          ],
        ),
        const SizedBox(height: 16),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: pause,
                onChanged: (v) => setState(() => pause = v),
                title: Text('Dừng ${app.profile.pauseSeconds} giây trước app giải trí', style: context.tx.titleSmall),
                subtitle: Text(blockedNames.isEmpty ? 'Chưa chọn app nào' : blockedNames, style: context.tx.bodySmall),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: dnd,
                onChanged: (v) => setState(() => dnd = v),
                title: Text('Dizzy không nhắc trong phiên', style: context.tx.titleSmall),
                subtitle: Text('Các lời nhắc việc khác lùi lại sau phiên', style: context.tx.bodySmall),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: water,
                onChanged: (v) => setState(() => water = v),
                title: Text('Nhắc uống nước khi nghỉ', style: context.tx.titleSmall),
                subtitle: Text('Một thông báo lúc bắt đầu giờ nghỉ', style: context.tx.bodySmall),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _start() async {
    final app = context.appRead;
    app.profile
      ..focusMinutes = minutes
      ..breakMinutes = breakMin
      ..rounds = rounds
      ..sound = sound
      ..focusPause = pause
      ..focusDnd = dnd
      ..focusWater = water;
    app.changed();
    // Vào Focus trong 2 phút sau khi xem: các clip vừa xem được tính là hợp.
    if (widget.seenAt != null && DateTime.now().difference(widget.seenAt!).inMinutes < 2) {
      for (final c in widget.seen) {
        app.rec.feedback(c, Signal.focus);
      }
      app.changed();
    }
    if (pause && !await NativeBridge.accessibilityEnabled() && mounted) {
      await showAccessibilityPrompt(context);
    }
    if (!mounted) return;
    FocusSession.instance.start(app, label: task ?? 'Focus', minutes: minutes, rounds: rounds, breakMin: breakMin, sound: sound);
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const FocusRunScreen()));
  }
}

Future<void> showAccessibilityPrompt(BuildContext context) => showDialog<void>(
  context: context,
  builder: (c) => AlertDialog(
    title: const Text('Bật khoảng dừng 10 giây'),
    content: const Text(
      'Để Dizzy biết khi bạn mở YouTube, TikTok… giữa phiên, Android cần bạn bật DisGret trong Cài đặt › Hỗ trợ tiếp cận. Dizzy chỉ đọc tên app đang mở, không đọc nội dung màn hình.',
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Để sau')),
      FilledButton(
        onPressed: () {
          Navigator.pop(c);
          NativeBridge.openAccessibilitySettings();
        },
        child: const Text('Mở cài đặt'),
      ),
    ],
  ),
);

String _mmss(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

class FocusRunScreen extends StatelessWidget {
  const FocusRunScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = FocusSession.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        if (s.phase == FocusPhase.done) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const FocusDoneScreen()));
            }
          });
        }
        final rest = s.phase == FocusPhase.rest;
        final total = Duration(minutes: rest ? s.breakMin : s.minutes);
        final frac = total.inSeconds == 0 ? 0.0 : 1 - s.left.inSeconds / total.inSeconds;
        const night = true; // chữ trắng cần nền tối; biển đêm cũng dịu mắt khi học
        return PopScope(
          canPop: true,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: Sea(height: double.infinity, night: night, calm: true),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            RoundIcon(Icons.keyboard_arrow_down, tooltip: 'Thu nhỏ', onTap: () => Navigator.of(context).maybePop()),
                            const Spacer(),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Lbl(rest ? 'Đang nghỉ · sau đó vòng ${s.round + 1}/${s.rounds}' : 'Đang Focus · vòng ${s.round}/${s.rounds}', color: Colors.white),
                        const SizedBox(height: 4),
                        Text(
                          s.label,
                          textAlign: TextAlign.center,
                          style: context.tx.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${switch (s.sound) {
                            'sea' => 'Sóng biển',
                            'rain' => 'Mưa',
                            _ => 'Im lặng',
                          }} · xong lúc ${clock(DateTime.now().add(s.left))}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const Spacer(),
                        ProgressRing(
                          value: frac.clamp(0, 1),
                          size: 230,
                          stroke: 10,
                          color: Colors.white,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _mmss(s.left),
                                style: const TextStyle(
                                  fontSize: 54,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(s.paused ? 'Đang tạm dừng' : 'còn lại trong ${total.inMinutes} phút', style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        CardBox(
                          color: Colors.white.withValues(alpha: .9),
                          child: Text(
                            rest
                                ? 'Đứng dậy, vươn vai, uống nước. Vòng sau tự bắt đầu.'
                                : 'Dizzy không nhắc việc khác. ${context.appRead.profile.focusPause ? 'Mở app giải trí sẽ gặp khoảng dừng ${context.appRead.profile.pauseSeconds} giây. ' : ''}${_pearlHint(context.appRead)}',
                            style: const TextStyle(color: Color(0xFF1D2B30), height: 1.4),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: BigButton(
                                s.paused ? 'Tiếp tục' : 'Tạm dừng',
                                icon: s.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                color: Colors.white,
                                fg: const Color(0xFF1D2B30),
                                onPressed: s.togglePause,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: BigButton(
                                'Kết thúc',
                                icon: Icons.stop_rounded,
                                color: const Color(0xFF1D2B30),
                                fg: Colors.white,
                                onPressed: () => _confirmEnd(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _pearlHint(AppState a) => a.focusPaid.contains(a.todayK)
      ? 'Hôm nay đã nhận ngọc trai Focus.'
      : 'Hôm nay đủ $pearlFocusGoal phút Focus được +${pearlText(pearlFocusDay)} ngọc trai, đã có ${a.focusMinutesOn(a.todayK)} phút từ các phiên trước.';

  Future<void> _confirmEnd(BuildContext context) async {
    final s = FocusSession.instance;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Kết thúc phiên?'),
        content: Text('Bạn đã học ${(s.studiedSec / 60).round()} phút. Kết thúc bây giờ thì số phút này vẫn được cộng vào $pearlFocusGoal phút Focus hôm nay.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Học tiếp')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kết thúc')),
        ],
      ),
    );
    if (ok == true) s.finish(completed: false);
  }
}

class FocusDoneScreen extends StatelessWidget {
  const FocusDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = FocusSession.instance;
    final app = context.app;
    final ok = s.lastCompleted;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Dizzy(face: ok ? DizzyFace.proud : DizzyFace.hug, size: 150, wear: context.appRead.wear),
              const SizedBox(height: 16),
              Text(ok ? 'Xong phiên rồi' : 'Phiên đã dừng', style: context.tx.headlineMedium),
              const SizedBox(height: 6),
              Text(
                ok ? '${s.lastMinutes} phút tập trung. Ngon lành!' : 'Bạn đã học ${s.lastMinutes} phút. Vậy cũng tính rồi.',
                textAlign: TextAlign.center,
                style: context.tx.bodyLarge,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: _stat(context, '${s.lastMinutes}', 'phút học')),
                  const SizedBox(width: 10),
                  Expanded(child: _stat(context, s.lastPearls > 0 ? '+${pearlText(s.lastPearls)}' : '0', 'ngọc trai', pearl: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _stat(context, '${app.todayLeft}', 'việc còn lại')),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.lastDayMinutes >= pearlFocusGoal
                    ? 'Hôm nay đã đủ $pearlFocusGoal phút Focus.'
                    : 'Hôm nay ${s.lastDayMinutes}/$pearlFocusGoal phút Focus. Thêm ${pearlFocusGoal - s.lastDayMinutes} phút nữa là được +${pearlText(pearlFocusDay)} ngọc trai.',
                textAlign: TextAlign.center,
                style: context.tx.bodySmall,
              ),
              const SizedBox(height: 16),
              for (final h in s.lastTicked) InfoLine(Icons.check_circle, 'Đã tự tick ${h.name} cho hôm nay', color: context.tok.green),
              const Spacer(),
              BigButton(
                'Thêm một phiên',
                outline: true,
                onPressed: () {
                  s.reset();
                  Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const FocusSetupScreen()));
                },
              ),
              const SizedBox(height: 10),
              BigButton(
                'Về Trang chủ',
                onPressed: () {
                  s.reset();
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String v, String l, {bool pearl = false}) => CardBox(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (pearl) ...[const Pearl(), const SizedBox(width: 4)],
            Text(v, style: context.tx.titleLarge),
          ],
        ),
        Text(l, style: context.tx.bodySmall),
      ],
    ),
  );
}

/// Khoảng dừng: hiện khi mở app bị chặn giữa phiên.
class PauseScreen extends StatefulWidget {
  const PauseScreen({super.key, required this.package});
  final String package;
  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> {
  late int left = context.appRead.profile.pauseSeconds;
  final seed = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left <= 1) timer?.cancel();
      setState(() => left--);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String get appName => blockApps.where((a) => a.packages.contains(widget.package)).map((a) => a.name).firstOrNull ?? 'app giải trí';

  /// Xem 1 clip ngắn rồi vào thẳng màn Focus đang chạy. Phiên không dừng trong lúc xem.
  void _clip() {
    final app = context.appRead;
    FocusSession.instance.countPause();
    app.logPause();
    final clips = app.rec.pick(1, app.profile, mood: app.moodToday, ctx: ClipCtx.notif);
    final nav = Navigator.of(context);
    if (clips.isEmpty) {
      nav.pop();
      return;
    }
    nav.pushReplacement(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => ReelScreen(
          clips: clips,
          title: 'giữa phiên',
          doneLabel: 'Quay lại học',
          onDone: () {
            for (final c in clips) {
              app.rec.feedback(c, Signal.focus);
            }
            app.changed();
            final n = Navigator.of(ctx);
            n.popUntil((r) => r.isFirst);
            if (FocusSession.instance.active) n.push(MaterialPageRoute<void>(builder: (_) => const FocusRunScreen()));
          },
        ),
      ),
    );
  }

  void _back() {
    FocusSession.instance.countPause();
    context.appRead.logPause();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = FocusSession.instance;
    final mins = s.left.inMinutes + 1;
    final scene = app.profile.pauseScene;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Sea(height: double.infinity, scene: scene == 'day' ? 'night' : scene, calm: true),
            ),
            if (!const {'day', 'night', 'aurora'}.contains(scene)) const Positioned.fill(child: ColoredBox(color: Color(0x73101A22))),
            SafeArea(
              child: Padding(padding: const EdgeInsets.all(24), child: left > 0 ? _count(context, mins) : _choice(context, mins)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _count(BuildContext context, int mins) {
    final app = context.appRead;
    return Column(
      children: [
        Lbl('Khoảng dừng · bạn đang mở $appName', color: Colors.white),
        const Spacer(),
        Text(
          '$left',
          style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        const Text('giây', style: TextStyle(color: Colors.white70, fontSize: 18)),
        const SizedBox(height: 24),
        Text(
          pauseLine(app.toneToday, mins),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.4, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Hít một hơi theo sóng. Hết ${app.profile.pauseSeconds} giây, bạn tự chọn.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
        const Spacer(),
        BigButton('Quay lại học', icon: Icons.menu_book_outlined, color: Colors.white, fg: const Color(0xFF1D2B30), onPressed: _back),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(16)),
          child: Text(
            intentionLine(app.profile.pledge, mins, seed),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.45, fontStyle: FontStyle.italic),
          ),
        ),
      ],
    );
  }

  Widget _choice(BuildContext context, int mins) {
    final app = context.appRead;
    final s = FocusSession.instance;
    final allow = app.profile.allowMinutes;
    final n = s.pauses + 1;
    Widget opt(IconData ic, String title, String sub, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CardBox(
        color: Colors.white.withValues(alpha: .94),
        onTap: onTap,
        child: Row(
          children: [
            Icon(ic, color: const Color(0xFF1D2B30)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1D2B30), fontSize: 16),
                  ),
                  Text(sub, style: const TextStyle(color: Color(0xFF4A5A60))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(child: Dizzy(face: DizzyFace.gentle, size: 110, wear: context.appRead.wear)),
        const SizedBox(height: 12),
        const Text(
          'Hết 10 giây rồi',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70),
        ),
        Text(
          'Bạn chọn nhé${app.profile.name.isEmpty ? '' : ', ${app.profile.name}'}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          n > 1 ? 'Lần thứ $n trong phiên này. Không sao, quay lại được là giỏi rồi.' : 'Quay lại được là giỏi rồi.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
        const Spacer(),
        opt(Icons.play_circle_outline, 'Xem 1 clip lấy động lực rồi quay lại học', 'Clip ngắn, xem xong vào lại phiên ngay', _clip),
      opt(Icons.menu_book_outlined, 'Quay lại học', 'Còn $mins phút, phiên vẫn chạy', _back),
        opt(
          Icons.timer_outlined,
          allow < 0 ? 'Mở tới hết phiên' : 'Mở $allow phút rồi quay lại',
          allow < 0 ? 'Không dừng nữa trong phiên này' : 'Dizzy gọi bạn sau $allow phút',
          () {
            app.logPause();
            s.allowFor(allow < 0 ? max(1, s.minutesLeftInSession) : allow);
            Navigator.of(context).pop();
            NativeBridge.openApp(widget.package);
          },
        ),
        opt(Icons.stop_circle_outlined, 'Kết thúc phiên', 'Tính ${(s.studiedSec / 60).round()} phút đã học', () {
          app.logPause();
          s.finish(completed: false);
          Navigator.of(context).pop();
        }),
      ],
    );
  }
}
