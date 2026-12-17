// Mở đầu bắt buộc: không có Bỏ qua, không hiện số câu, chỉ có nút quay lại câu trước.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/day.dart';
import '../../data/models.dart';
import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/clips.dart';
import '../../logic/native.dart';
import '../../logic/reminders.dart';
import '../../logic/voice.dart';
import '../../theme.dart';
import '../calendar/calendar.dart';
import '../focus/reel.dart';
import '../settings/account.dart';
import '../widgets/common.dart';
import '../widgets/hold.dart';
import 'chat.dart';

enum Step {
  welcome,
  source,
  notice,
  chat,
  guide1,
  guide2,
  guide3,
  qMoment,
  qMotive,
  qTheme,
  qClip,
  qVibe,
  qTone,
  qIntensity,
  qHabits,
  qSchedule,
  qScroll,
  math,
  year,
  qFeel,
  dontWorry,
  result,
  apps,
  notif,
  hold,
  start,
}

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, this.retake = false, this.onFinished});

  /// Làm lại bộ câu hỏi từ Cài đặt: chỉ đi qua 11 câu hỏi và màn kết quả.
  final bool retake;
  final VoidCallback? onFinished;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  late final List<Step> steps = widget.retake
      ? [Step.qMoment, Step.qMotive, Step.qTheme, Step.qClip, Step.qVibe, Step.qTone, Step.qIntensity, Step.qFeel, Step.result]
      : Step.values;
  int i = 0;
  final nameCtl = TextEditingController();
  final pickedHabits = <String>{'Ôn bài 25 phút', 'Đọc sách 20 phút', 'Uống 8 ly nước'};
  final customHabits = <String>[];
  late Profile p;

  @override
  void initState() {
    super.initState();
    p = Profile.fromJson(context.appRead.profile.toJson());
    nameCtl.text = p.name;
    if (!widget.retake) {
      p
        ..motives = []
        ..themes = []
        ..formats = [];
    }
  }

  @override
  void dispose() {
    nameCtl.dispose();
    super.dispose();
  }

  Step get step => steps[i];

  void next() {
    HapticFeedback.selectionClick();
    if (i == steps.length - 1) {
      _finish();
      return;
    }
    setState(() => i++);
  }

  void back() {
    if (i == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => i--);
  }

  Future<void> _finish() async {
    final app = context.appRead;
    p.need = needFromFeels(p.feels);
    if (widget.retake) {
      app.profile = p..onboarded = true;
      app.changed();
      widget.onFinished?.call();
      if (mounted) Navigator.of(context).pop();
      return;
    }
    p
      ..onboarded = true
      ..tourPending = true;
    app.profile = p;
    final startK = app.todayK;
    for (final pre in habitPresets.where((h) => pickedHabits.contains(h.name))) {
      app.habits.add(
        Habit(
          id: newId(),
          name: pre.name,
          anchor: pre.anchor,
          icon: pre.icon.codePoint.toString(),
          autoFocus: pre.autoFocus,
          startKey: startK,
          goal: pre.goal,
          unit: pre.unit,
        ),
      );
    }
    for (final c in customHabits) {
      app.habits.add(Habit(id: newId(), name: c, startKey: startK));
    }
    app.changed();
    await Reminders.reschedule(app);
    widget.onFinished?.call();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: i == 0 && widget.retake,
      onPopInvokedWithResult: (did, _) {
        if (!did) back();
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
        child: KeyedSubtree(key: ValueKey(step), child: _page(context)),
      ),
    );
  }

  void toggle(List<String> list, String id, {int? max}) {
    setState(() {
      if (list.contains(id)) {
        list.remove(id);
      } else if (max == null || list.length < max) {
        list.add(id);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Chọn tối đa $max. Bỏ một lựa chọn để đổi.')));
      }
    });
  }

  Widget _page(BuildContext context) {
    final t = context.tok;
    final name = nameCtl.text.trim().isEmpty ? 'bạn' : nameCtl.text.trim();
    VoidCallback? backFn = (i == 0 && !widget.retake) ? null : back;
    switch (step) {
      case Step.welcome:
        return Scaffold(
          resizeToAvoidBottomInset: true,
          body: Column(
            children: [
              const Sea(
                height: 290,
                child: Align(
                  alignment: Alignment(0, -.2),
                  child: Dizzy(face: DizzyFace.wink, size: 130),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    children: [
                      Text('Chào bạn, mình là Dizzy', textAlign: TextAlign.center, style: context.tx.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Mình giúp bạn bắt đầu học, và quay lại khi lỡ bị cuốn đi.',
                        textAlign: TextAlign.center,
                        style: context.tx.bodyMedium?.copyWith(color: t.ink2),
                      ),
                      const SizedBox(height: 24),
                      const Lbl('Mình gọi bạn là gì?'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: nameCtl,
                        maxLength: 20,
                        textCapitalization: TextCapitalization.words,
                        style: context.tx.titleMedium,
                        decoration: const InputDecoration(hintText: 'Tên hoặc biệt danh'),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => nameCtl.text.trim().isEmpty ? null : _saveName(),
                      ),
                      Text('Không cần tài khoản. Tên chỉ lưu trên máy này, trừ khi bạn đăng nhập.', style: context.tx.bodySmall),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BigButton(
                        nameCtl.text.trim().isEmpty ? 'Nhập tên để bắt đầu' : 'Bắt đầu với tên ${nameCtl.text.trim()}',
                        onPressed: nameCtl.text.trim().isEmpty ? null : _saveName,
                      ),
                      const SizedBox(height: 4),
                      ListenableBuilder(
                        listenable: context.appRead.account,
                        builder: (context, _) => switch (context.appRead.account.session) {
                          // Người đã có tài khoản thì lấy dữ liệu về, khỏi làm lại bộ câu hỏi.
                          null => TextButton(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccountScreen(welcome: true))),
                            child: Text(
                              'Đã có tài khoản? Đăng nhập',
                              style: TextStyle(color: t.ink, fontWeight: FontWeight.w700),
                            ),
                          ),
                          final s => Text('Đã đăng nhập ${s.email}.', style: context.tx.bodySmall),
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      case Step.source:
        return _single('Bạn biết DisGret từ đâu?', 'Để nhóm biết nên kể về app ở đâu.', sources, p.source, (v) => p.source = v, backFn);
      case Step.notice:
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RoundIcon(Icons.arrow_back_ios_new, filled: false, onTap: back, tooltip: 'Quay lại'),
                  ),
                  const SizedBox(height: 8),
                  CardBox(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Dizzy(face: DizzyFace.notice, size: 40, bob: false),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text('Dizzy', style: context.tx.titleSmall),
                                  const Spacer(),
                                  Text('bây giờ', style: context.tx.bodySmall),
                                ],
                              ),
                              Text('$name ơi, mình cần nói chuyện chút.', style: context.tx.bodyMedium),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  InfoLine(Icons.touch_app_outlined, 'Dizzy vừa nhắn bạn, chạm để đọc'),
                  const Spacer(),
                  Text('$name, tới lúc tụi mình nói chuyện về những gì đang xảy ra rồi!', textAlign: TextAlign.center, style: context.tx.headlineSmall),
                  const SizedBox(height: 16),
                  const Dizzy(face: DizzyFace.notice, size: 150),
                  const SizedBox(height: 12),
                  Text('Chuyện riêng, nên mình nhắn tin cho bạn.', style: context.tx.bodySmall),
                  const Spacer(),
                  BigButton('Nhắn với Dizzy', icon: Icons.chat_bubble_outline, onPressed: next),
                ],
              ),
            ),
          ),
        );
      case Step.chat:
        return ChatScreen(name: name, onDone: next, onBack: back);
      case Step.guide1:
        return _guide(
          const Dizzy(face: DizzyFace.reel, size: 150),
          'Giữ 3 giây, xem 3 clips, rồi vào học',
          'Nút tròn giữa thanh dưới. Giữ đủ 3 giây (thả tay là huỷ). Dizzy chiếu 3 clips hợp với bạn (bấm X để vào học luôn), rồi bạn chọn thời gian học. Lời nhắc động lực có thể kèm 1 clip. Ngoài ra app không có trang lướt clip.',
        );
      case Step.guide2:
        return _guide(
          Stack(
            alignment: Alignment.center,
            children: [
              const Sea(height: 170, calm: true),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: t.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.ink, width: 3),
                ),
                alignment: Alignment.center,
                child: Text('10', style: context.tx.headlineMedium),
              ),
            ],
          ),
          'Mở app giải trí giữa giờ học? Dừng 10 giây đã',
          'Trong phiên Focus, mở YouTube hay TikTok sẽ gặp khoảng dừng 10 giây trên nền biển. Hết 10 giây, bạn tự chọn quay lại học hay mở tiếp.',
        );
      case Step.guide3:
        return _guide(
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(longDate(context.appRead.today), style: context.tx.labelMedium),
                const SizedBox(height: 8),
                _miniEvent(context, 'Toán rời rạc', t.slate2),
                _miniEvent(context, 'Lập trình', t.slate2),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: t.amberT, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 16, color: t.amber),
                      const SizedBox(width: 6),
                      Text(
                        'Còn 2 việc chưa làm',
                        style: TextStyle(color: t.amber, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                _miniEvent(context, 'Dạy kèm Toán', t.green),
              ],
            ),
          ),
          'Dizzy nhắc vào lúc bạn rảnh',
          'Thêm việc không cần ghi giờ. Dizzy xem thời khoá biểu, tìm khoảng trống rồi nhắc: “Hôm nay bạn còn 2 việc chưa làm”. Lúc bận, lúc Focus và từ 22:00 tới 07:00 Dizzy im lặng.',
        );
      case Step.qMoment:
        return _single('Bạn hay vướng nhất ở lúc nào?', 'Chọn 1. Dizzy sẽ ưu tiên giúp bạn ở lúc đó.', moments, p.moment, (v) => p.moment = v, backFn);
      case Step.qMotive:
        return _multi('Điều gì làm bạn muốn cố gắng?', 'Chọn tối đa 3. Clip động lực sẽ xoay quanh những điều này.', motives, p.motives, 3);
      case Step.qTheme:
        return _multi(
          'Bạn thích xem clip về chủ đề gì?',
          'Chọn tối đa 3. Dizzy lấy clip từ đây trước, thỉnh thoảng thử chủ đề khác.',
          themes,
          p.themes,
          3,
          extra: p.themes.contains('sport')
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    const Lbl('Thể thao nào?'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final s in sports) ChoiceChipX(s.label, selected: p.sports.contains(s.id), onTap: () => toggle(p.sports, s.id))],
                    ),
                  ],
                )
              : null,
        );
      case Step.qClip:
        final anyFmt = p.formats.isEmpty;
        return StepScaffold(
          onBack: back,
          title: 'Kiểu clip nào làm bạn muốn học?',
          sub: 'Chọn bao nhiêu cũng được.',
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            for (final o in formats)
              OptionTile(title: o.label, sub: o.sub, icon: o.icon, selected: p.formats.contains(o.id), onTap: () => toggle(p.formats, o.id)),
            OptionTile(title: formatAny.label, sub: formatAny.sub, icon: formatAny.icon, selected: anyFmt, onTap: () => setState(() => p.formats.clear())),
            const SizedBox(height: 8),
            const Lbl('Ngôn ngữ'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final o in langs) ChoiceChipX(o.label, selected: p.lang == o.id, onTap: () => setState(() => p.lang = o.id))],
            ),
            const SizedBox(height: 6),
            Text('Đa số clip là tiếng Anh có chữ ngắn. Chọn “Chỉ tiếng Việt” thì ít clip hơn, dễ lặp lại hơn.', style: context.tx.bodySmall),
            const SizedBox(height: 16),
            const Lbl('Độ dài'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in lengths) ChoiceChipX(o.label, selected: '${p.maxLen}' == o.id, onTap: () => setState(() => p.maxLen = int.parse(o.id))),
              ],
            ),
          ],
        );
      case Step.qVibe:
        return StepScaffold(
          onBack: back,
          title: 'Lúc cần động lực, bạn muốn clip thế nào?',
          sub: 'Chọn 1.',
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            for (final o in energies)
              OptionTile(title: o.label, sub: o.sub, icon: o.icon, multi: false, selected: p.energy == o.id, onTap: () => setState(() => p.energy = o.id)),
            const SizedBox(height: 8),
            const Lbl('Không muốn thấy'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in nevers)
                  ChoiceChipX(o.label, icon: p.never.contains(o.id) ? Icons.block : null, selected: p.never.contains(o.id), onTap: () => toggle(p.never, o.id)),
              ],
            ),
            const SizedBox(height: 6),
            Text('Clip có nhãn này sẽ không bao giờ hiện. Đổi được trong Cài đặt.', style: context.tx.bodySmall),
          ],
        );
      case Step.qTone:
        return StepScaffold(
          onBack: back,
          title: 'Dizzy nên nói với bạn kiểu nào?',
          sub: 'Dùng cho lời nhắc, khoảng dừng 10 giây và lời chào clip.',
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            for (final o in tones) OptionTile(title: o.label, sub: o.sub, multi: false, selected: p.tone == o.id, onTap: () => setState(() => p.tone = o.id)),
          ],
        );
      case Step.qIntensity:
        return StepScaffold(
          onBack: back,
          title: 'Dizzy nhắc bạn dày cỡ nào?',
          sub: 'Đổi lúc nào cũng được trong Cài đặt.',
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            for (final o in levels)
              OptionTile(title: o.label, sub: o.sub, icon: o.icon, multi: false, selected: p.level == o.id, onTap: () => setState(() => p.level = o.id)),
            const SizedBox(height: 8),
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Lbl('Mỗi việc, mỗi ngày'),
                  const SizedBox(height: 10),
                  for (final (n, a, b) in const [
                    ('1', 'Nhắc nhẹ', 'Đến giờ rảnh, còn việc chưa làm'),
                    ('2', 'Nhắc động lực', 'Câu bạn tự viết hoặc 1 clip'),
                    ('3', 'Hỏi bạn', '“Dời hay làm bản nhỏ?”'),
                    ('■', 'Dừng', 'Hôm nay không nhắc việc đó nữa'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: t.cell,
                            child: Text(n, style: context.tx.labelMedium),
                          ),
                          const SizedBox(width: 10),
                          Text(a, style: context.tx.titleSmall),
                          const SizedBox(width: 8),
                          Expanded(child: Text(b, style: context.tx.bodySmall)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const InfoLine(Icons.bedtime_outlined, 'Từ 22:00 đến 07:00 Dizzy luôn im lặng.'),
          ],
        );
      case Step.qHabits:
        return StepScaffold(
          onBack: back,
          title: 'Tháng này bạn muốn giữ thói quen nào?',
          sub: 'Mỗi ngày tick đã làm hoặc chưa. Giữa tháng vẫn thêm được.',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Đã chọn ${pickedHabits.length + customHabits.length}', style: context.tx.bodySmall),
              const SizedBox(height: 8),
              BigButton('Tiếp tục', onPressed: next),
            ],
          ),
          children: [
            for (final g in ['Học tập', 'Thể chất', 'Tinh thần']) ...[
              Lbl(g),
              const SizedBox(height: 8),
              for (final h in habitPresets.where((h) => h.group == g))
                OptionTile(
                  title: h.name,
                  icon: h.icon,
                  selected: pickedHabits.contains(h.name),
                  onTap: () => setState(() => pickedHabits.contains(h.name) ? pickedHabits.remove(h.name) : pickedHabits.add(h.name)),
                ),
              const SizedBox(height: 6),
            ],
            for (final c in customHabits) OptionTile(title: c, icon: Icons.edit_outlined, selected: true, onTap: () => setState(() => customHabits.remove(c))),
            SmallButton(
              'Tự thêm thói quen',
              icon: Icons.add,
              onPressed: () async {
                final v = await askText(context, 'Thói quen mới', 'Ví dụ: Học từ vựng 15 phút');
                if (v != null && v.trim().isNotEmpty) setState(() => customHabits.add(v.trim()));
              },
            ),
          ],
        );
      case Step.qSchedule:
        return StepScaffold(
          onBack: back,
          title: 'Bạn có thời khoá biểu không?',
          sub: 'Dizzy chỉ nhắc vào giờ trống, nên cần biết lúc nào bạn bận.',
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            OptionTile(
              title: 'Nhập file lịch (.ics)',
              sub: context.app.events.isEmpty ? 'Xuất từ Google Calendar hoặc cổng thông tin trường' : 'Đã có ${context.app.events.length} buổi',
              icon: Icons.upload_file,
              selected: false,
              multi: false,
              onTap: () async {
                final n = await importIcs(context);
                if (n > 0 && mounted) setState(() {});
              },
            ),
            OptionTile(
              title: 'Tự nhập tuần mẫu',
              sub: 'Vài phút, lặp lại tới hết học kỳ',
              icon: Icons.edit_calendar_outlined,
              selected: false,
              multi: false,
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WeekTemplateScreen()));
                if (mounted) setState(() {});
              },
            ),
            OptionTile(title: 'Để sau', sub: 'Dizzy nhắc theo giờ bạn hay làm việc đó', icon: Icons.schedule, selected: false, multi: false, onTap: next),
            const SizedBox(height: 8),
            Text('Ví dụ: ô đậm là giờ bận, phần còn lại là giờ Dizzy được nhắc', style: context.tx.bodySmall),
            const SizedBox(height: 8),
            _weekPreview(context),
          ],
        );
      case Step.qScroll:
        return _single(
          'Mỗi ngày bạn đang lướt khoảng bao lâu?',
          'Không cần chính xác. Đoán gần đúng là được.',
          scrollBands,
          '${p.scrollBand}',
          (v) => p.scrollBand = int.parse(v),
          back,
        );
      case Step.math:
        final h = scrollMid[p.scrollBand];
        final month = (h * 30).round();
        final year = (h * 365 / 24).round();
        return StepScaffold(
          onBack: back,
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            Text('Tính nhanh nhé, $name', style: context.tx.headlineMedium),
            const SizedBox(height: 24),
            _bigNum(context, _fmt(h), 'giờ mỗi ngày'),
            Icon(Icons.arrow_downward, color: t.ink2),
            _bigNum(context, '$month', 'giờ mỗi tháng'),
            Icon(Icons.arrow_downward, color: t.ink2),
            _bigNum(context, '$year', 'ngày mỗi năm', color: t.red),
            const SizedBox(height: 8),
            Text('…trôi vào việc lướt', textAlign: TextAlign.center, style: context.tx.titleMedium),
            const SizedBox(height: 20),
            Text(
              'Lấy giữa khoảng bạn chọn (${scrollBands[p.scrollBand].label.toLowerCase()}): ${_fmt(h)} giờ × 365 ngày ÷ 24 ≈ $year ngày.',
              style: context.tx.bodySmall,
            ),
          ],
        );
      case Step.year:
        final scroll = (scrollMid[p.scrollBand] * 365 / 24).round();
        const free = 122;
        return StepScaffold(
          onBack: back,
          title: 'Đây là một năm của bạn',
          sub: 'Mỗi chấm là 1 ngày. Trừ ngủ, học, ăn uống và việc vặt, còn khoảng $free ngày rảnh.',
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            Wrap(
              spacing: 3,
              runSpacing: 3,
              children: [
                for (var d = 0; d < 365; d++)
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: d < 365 - free ? t.miss : (d < 365 - free + min(scroll, free) ? t.red : t.green)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              children: [_legend(context, t.miss, 'Ngủ, học, việc khác'), _legend(context, t.green, 'Thời gian rảnh'), _legend(context, t.red, 'Lướt')],
            ),
            const SizedBox(height: 16),
            Text('${min(scroll, free)} trên $free ngày rảnh đang dành cho việc lướt.', style: context.tx.titleMedium),
          ],
        );
      case Step.qFeel:
        return _multi('Lướt xong, bạn có thấy như vậy không?', 'Chọn những gì đúng với bạn.', feels, p.feels, null);
      case Step.dontWorry:
        return StepScaffold(
          onBack: back,
          bottom: BigButton('Tiếp tục', onPressed: next),
          children: [
            const SizedBox(height: 40),
            const Center(child: Dizzy(face: DizzyFace.hug, size: 170)),
            const SizedBox(height: 24),
            Text('Đừng lo, $name. Chuyện đó sắp thay đổi!', textAlign: TextAlign.center, style: context.tx.headlineMedium),
            const SizedBox(height: 12),
            Text(
              'Với DisGret, bạn không cần ý chí sắt đá. Chỉ cần bắt đầu, và quay lại khi lỡ trượt.',
              textAlign: TextAlign.center,
              style: context.tx.bodyLarge?.copyWith(color: t.ink2),
            ),
          ],
        );
      case Step.result:
        p.need = needFromFeels(p.feels);
        return ResultScreen(profile: p, onBack: back, onNext: next, retake: widget.retake);
      case Step.apps:
        return _AppsStep(p: p, onBack: back, onNext: next);
      case Step.notif:
        final app = context.appRead;
        final tone = p.tone;
        return StepScaffold(
          onBack: back,
          title: 'Dizzy sẽ nhắc bạn như thế này',
          sub: 'Theo giọng ${labelOf(tones, tone)}, mức ${labelOf(levels, p.level)} bạn vừa chọn.',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BigButton(
                'Cho phép thông báo',
                icon: Icons.notifications_outlined,
                onPressed: () async {
                  final ok = await Reminders.requestPermission();
                  p.notifAllowed = ok;
                  next();
                },
              ),
              const SizedBox(height: 8),
              BigButton('Để sau', outline: true, onPressed: next),
            ],
          ),
          children: [
            _notifCard(context, '15:40', step1(tone, 2, ['Ôn bài 25 phút', 'Nộp bài tập Toán'], '17:00')),
            _notifCard(context, '16:40', step3(tone, 'Ôn bài', '19:30'), actions: const ['Dời 19:30', 'Bản nhỏ 10 phút']),
            const SizedBox(height: 12),
            const InfoLine(Icons.bedtime_outlined, '22:00 đến 07:00: im lặng, không ngoại lệ'),
            const InfoLine(Icons.event_busy_outlined, 'Không nhắc khi bạn đang có lịch bận hoặc đang Focus'),
            const InfoLine(Icons.visibility_off_outlined, 'Lời nhắc không bao giờ nhắc tên app hay nội dung bạn xem'),
            if (app.events.isEmpty) const InfoLine(Icons.info_outline, 'Chưa có thời khoá biểu: Dizzy coi 07:00–22:00 là giờ trống.'),
          ],
        );
      case Step.hold:
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RoundIcon(Icons.arrow_back_ios_new, filled: false, onTap: back, tooltip: 'Quay lại'),
                  ),
                  const Spacer(),
                  Text('Sẵn sàng sống phiên bản tốt nhất của mình chưa, $name?', textAlign: TextAlign.center, style: context.tx.headlineMedium),
                  const SizedBox(height: 12),
                  Text('Giữ ngón tay trên nút để xác nhận', style: context.tx.bodyMedium?.copyWith(color: t.ink2)),
                  const SizedBox(height: 40),
                  const Dizzy(face: DizzyFace.notice, size: 110),
                  const SizedBox(height: 24),
                  HoldButton(onDone: next, duration: const Duration(milliseconds: 1800)),
                  const Spacer(),
                ],
              ),
            ),
          ),
        );
      case Step.start:
        return Scaffold(
          body: Column(
            children: [
              const Sea(
                height: 280,
                child: Align(
                  alignment: Alignment(0, -.1),
                  child: Dizzy(face: DizzyFace.cheer, size: 130),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Xong rồi, $name', style: context.tx.headlineMedium),
                        const SizedBox(height: 6),
                        Text('Thay lướt vô thức bằng thói quen tốt, cùng Dizzy', style: context.tx.bodyLarge?.copyWith(color: t.ink2)),
                        const SizedBox(height: 20),
                        for (final (ic, s) in const [
                          (Icons.play_circle_outline, 'Clip động lực đúng kiểu bạn: 3 clips trước giờ học, 1 clip trong lời nhắc'),
                          (Icons.pause_circle_outline, 'Dừng 10 giây trước app giải trí trong giờ Focus'),
                          (Icons.event_available_outlined, 'Thói quen, lịch và lời nhắc vào giờ rảnh'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                IconBox(ic),
                                const SizedBox(width: 12),
                                Expanded(child: Text(s, style: context.tx.bodyMedium)),
                              ],
                            ),
                          ),
                        const Spacer(),
                        BigButton('Bắt đầu hành trình', icon: Icons.arrow_forward, onPressed: next),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  void _saveName() {
    p.name = nameCtl.text.trim();
    FocusScope.of(context).unfocus();
    next();
  }

  String _fmt(double h) => h == h.roundToDouble() ? '${h.round()}' : h.toString().replaceAll('.', ',');

  Widget _bigNum(BuildContext context, String n, String unit, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        Text(n, style: context.tx.displaySmall?.copyWith(fontSize: 54, color: color)),
        Text(unit, style: context.tx.titleMedium?.copyWith(color: context.tok.ink2)),
      ],
    ),
  );

  Widget _legend(BuildContext context, Color c, String s) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(s, style: context.tx.bodySmall),
    ],
  );

  Widget _miniEvent(BuildContext context, String s, Color c) => Container(
    margin: const EdgeInsets.symmetric(vertical: 4),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: c.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(10),
      border: Border(left: BorderSide(color: c, width: 3)),
    ),
    child: Text(s, style: context.tx.labelMedium),
  );

  Widget _weekPreview(BuildContext context) {
    final t = context.tok;
    final app = context.app;
    final monday = addDays(app.today, -(app.today.weekday - 1));
    return CardBox(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          for (var d = 0; d < 7; d++)
            Expanded(
              child: Column(
                children: [
                  Text(weekdayShort[d], style: context.tx.labelMedium),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 90,
                    child: Stack(
                      children: [
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(color: t.cell, borderRadius: BorderRadius.circular(6)),
                        ),
                        for (final e in (app.events.isEmpty ? _sampleWeek(d) : app.eventsOn(addDays(monday, d)).map((e) => (e.start, e.end))))
                          Positioned(
                            left: 3,
                            right: 3,
                            top: 90 * ((e.$1 - 420).clamp(0, 900)) / 900,
                            height: max(4, 90 * (e.$2 - e.$1) / 900),
                            child: Container(
                              decoration: BoxDecoration(color: t.slate2, borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<(int, int)> _sampleWeek(int d) => switch (d) {
    0 => [(450, 570), (780, 900)],
    1 => [(540, 720), (1200, 1245)],
    2 => [(450, 570), (780, 900), (1020, 1110)],
    3 => [(450, 690)],
    _ => [],
  };

  Widget _notifCard(BuildContext context, String time, String body, {List<String> actions = const []}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: CardBox(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Dizzy(face: DizzyFace.happy, size: 30, bob: false),
              const SizedBox(width: 8),
              Text('Dizzy', style: context.tx.titleSmall),
              const Spacer(),
              Text(time, style: context.tx.bodySmall),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: context.tx.bodyMedium),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [for (final a in actions) Padding(padding: const EdgeInsets.only(right: 8), child: SmallButton(a))],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _guide(Widget art, String title, String body) => StepScaffold(
    onBack: back,
    bottom: BigButton('Tiếp tục', onPressed: next),
    children: [
      const SizedBox(height: 24),
      Center(child: art),
      const SizedBox(height: 28),
      Text(title, style: context.tx.headlineMedium),
      const SizedBox(height: 12),
      Text(body, style: context.tx.bodyLarge?.copyWith(color: context.tok.ink2)),
    ],
  );

  Widget _single(String title, String sub, List<Opt> opts, String value, void Function(String) set, VoidCallback? onBack) => StepScaffold(
    onBack: onBack,
    title: title,
    sub: sub,
    bottom: BigButton('Tiếp tục', onPressed: value.isEmpty ? null : next),
    children: [
      for (final o in opts)
        OptionTile(
          title: o.label,
          sub: o.sub,
          icon: o.icon == Icons.circle_outlined ? null : o.icon,
          multi: false,
          selected: value == o.id,
          onTap: () => setState(() => set(o.id)),
        ),
    ],
  );

  Widget _multi(String title, String sub, List<Opt> opts, List<String> list, int? max, {Widget? extra}) => StepScaffold(
    onBack: back,
    title: title,
    sub: sub,
    bottom: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (max != null) Text('Đã chọn ${list.length}/$max', style: context.tx.bodySmall),
        const SizedBox(height: 8),
        BigButton('Tiếp tục', onPressed: list.isEmpty ? null : next),
      ],
    ),
    children: [
      for (final o in opts)
        OptionTile(
          title: o.label,
          sub: o.sub,
          icon: o.icon,
          selected: list.contains(o.id),
          enabled: max == null || list.length < max,
          onTap: () => toggle(list, o.id, max: max),
        ),
      ?extra,
    ],
  );
}

Future<String?> askText(BuildContext context, String title, String hint, {String initial = '', int maxLength = 40}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: maxLength,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Huỷ')),
        TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Lưu')),
      ],
    ),
  );
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.profile, required this.onBack, required this.onNext, this.retake = false});
  final Profile profile;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final bool retake;
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  ClipItem? sample;

  @override
  void initState() {
    super.initState();
    final app = context.appRead;
    final picked = app.rec.pick(1, widget.profile, mood: app.moodToday, ctx: ClipCtx.notif);
    sample = picked.isEmpty ? null : picked.first;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final app = context.app;
    String names(List<Opt> o, List<String> ids) => ids.isEmpty ? 'Gì cũng được' : ids.map((i) => labelOf(o, i)).join(', ');
    final rows = [
      ('Vướng lúc', labelOf(moments, p.moment)),
      ('Động lực', names(motives, p.motives)),
      ('Chủ đề', '${names(themes, p.themes)}${p.sports.isEmpty ? '' : ' · ${names(sports, p.sports)}'}'),
      ('Kiểu clip', names(formats, p.formats)),
      ('Năng lượng · Không xem', '${labelOf(energies, p.energy)}${p.never.isEmpty ? '' : ' · ${names(nevers, p.never)}'}'),
      ('Giọng · Mức nhắc', '${labelOf(tones, p.tone)} · ${labelOf(levels, p.level)}'),
      ('Sau khi lướt cần', p.need == 'comfort' ? 'Được vỗ về trước' : 'Được thúc một chút'),
      ('Ngôn ngữ · Độ dài', '${labelOf(langs, p.lang)} · ${labelOf(lengths, '${p.maxLen}')}'),
    ];
    final liked = sample != null && app.clipState.liked.contains(sample!.id);
    return StepScaffold(
      onBack: widget.onBack,
      title: 'Bộ động lực của bạn',
      sub: 'Mỗi clip trong thư viện có nhãn giống vậy. Dizzy chọn clip trùng nhãn nhất, xáo trộn để mỗi lần một clip mới. Đổi được trong Cài đặt.',
      bottom: BigButton(widget.retake ? 'Lưu hồ sơ' : 'Tiếp tục', onPressed: widget.onNext),
      children: [
        CardBox(
          child: Column(
            children: [
              for (final (k, v) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 120, child: Text(k, style: context.tx.bodySmall)),
                      Expanded(child: Text(v, style: context.tx.titleSmall)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (sample != null) ...[
          const SizedBox(height: 18),
          const Lbl('Thử một clip mẫu'),
          const SizedBox(height: 8),
          ClipCard(
            clip: sample!,
            liked: liked,
            onHeart: () {
              app.rec.feedback(sample!, liked ? Signal.unheart : Signal.heart);
              app.changed();
            },
          ),
          const SizedBox(height: 8),
          Text('Thả tim nếu hợp, Dizzy sẽ chọn thêm clip giống vậy. Lượt tim chỉ mình bạn thấy.', style: context.tx.bodySmall),
        ],
      ],
    );
  }
}

class _AppsStep extends StatefulWidget {
  const _AppsStep({required this.p, required this.onBack, required this.onNext});
  final Profile p;
  final VoidCallback onBack;
  final VoidCallback onNext;
  @override
  State<_AppsStep> createState() => _AppsStepState();
}

class _AppsStepState extends State<_AppsStep> {
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final t = context.tok;
    return StepScaffold(
      onBack: widget.onBack,
      title: 'App nào hay kéo bạn đi?',
      sub: 'Chạm để chọn. Dizzy chỉ biết tên app và thời gian dùng, không đọc nội dung.',
      bottom: BigButton(
        p.blocked.isEmpty ? 'Không chặn app nào' : 'Chặn ${p.blocked.length} app trong giờ Focus',
        onPressed: () async {
          if (p.blocked.isNotEmpty && Theme.of(context).platform == TargetPlatform.android && !await NativeBridge.accessibilityEnabled()) {
            if (!context.mounted) return;
            await showAccessibilityExplainer(context);
          }
          widget.onNext();
        },
      ),
      children: [
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .8,
          children: [
            for (final a in blockApps)
              Semantics(
                selected: p.blocked.contains(a.id),
                button: true,
                label: a.name,
                child: GestureDetector(
                  onTap: () => setState(() => p.blocked.contains(a.id) ? p.blocked.remove(a.id) : p.blocked.add(a.id)),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: a.color,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: p.blocked.contains(a.id) ? t.ring : Colors.transparent, width: 3),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              a.name.characters.first,
                              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (p.blocked.contains(a.id))
                            Positioned(
                              right: -4,
                              top: -4,
                              child: CircleAvatar(
                                radius: 10,
                                backgroundColor: t.green,
                                child: const Icon(Icons.check, size: 13, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tx.labelMedium),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        CardBox(
          child: Column(
            children: [
              Row(
                children: [
                  IconBox(Icons.timer_outlined, bg: t.amberT, fg: t.amber),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Trong giờ Focus', style: context.tx.titleSmall),
                        Text('Mở app này sẽ gặp khoảng dừng 10 giây', style: context.tx.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconBox(Icons.lock_open, bg: t.greenT, fg: t.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ngoài giờ Focus', style: context.tx.titleSmall),
                        Text('Không chặn. Bạn dùng thoải mái', style: context.tx.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> showAccessibilityExplainer(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  builder: (ctx) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bật quyền để Dizzy hiện khoảng dừng', style: ctx.tx.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Android cần quyền Trợ năng để biết bạn vừa mở app nào trong giờ Focus. DisGret chỉ đọc tên app, không đọc nội dung màn hình, và không gửi gì ra khỏi máy.',
            style: ctx.tx.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text('Trong Cài đặt: Trợ năng › Ứng dụng đã tải xuống › DisGret › Bật.', style: ctx.tx.bodySmall),
          const SizedBox(height: 16),
          BigButton(
            'Mở Cài đặt Trợ năng',
            onPressed: () {
              Navigator.pop(ctx);
              NativeBridge.openAccessibilitySettings();
            },
          ),
          const SizedBox(height: 8),
          BigButton('Để sau', outline: true, onPressed: () => Navigator.pop(ctx)),
        ],
      ),
    ),
  ),
);
