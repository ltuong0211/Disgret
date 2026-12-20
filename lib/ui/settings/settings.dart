// Cài đặt: tài khoản (không bắt buộc), nhắc nhở, động lực, Focus; có Xuất .json và Xoá toàn bộ.
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/day.dart';
import '../../data/models.dart';
import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/reminders.dart';
import '../../logic/voice.dart';
import '../../theme.dart';
import '../calendar/calendar.dart';
import '../focus/focus.dart';
import '../onboarding/onboarding.dart';
import '../widgets/common.dart';
import '../../release.dart';
import 'account.dart';

void _push(BuildContext c, Widget w) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => w));

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.profile;
    final t = context.tok;
    final weekly = app.events.where((e) => e.days.isNotEmpty).fold(0, (a, e) => a + e.days.length);
    return ListenableBuilder(listenable: app.account, builder: (context, _) => _body(context, app, p, t, weekly, app.account.session != null));
  }

  Widget _body(BuildContext context, AppState app, Profile p, Tok t, int weekly, bool signedIn) {
    return StepScaffold(
      title: 'Cài đặt',
      children: [
        CardBox(
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: t.pri,
                child: Text(
                  p.name.isEmpty ? 'D' : p.name.characters.first.toUpperCase(),
                  style: TextStyle(color: t.onPri, fontWeight: FontWeight.w800, fontSize: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name.isEmpty ? 'Bạn' : p.name, style: context.tx.titleMedium),
                    Text(signedIn ? 'Dùng chung dữ liệu trên các máy' : 'Dùng trên máy này', style: context.tx.bodySmall),
                  ],
                ),
              ),
              SmallButton(
                'Đổi tên',
                onPressed: () async {
                  final v = await askText(context, 'Dizzy gọi bạn là gì?', 'Tên hoặc biệt danh', initial: p.name, maxLength: 20);
                  if (v != null) {
                    app.profile.name = v.trim();
                    app.changed();
                  }
                },
              ),
            ],
          ),
        ),
        if (accountsOn)
          _group(context, 'Tài khoản', [
          _row(
            context,
            Icons.cloud_outlined,
            signedIn ? app.account.session!.email : 'Đăng nhập',
            signedIn ? syncText(app.account) : 'Dùng chung dữ liệu với máy tính',
            () => _push(context, const AccountScreen()),
          ),
        ]),
        _group(context, 'Dizzy và nhắc nhở', [
          _row(context, Icons.record_voice_over_outlined, 'Giọng của Dizzy', labelOf(tones, p.tone), () => _push(context, const RemindSettings())),
          _row(context, Icons.notifications_none, 'Mức nhắc', labelOf(levels, p.level), () => _push(context, const RemindSettings())),
          _row(context, Icons.bedtime_outlined, 'Giờ im lặng', '22:00 – 07:00', null),
          _row(context, Icons.nights_stay_outlined, 'Tổng kết cuối ngày', p.daySummary ? '21:00' : 'Tắt', () => _push(context, const RemindSettings())),
        ]),
        _group(context, 'Động lực và clip', [
          _row(
            context,
            Icons.tune,
            'Hồ sơ động lực',
            '${p.motives.length} động lực · ${p.themes.length} chủ đề · ${p.formats.isEmpty ? 'mọi kiểu clip' : '${p.formats.length} kiểu clip'}',
            () => _push(context, const ProfileSettings()),
          ),
          _row(context, Icons.handshake_outlined, 'Thoả thuận động lực', 'Câu tự viết, phần thưởng', () => _editPledge(context)),
          _row(context, Icons.replay, 'Làm lại bộ câu hỏi', null, () => _retake(context)),
        ]),
        _group(context, 'Focus và khoảng dừng', [
          _row(context, Icons.front_hand_outlined, 'App dừng ${p.pauseSeconds} giây', '${p.blocked.length} app', () => _push(context, const BlockSettings())),
          _row(
            context,
            Icons.timer_outlined,
            'Phiên mặc định',
            '${p.focusMinutes} phút · ${switch (p.sound) {
              'sea' => 'Sóng biển',
              'rain' => 'Mưa',
              _ => 'Im lặng',
            }}',
            () => _push(context, const FocusSetupScreen()),
          ),
        ]),
        _group(context, 'Lịch', [
          _row(
            context,
            Icons.calendar_view_week_outlined,
            'Thời khoá biểu',
            weekly == 0 ? 'Chưa có' : 'Tuần mẫu · $weekly buổi',
            () => _push(context, const WeekTemplateScreen()),
          ),
          _row(context, Icons.upload_file, 'Nhập file lịch (.ics)', null, () => importIcs(context)),
        ]),
        _group(context, 'Giao diện', [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                IconBox(Icons.contrast),
                const SizedBox(width: 12),
                Expanded(child: Text('Chủ đề', style: context.tx.titleSmall)),
              ],
            ),
          ),
          Segmented(
            items: const ['Sáng', 'Tối', 'Theo máy'],
            index: ['light', 'dark', 'system'].indexOf(p.themeMode),
            onChanged: (i) {
              p.themeMode = ['light', 'dark', 'system'][i];
              app.changed();
            },
          ),
          const SizedBox(height: 4),
        ]),
        _group(context, 'Trợ giúp', [
          _row(context, Icons.school_outlined, 'Xem lại hướng dẫn', null, () {
            p.tourPending = true;
            app.changed();
            Navigator.of(context).popUntil((r) => r.isFirst);
          }),
          _row(
            context,
            Icons.lock_outline,
            'Quyền riêng tư',
            signedIn ? 'Dữ liệu ở trên máy và trên tài khoản của bạn' : 'Dữ liệu ở trên máy',
            () => _privacy(context),
          ),
        ]),
        _group(context, 'Dữ liệu', [
          _row(context, Icons.download_outlined, 'Xuất dữ liệu', 'File .json', () async {
            final f = await app.exportFile();
            await SharePlus.instance.share(
              ShareParams(
                files: [XFile(f.path, mimeType: 'application/json')],
                subject: 'Dữ liệu DisGret',
              ),
            );
          }),
          _row(context, Icons.delete_forever_outlined, 'Xoá toàn bộ dữ liệu', null, () => _wipe(context), danger: true),
        ]),
        const SizedBox(height: 16),
        Center(child: Text('DisGret 2.0', style: context.tx.bodySmall)),
      ],
    );
  }

  Widget _group(BuildContext context, String title, List<Widget> rows) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Lbl(title),
        const SizedBox(height: 8),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: rows),
        ),
      ],
    ),
  );

  Widget _row(BuildContext context, IconData ic, String title, String? sub, VoidCallback? onTap, {bool danger = false}) {
    final t = context.tok;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            IconBox(ic, bg: danger ? t.redT : null, fg: danger ? t.red : null),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.tx.titleSmall?.copyWith(color: danger ? t.red : null)),
                  if (sub != null) Text(sub, style: context.tx.bodySmall),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.chevron_right, color: t.slate2),
          ],
        ),
      ),
    );
  }

  void _retake(BuildContext context) {
    _push(context, Onboarding(retake: true, onFinished: () => Navigator.of(context).popUntil((r) => r.isFirst)));
  }

  Future<void> _editPledge(BuildContext context) async {
    final app = context.appRead;
    final v = await askText(context, 'Câu bạn tự viết', 'Ví dụ: Làm vì mẹ, vì mình.', initial: app.profile.pledge, maxLength: 80);
    if (v == null || !context.mounted) return;
    final r = await askText(context, 'Phần thưởng tự hứa', 'Ví dụ: Xong 6 việc thì tối xem 1 tập phim', initial: app.profile.reward, maxLength: 80);
    app.profile
      ..pledge = v.trim()
      ..reward = (r ?? app.profile.reward).trim();
    app.changed();
  }

  void _privacy(BuildContext context) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Quyền riêng tư'),
      content: SingleChildScrollView(
        child: Text(
          '${accountsOn
                  ? 'Không đăng nhập thì thói quen, việc, tâm trạng, lịch đều lưu trong máy này, không gửi lên mạng.\n\n'
                        'Đăng nhập thì tên, hồ sơ động lực, thói quen, việc, lịch, lịch sử Focus, ngọc trai và đồ đã đổi có thêm một bản trên Firebase của Google ở Singapore, để các máy của bạn dùng chung. Tâm trạng thì không gửi đi đâu, dù có đăng nhập hay không.\n\n'
                  : 'Thói quen, việc, tâm trạng, lịch đều lưu trong máy này, không gửi lên mạng.\n\n'}'
              'Clip động lực nằm trên kho Firebase của Google, nên cần mạng để xem clip mới. Kho chỉ thấy máy bạn tải clip nào, không biết bạn là ai trong DisGret.\n\n'
                  'Khoảng dừng 10 giây dùng dịch vụ Hỗ trợ tiếp cận của Android chỉ để biết tên app đang mở trong giờ Focus. Dizzy không đọc nội dung màn hình.\n\n'
                  'Xoá app là mất những gì chỉ có trên máy. Muốn giữ lại, dùng Xuất dữ liệu.',
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Đã hiểu'))],
    ),
  );

  Future<void> _wipe(BuildContext context) async {
    final app = context.appRead;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Xoá toàn bộ dữ liệu?'),
        content: Text(
          'Mọi thói quen, việc, tâm trạng, lịch, ngọc trai và đồ đã đổi sẽ mất, không khôi phục được. '
          '${app.account.session != null ? 'Bạn đang đăng nhập nên dữ liệu trên tài khoản và trên các máy khác cũng bị xoá. Chỉ muốn xoá ở máy này thì đăng xuất rồi chọn xoá khỏi máy này.' : 'Bạn sẽ bắt đầu lại từ màn chào.'}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Thôi')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.tok.red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Xoá hết'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.wipe();
    await Reminders.reschedule(app);
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }
}

/// Hồ sơ động lực: các nhãn Dizzy dùng để chọn clip. Không có mục “clip đã ẩn”.
class ProfileSettings extends StatelessWidget {
  const ProfileSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.profile;
    void save() {
      app.changed();
    }

    Widget single(String title, List<Opt> opts, String cur, void Function(String) set) => _section(context, title, [
      for (final o in opts) ChoiceChipX(o.label, selected: cur == o.id, onTap: () => {set(o.id), save()}),
    ]);
    Widget multi(String title, List<Opt> opts, List<String> cur, {int max = 99}) => _section(context, title, [
      for (final o in opts)
        ChoiceChipX(
          o.label,
          selected: cur.contains(o.id),
          onTap: () {
            if (cur.contains(o.id)) {
              cur.remove(o.id);
            } else if (cur.length < max) {
              cur.add(o.id);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Chọn tối đa $max. Bỏ một mục trước nhé.')));
              return;
            }
            save();
          },
        ),
    ]);
    return StepScaffold(
      title: 'Hồ sơ động lực',
      sub: 'Trước mỗi phiên Focus, Dizzy so nhãn của clip với các lựa chọn dưới đây để gợi ý cho bạn. Chạm để bật, tắt.',
      bottom: BigButton(
        'Làm lại bộ câu hỏi',
        icon: Icons.replay,
        onPressed: () => _push(context, Onboarding(retake: true, onFinished: () => Navigator.of(context).popUntil((r) => r.isFirst))),
      ),
      children: [
        single('Vướng lúc', moments, p.moment, (v) => p.moment = v),
        multi('Động lực · tối đa 3', motives, p.motives, max: 3),
        multi('Chủ đề · tối đa 3', themes, p.themes, max: 3),
        if (p.themes.contains('sport')) multi('Thể thao nào', sports, p.sports),
        multi('Kiểu clip · bỏ trống là gì cũng được', formats, p.formats),
        single('Năng lượng', energies, p.energy, (v) => p.energy = v),
        single('Sau khi lướt cần', const [Opt('comfort', 'Được vỗ về'), Opt('push', 'Được thúc')], p.need, (v) => p.need = v),
        single('Ngôn ngữ', langs, p.lang, (v) => p.lang = v),
        single('Độ dài', lengths, '${p.maxLen}', (v) => p.maxLen = int.parse(v)),
        multi('Không muốn thấy', nevers, p.never),
        const SizedBox(height: 12),
        CardBox(
          child: Row(
            children: [
              IconBox(Icons.favorite, fg: context.tok.red),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Clip bạn đã thả tim', style: context.tx.titleSmall),
                    Text('${app.clipState.liked.length} clip · nhãn của chúng được ưu tiên hơn', style: context.tx.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        InfoLine(Icons.shuffle, 'Mỗi lần xem là clip mới. Dizzy tránh lặp lại 40 clip gần nhất và clip đã xem trong 3 ngày.'),
        if (p.pledge.isNotEmpty || p.reward.isNotEmpty) ...[
          const SizedBox(height: 12),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Thoả thuận động lực', style: context.tx.titleSmall),
                if (p.pledge.isNotEmpty) Text('Câu bạn tự viết: “${p.pledge}”', style: context.tx.bodyMedium),
                if (p.reward.isNotEmpty) Text('Phần thưởng tự hứa: ${p.reward}', style: context.tx.bodyMedium),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

Widget _section(BuildContext context, String title, List<Widget> chips) => Padding(
  padding: const EdgeInsets.only(top: 16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Lbl(title),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: chips),
    ],
  ),
);

class RemindSettings extends StatelessWidget {
  const RemindSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.profile;
    void save() {
      app.changed();
      Reminders.reschedule(app);
    }

    Widget sw(String title, String sub, bool v, void Function(bool) set) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: v,
      onChanged: (x) {
        set(x);
        save();
      },
      title: Text(title, style: context.tx.titleSmall),
      subtitle: Text(sub, style: context.tx.bodySmall),
    );
    return StepScaffold(
      title: 'Nhắc nhở',
      bottom: BigButton('Xem thử thông báo cả ngày', icon: Icons.visibility_outlined, outline: true, onPressed: () => _push(context, const NotifPreview())),
      children: [
        if (!p.notifAllowed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CardBox(
              color: context.tok.amberT,
              child: Row(
                children: [
                  const Expanded(child: Text('Thông báo đang tắt, Dizzy chưa nhắc được.')),
                  SmallButton(
                    'Bật',
                    filled: true,
                    onPressed: () async {
                      final ok = await Reminders.requestPermission();
                      app.profile.notifAllowed = ok;
                      save();
                    },
                  ),
                ],
              ),
            ),
          ),
        const Lbl('Giọng của Dizzy'),
        const SizedBox(height: 8),
        for (final o in tones)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OptionTile(
              title: o.label,
              sub: o.sub,
              selected: p.tone == o.id,
              multi: false,
              onTap: () {
                p.tone = o.id;
                save();
              },
            ),
          ),
        const SizedBox(height: 8),
        const Lbl('Mức nhắc'),
        const SizedBox(height: 8),
        Segmented(
          items: [for (final l in levels) l.label],
          index: levels.indexWhere((l) => l.id == p.level),
          onChanged: (i) {
            p.level = levels[i].id;
            save();
          },
        ),
        const SizedBox(height: 6),
        Text('Cách nhau ${levelGap[p.level]} phút · tối đa ${levelMax[p.level]} lần một ngày · mỗi việc tối đa 3 bước rồi dừng', style: context.tx.bodySmall),
        const SizedBox(height: 12),
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Giờ im lặng 22:00 – 07:00', style: context.tx.titleSmall),
                subtitle: Text('Cố định, không tắt được', style: context.tx.bodySmall),
                trailing: const Icon(Icons.lock_outline),
              ),
              sw('Nhắc vào giờ trống trong lịch', 'Không nhắc khi đang bận hoặc đang Focus', p.freeSlotReminders, (v) => p.freeSlotReminders = v),
              sw('Nhắc chuẩn bị trước lịch', '15 phút trước buổi có bật nhắc', p.prepReminder, (v) => p.prepReminder = v),
              sw('Hỏi tâm trạng hôm qua lúc 07:00', 'Lời nhắc đầu tiên sau giờ im lặng', p.moodAsk, (v) => p.moodAsk = v),
              sw('Tổng kết cuối ngày lúc 21:00', 'Giấc ngủ, chọn việc cho mai', p.daySummary, (v) => p.daySummary = v),
            ],
          ),
        ),
        if ((app.moodToday ?? 3) <= 2) ...[
          const SizedBox(height: 10),
          InfoLine(Icons.favorite_border, 'Hôm nay Dizzy đang nhắc nhẹ hơn vì sáng nay bạn chấm ngày hôm qua chưa vui. Mai tự về như bạn chọn.'),
        ],
      ],
    );
  }
}

class NotifPreview extends StatelessWidget {
  const NotifPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final plans = planDay(app, at: DateTime(app.today.year, app.today.month, app.today.day, 7));
    final t = context.tok;
    return StepScaffold(
      title: 'Thông báo hôm nay',
      sub: 'Giọng ${labelOf(tones, app.toneToday)} · mức ${labelOf(levels, app.levelToday)}',
      children: [
        _card(context, '07:00', 'Chào buổi sáng ☀️ Ngày hôm qua của bạn như thế nào?'),
        for (final p in plans) _card(context, clock(p.at), p.body),
        const SizedBox(height: 8),
        InfoLine(Icons.info_outline, 'Danh sách dựa trên lịch và việc hiện có. Xong việc thì các bước sau tự huỷ.', color: t.slate),
        const SizedBox(height: 12),
        const Lbl('Ba giọng của Dizzy'),
        const SizedBox(height: 8),
        for (final o in tones) _card(context, o.label, toneSample(o.id)),
      ],
    );
  }

  Widget _card(BuildContext context, String when, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: CardBox(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Dizzy(face: DizzyFace.notice, size: 34, bob: false),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Dizzy', style: context.tx.titleSmall),
                    const Spacer(),
                    Text(when, style: context.tx.bodySmall),
                  ],
                ),
                Text(body, style: context.tx.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class BlockSettings extends StatelessWidget {
  const BlockSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.profile;
    final t = context.tok;
    return StepScaffold(
      title: 'Khoảng dừng trong Focus',
      sub: 'App sẽ dừng ${p.pauseSeconds} giây khi mở trong giờ Focus',
      bottom: BigButton(
        'Xem trước màn dừng',
        icon: Icons.visibility_outlined,
        outline: true,
        onPressed: () => _push(context, const PauseScreen(package: 'com.google.android.youtube')),
      ),
      children: [
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (final a in blockApps)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.blocked.contains(a.id),
                  onChanged: (v) {
                    v == true ? p.blocked.add(a.id) : p.blocked.remove(a.id);
                    app.changed();
                  },
                  secondary: CircleAvatar(
                    radius: 16,
                    backgroundColor: a.color,
                    child: Text(
                      a.name[0],
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                  title: Text(a.name, style: context.tx.titleSmall),
                ),
            ],
          ),
        ),
        _section(context, 'Thời gian dừng', [
          for (final s in [10, 20]) ChoiceChipX('$s giây', selected: p.pauseSeconds == s, onTap: () => {p.pauseSeconds = s, app.changed()}),
        ]),
        _section(context, 'Nền', [
          for (final it in shopItems.where((i) => i.scene))
            ChoiceChipX(
              app.owned.contains(it.id) ? it.name : '${it.name} (Cửa hàng)',
              selected: p.pauseScene == it.id,
              onTap: () {
                if (!app.owned.contains(it.id)) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đổi ${it.name} trong Cửa hàng Gret trước nhé.')));
                  return;
                }
                p.pauseScene = it.id;
                app.changed();
              },
            ),
        ]),
        _section(context, 'Sau ${p.pauseSeconds} giây, cho mở tối đa', [
          for (final m in [5, 10, -1])
            ChoiceChipX(m < 0 ? 'Tới hết phiên' : '$m phút', selected: p.allowMinutes == m, onTap: () => {p.allowMinutes = m, app.changed()}),
        ]),
        const SizedBox(height: 16),
        InfoLine(Icons.lock_outline, 'Ngoài giờ Focus không chặn gì. Dizzy chỉ biết tên app và thời gian dùng.', color: t.slate),
      ],
    );
  }
}
