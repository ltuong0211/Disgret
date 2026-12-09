// Mở đầu 4: chat với Dizzy theo kịch bản của nhóm. Dizzy gõ từng dòng, người dùng chạm câu trả lời.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme.dart';
import '../widgets/common.dart';

class _Part {
  const _Part(this.lines, this.replies, {this.apps = false, this.research = false});
  final List<String> lines;
  final List<String> replies;
  final bool apps;
  final bool research;
}

List<_Part> _script(String name) => [
  _Part(
    ['hey $name', 'nghe có quen không nè?', 'bạn lướt', 'thấy áy náy', 'tự nhủ “thôi, dừng thôi”', 'rồi lướt tiếp', 'rồi còn áy náy hơn', 'lặp lại.'],
    ['mình toang rồi hả? 💀', 'vậy là tệ lắm hả?'],
  ),
  const _Part(
    ['bình tĩnh…', 'bạn không đặc biệt đâu 😌', 'có rất nhiều người đang y chang bạn', 'ai cũng bắt đầu từ đúng chỗ bạn đang đứng'],
    ['ờ ok', 'vậy là mình không cô đơn'],
  ),
  const _Part(
    [
      'cái này gọi là brainrot',
      'chắc bạn biết rồi',
      'cái bạn chưa biết là…',
      'mỗi lần bạn nói “thêm 5 phút nữa thôi”',
      'rồi lướt tiếp',
      'não bạn học được một điều…',
      'là bạn không tin nổi chính mình',
      'nên lướt xong mới thấy tệ vậy đó',
    ],
    ['ok câu đó thấm', 'á đau'],
  ),
  const _Part(
    [
      'chắc bạn cũng từng thử cai rồi',
      'nhưng',
      'giới hạn thời gian → bạn bấm “bỏ qua”',
      'app chặn → bạn gỡ luôn app chặn',
      'xoá app → 2 hôm sau tải lại',
      'đổi qua điện thoại cục gạch → trụ được 2 ngày',
      'ý chí → 😂',
      'nhưng nói thật nè',
      'không phải lỗi của bạn',
    ],
    ['hả?', 'nói tiếp đi'],
  ),
  const _Part(
    [
      'mấy app nổi tiếng có hàng nghìn kỹ sư',
      'chuyên gia tâm lý',
      'hàng tỉ đô tiền đầu tư',
      'cùng làm một việc: giữ bạn ở lại lâu nhất có thể',
      'bạn. không. dừng. nổi.',
      'trận này đâu có cân sức',
    ],
    ['thì ra là vậy', 'nghe nhẹ lòng hơn chút'],
    apps: true,
  ),
  const _Part(['nhưng có cách lấy lại thế trận!', 'muốn xem làm sao không?'], ['chỉ mình đi!'], research: true),
  const _Part(['được luôn', 'DisGret làm 3 việc cho bạn', 'xem nhanh nha, rồi mình hỏi bạn vài câu để làm riêng cho bạn'], ['xem nào']),
];

enum _Kind { dizzy, me, apps, research }

class _Msg {
  _Msg(this.kind, [this.text = '']);
  final _Kind kind;
  final String text;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.name, required this.onDone, required this.onBack});
  final String name;
  final VoidCallback onDone;
  final VoidCallback onBack;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final parts = _script(widget.name);
  final msgs = <_Msg>[];
  final scroll = ScrollController();
  int part = 0;
  bool typing = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final p = parts[part];
    final reduce = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    final queue = [if (p.apps) _Msg(_Kind.apps), for (final l in p.lines) _Msg(_Kind.dizzy, l)];
    if (p.research) queue.insert(1, _Msg(_Kind.research));
    for (final m in queue) {
      if (!mounted) return;
      setState(() => typing = true);
      _toEnd();
      await Future<void>.delayed(Duration(milliseconds: reduce ? 60 : 380 + m.text.length * 12));
      if (!mounted) return;
      setState(() {
        typing = false;
        msgs.add(m);
      });
      _toEnd();
    }
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  void _reply(String r) {
    setState(() => msgs.add(_Msg(_Kind.me, r)));
    if (part == parts.length - 1) {
      Future<void>.delayed(const Duration(milliseconds: 300), widget.onDone);
      return;
    }
    part++;
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final waiting = !typing && msgs.isNotEmpty && msgs.last.kind != _Kind.me && part < parts.length;
    final done = msgs.where((m) => m.kind == _Kind.me).length > part;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
              child: Row(
                children: [
                  RoundIcon(Icons.arrow_back_ios_new, filled: false, tooltip: 'Quay lại', onTap: widget.onBack),
                  const Dizzy(face: DizzyFace.notice, size: 40, bob: false),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Dizzy', style: context.tx.titleSmall),
                      Text(typing ? 'đang gõ…' : 'đang trò chuyện', style: context.tx.bodySmall?.copyWith(color: t.green)),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: t.line),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [for (final m in msgs) _bubble(context, m), if (typing) _typing(context)],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: waiting && !done
                  ? Padding(
                      key: ValueKey(part),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        children: [
                          Text('Chạm để chọn câu trả lời', style: context.tx.bodySmall),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [for (final r in parts[part].replies) SmallButton(r, filled: r == parts[part].replies.first, onPressed: () => _reply(r))],
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(height: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typing(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.tok.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.tok.line),
      ),
      child: Text('• • •', style: context.tx.titleSmall?.copyWith(color: context.tok.ink2)),
    ),
  );

  Widget _bubble(BuildContext context, _Msg m) {
    final t = context.tok;
    switch (m.kind) {
      case _Kind.me:
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6, top: 4, left: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: t.pri, borderRadius: BorderRadius.circular(18)),
            child: Text(
              m.text,
              style: TextStyle(color: t.onPri, fontWeight: FontWeight.w600),
            ),
          ),
        );
      case _Kind.apps:
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ic in [
                Icons.smart_display,
                Icons.music_note,
                Icons.facebook,
                Icons.photo_camera,
                Icons.alternate_email,
                Icons.movie,
                Icons.sports_esports,
                Icons.menu_book,
              ])
                IconBox(ic, size: 40),
            ],
          ),
        );
      case _Kind.research:
        return Column(
          children: [
            for (final (a, b) in const [
              ('Lên kế hoạch kiểu “nếu… thì…” giúp làm điều mình định làm nhiều hơn rõ rệt', 'Gollwitzer và Sheeran, 2006, tổng hợp 94 nghiên cứu'),
              ('Thói quen mới cần lặp lại khoảng 66 ngày để thành tự động, mỗi người nhanh chậm khác nhau', 'Lally và cộng sự, 2010'),
              ('Tạm dừng vài giây trước khi mở app giúp bớt mở app theo phản xạ', 'nguyên lý của khoảng dừng 10 giây'),
            ])
              Container(
                margin: const EdgeInsets.only(bottom: 8, right: 30),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: t.greenT, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.science_outlined, size: 18, color: t.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('CÓ NGHIÊN CỨU', style: context.tx.labelSmall?.copyWith(color: t.green)),
                          Text(a, style: context.tx.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                          Text(b, style: context.tx.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case _Kind.dizzy:
        final strong = m.text.contains('không phải lỗi') || m.text.startsWith('bạn. không');
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6, right: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: t.line),
            ),
            child: Text(
              m.text,
              style: TextStyle(fontWeight: strong ? FontWeight.w800 : FontWeight.w500, color: strong ? t.red : t.ink),
            ),
          ),
        );
    }
  }
}
