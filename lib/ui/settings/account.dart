// Tài khoản: đăng nhập, tạo tài khoản, trạng thái đồng bộ, đăng xuất, xoá tài khoản.
import 'package:flutter/material.dart';

import '../../data/day.dart';
import '../../data/store.dart';
import '../../logic/account.dart';
import '../../logic/cells.dart';
import '../../logic/focus.dart';
import '../../logic/reminders.dart';
import '../../theme.dart';
import '../widgets/common.dart';

/// Dòng trạng thái ngắn, dùng ở Cài đặt và Tài khoản.
String syncText(Account a) => switch (a.status) {
  SyncStatus.syncing => 'Đang đồng bộ…',
  SyncStatus.offline => 'Chưa có mạng. Có mạng lại sẽ tự gửi.',
  SyncStatus.error => 'Chưa đồng bộ được, sẽ tự thử lại.',
  _ => a.lastAt == null ? 'Chưa đồng bộ' : 'Đã đồng bộ lúc ${clock(a.lastAt!)}',
};

void _say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, this.welcome = false});

  /// Mở từ màn chào: vào xong thì quay về, khỏi làm bộ câu hỏi.
  final bool welcome;

  @override
  Widget build(BuildContext context) {
    final a = context.app.account;
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) => a.session == null
          ? StepScaffold(
              title: 'Tài khoản',
              sub: 'Đăng nhập cùng một tài khoản trên điện thoại và máy tính để dùng chung dữ liệu. Không đăng nhập thì DisGret vẫn dùng được như thường.',
              children: [
                if (a.notice.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: InfoLine(Icons.cloud_off_outlined, a.notice)),
                AccountForm(welcome: welcome),
              ],
            )
          : _SignedIn(a),
    );
  }
}

enum _Mode { signIn, signUp, forgot }

class AccountForm extends StatefulWidget {
  const AccountForm({super.key, this.welcome = false});
  final bool welcome;
  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final email = TextEditingController();
  final pw = TextEditingController();
  _Mode mode = _Mode.signIn;
  bool busy = false;
  String error = '', sent = '';

  @override
  void dispose() {
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  void _turn(_Mode m) => setState(() {
    mode = m;
    error = sent = '';
  });

  Future<void> _submit() async {
    if (busy) return;
    final a = context.appRead.account;
    if (email.text.trim().isEmpty) return setState(() => error = 'Nhập email trước nhé.');
    if (mode != _Mode.forgot && pw.text.isEmpty) return setState(() => error = 'Nhập mật khẩu trước nhé.');
    if (mode == _Mode.signUp && pw.text.length < 8) return setState(() => error = 'Mật khẩu cần ít nhất 8 ký tự.');
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = sent = '';
    });
    try {
      if (mode == _Mode.forgot) {
        await a.reset(email.text);
        sent = 'Nếu ${email.text.trim()} có tài khoản, thư đặt lại mật khẩu sẽ tới trong vài phút. Nhớ xem cả mục thư rác.';
      } else {
        final ask = await (mode == _Mode.signUp ? a.signUp : a.signIn)(email.text, pw.text);
        if (!mounted) return;
        if (ask == null) return await _done();
        final how = await _askMerge(context, ask);
        if (!mounted) return;
        if (how == null) {
          _say(context, 'Chưa đăng nhập. Dữ liệu trên máy vẫn nguyên.');
        } else {
          await a.choose(ask, merge: how);
          if (mounted) return await _done();
        }
      }
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() => busy = false);
  }

  /// Vào xong: màn này tự chuyển sang trạng thái đã đăng nhập; mở từ màn chào thì quay về đầu.
  Future<void> _done() async {
    final app = context.appRead;
    _say(context, app.profile.onboarded ? 'Đã đăng nhập ${app.account.session?.email}.' : 'Đã đăng nhập. Tài khoản này chưa có dữ liệu, mình bắt đầu nhé.');
    if (!widget.welcome) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    // Không đi qua bộ câu hỏi nên xin quyền nhắc ở đây, nếu không điện thoại này sẽ im lặng.
    if (app.profile.onboarded && !app.profile.notifAllowed) {
      final ok = await Reminders.requestPermission();
      app.profile.notifAllowed = ok;
      app.changed();
      await Reminders.reschedule(app);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final small = context.tx.bodySmall;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            textInputAction: mode == _Mode.forgot ? TextInputAction.done : TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Email'),
            onSubmitted: (_) => mode == _Mode.forgot ? _submit() : null,
          ),
          if (mode != _Mode.forgot) ...[
            const SizedBox(height: 12),
            PasswordField(
              controller: pw,
              label: mode == _Mode.signUp ? 'Mật khẩu, ít nhất 8 ký tự' : 'Mật khẩu',
              fresh: mode == _Mode.signUp,
              onSubmitted: _submit,
            ),
          ],
          if (mode == _Mode.signUp) ...[
            const SizedBox(height: 12),
            CardBox(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Lưu lên tài khoản', style: context.tx.titleSmall),
                  Text(
                    'Tên, hồ sơ động lực, thói quen, việc, lịch, lịch sử Focus, ngọc trai và đồ đã đổi. Dữ liệu nằm trên máy chủ Firebase của Google ở Singapore do nhóm DisGret quản lý, người dùng khác không đọc được.',
                    style: small,
                  ),
                  const SizedBox(height: 10),
                  Text('Ở lại trên máy', style: context.tx.titleSmall),
                  Text('Tâm trạng và những gì bạn viết về nó, danh sách app dừng trong giờ Focus.', style: small),
                  const SizedBox(height: 10),
                  Text(
                    'Bạn xoá tài khoản lúc nào cũng được, ngay tại mục này. Nếu bạn dưới 16 tuổi, hãy hỏi ý kiến bố mẹ trước khi tạo tài khoản.',
                    style: small,
                  ),
                ],
              ),
            ),
          ],
          if (error.isNotEmpty) _Wrong(error),
          if (sent.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(liveRegion: true, child: Text(sent, style: context.tx.bodyMedium)),
            ),
          const SizedBox(height: 16),
          BigButton(
            busy
                ? 'Đợi chút…'
                : switch (mode) {
                    _Mode.signUp => 'Đồng ý và tạo tài khoản',
                    _Mode.forgot => 'Gửi thư đặt lại',
                    _Mode.signIn => 'Đăng nhập',
                  },
            onPressed: busy ? null : _submit,
          ),
          const SizedBox(height: 4),
          Wrap(
            children: [
              TextButton(
                onPressed: busy ? null : () => _turn(mode == _Mode.signIn ? _Mode.signUp : _Mode.signIn),
                child: Text(
                  mode == _Mode.signIn ? 'Tạo tài khoản' : 'Đã có tài khoản? Đăng nhập',
                  style: TextStyle(color: t.ink, fontWeight: FontWeight.w700),
                ),
              ),
              if (mode == _Mode.signIn)
                TextButton(
                  onPressed: busy ? null : () => _turn(_Mode.forgot),
                  child: Text(
                    'Quên mật khẩu?',
                    style: TextStyle(color: t.ink, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Wrong extends StatelessWidget {
  const _Wrong(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: TextStyle(color: context.tok.red, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, required this.label, this.fresh = false, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final bool fresh;
  final VoidCallback? onSubmitted;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool show = false;
  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    obscureText: !show,
    enableSuggestions: false,
    autocorrect: false,
    autofillHints: [widget.fresh ? AutofillHints.newPassword : AutofillHints.password],
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        tooltip: show ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
        icon: Icon(show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
        onPressed: () => setState(() => show = !show),
      ),
    ),
    onSubmitted: (_) => widget.onSubmitted?.call(),
  );
}

/// Hai bên đều có dữ liệu. true = gộp, false = chỉ dùng của tài khoản, null = thôi, chưa đăng nhập.
Future<bool?> _askMerge(BuildContext context, Ask ask) {
  final app = context.appRead;
  final habits = app.habits.where((h) => !h.archived).length;
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) {
      final merge = BigButton('Gộp cả hai', outline: ask.foreign, onPressed: () => Navigator.pop(c, true));
      final replace = BigButton('Chỉ dùng của tài khoản', outline: !ask.foreign, onPressed: () => Navigator.pop(c, false));
      return AlertDialog(
        title: Text(ask.foreign ? 'Dữ liệu trên máy là của tài khoản khác' : 'Cả hai nơi đều có dữ liệu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Máy này đang có $habits thói quen, ${app.tasks.length} việc và ${app.events.length} mục lịch.'
                '${ask.foreign ? ' Chúng thuộc về tài khoản đăng nhập lần trước.' : ' Tài khoản của bạn cũng đã có dữ liệu.'}\n\n'
                'Gộp thì giữ hết, ${isCopy(app.journal.cells, ask.remote) ? 'mục trùng chỉ giữ một bản, ngọc trai không tính hai lần' : 'ngọc trai cộng lại'}, tên và cài đặt lấy theo tài khoản. Chỉ dùng của tài khoản thì mọi thứ đang có trên máy này bị xoá, kể cả tâm trạng.',
              ),
              const SizedBox(height: 16),
              ...ask.foreign ? [replace, const SizedBox(height: 8), merge] : [merge, const SizedBox(height: 8), replace],
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Thôi, chưa đăng nhập')),
            ],
          ),
        ),
      );
    },
  );
}

class _SignedIn extends StatelessWidget {
  const _SignedIn(this.a);
  final Account a;

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final busy = a.status == SyncStatus.syncing;
    return StepScaffold(
      title: 'Tài khoản',
      children: [
        CardBox(
          child: Row(
            children: [
              IconBox(Icons.person_outline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.session!.email, style: context.tx.titleSmall),
                    Semantics(liveRegion: true, child: Text(syncText(a), style: context.tx.bodySmall)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BigButton('Đồng bộ ngay', icon: Icons.sync, onPressed: busy ? null : a.sync),
        const SizedBox(height: 8),
        BigButton(
          'Đăng xuất',
          icon: Icons.logout,
          outline: true,
          onPressed: () => FocusSession.instance.active ? _say(context, 'Kết thúc phiên Focus rồi hãy đăng xuất nhé.') : _signOut(context),
        ),
        const SizedBox(height: 16),
        InfoLine(
          Icons.cloud_outlined,
          'Sửa ở máy này thì vài giây sau có trên tài khoản, máy kia nhận khi bạn mở lên. Mất mạng vẫn dùng bình thường. Tâm trạng và danh sách app dừng trong giờ Focus chỉ ở trên từng máy.',
          color: t.slate,
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () => showDialog<void>(context: context, builder: (_) => _RemoveDialog(a)),
          icon: Icon(Icons.delete_forever_outlined, color: t.red),
          label: Text(
            'Xoá tài khoản',
            style: TextStyle(color: t.red, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final wipe = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Máy riêng của bạn thì cứ giữ dữ liệu lại. Máy dùng chung thì nên xoá để người sau không xem được.'),
            const SizedBox(height: 16),
            BigButton('Giữ trên máy này', onPressed: () => Navigator.pop(c, false)),
            const SizedBox(height: 8),
            BigButton('Xoá khỏi máy này', outline: true, onPressed: () => Navigator.pop(c, true)),
          ],
        ),
      ),
    );
    if (wipe == null || !context.mounted) return;
    if (wipe) {
      final dirty = context.appRead.journal.dirty;
      final sure = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Xoá dữ liệu khỏi máy này?'),
          content: Text(
            'Tâm trạng chỉ có trên máy này nên sẽ mất hẳn.${dirty ? ' Một số thay đổi gần đây chưa kịp gửi lên tài khoản cũng sẽ mất.' : ''} Những thứ khác vẫn còn trên tài khoản.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Thôi')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.tok.red),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Đăng xuất và xoá'),
            ),
          ],
        ),
      );
      if (sure != true || !context.mounted) return;
    }
    final nav = Navigator.of(context);
    _say(context, wipe ? 'Đã đăng xuất và xoá dữ liệu khỏi máy này.' : 'Đã đăng xuất. Dữ liệu vẫn ở trên máy này.');
    await a.signOut(wipe: wipe);
    if (wipe) nav.popUntil((r) => r.isFirst);
  }
}

class _RemoveDialog extends StatefulWidget {
  const _RemoveDialog(this.a);
  final Account a;
  @override
  State<_RemoveDialog> createState() => _RemoveDialogState();
}

class _RemoveDialogState extends State<_RemoveDialog> {
  final pw = TextEditingController();
  late final email = widget.a.session!.email;
  bool busy = false;
  String error = '';

  @override
  void dispose() {
    pw.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (busy) return;
    final nav = Navigator.of(context);
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.a.remove(pw.text);
      if (!mounted) return;
      _say(context, 'Đã xoá tài khoản. Dữ liệu trên máy này vẫn còn.');
      nav.pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: const Text('Xoá tài khoản?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tài khoản $email và mọi dữ liệu đã lưu trên mạng sẽ bị xoá, không khôi phục được. Dữ liệu đang có trên máy này vẫn giữ nguyên.'),
            const SizedBox(height: 12),
            PasswordField(controller: pw, label: 'Nhập mật khẩu để xác nhận', onSubmitted: _go),
            if (error.isNotEmpty) _Wrong(error),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('Thôi')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.tok.red),
          onPressed: busy ? null : _go,
          child: Text(busy ? 'Đang xoá…' : 'Xoá tài khoản'),
        ),
      ],
    ),
  );
}
