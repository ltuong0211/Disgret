// Tài khoản: phiên đăng nhập và việc đồng bộ. Giống src/logic/account.ts của web.
// Dữ liệu trên máy luôn là gốc; mất mạng thì app vẫn chạy, có mạng lại thì gộp.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';
import '../data/store.dart';
import 'cells.dart';
import 'cloud.dart' as cloud;
import 'cloud.dart' show CloudError, Login;

typedef Session = ({String uid, String email, String refresh});

enum SyncStatus { idle, syncing, ok, offline, error }

/// Vào tài khoản mà cả hai bên đều có dữ liệu: phải hỏi người dùng. [foreign] = dữ liệu trên máy là của tài khoản khác.
typedef Ask = ({Login login, bool foreign, Cells remote});

const _gone = {'USER_NOT_FOUND', 'EMAIL_NOT_FOUND'};
const _expired = {'TOKEN_EXPIRED', 'INVALID_REFRESH_TOKEN', 'USER_DISABLED', 'INVALID_ID_TOKEN', 'UNAUTHENTICATED', 'MISSING_REFRESH_TOKEN', 'INVALID_GRANT'};

class Account extends ChangeNotifier with WidgetsBindingObserver {
  Account(this._s);
  final AppState _s;

  Session? session;
  SyncStatus status = SyncStatus.idle;
  DateTime? lastAt;

  /// Câu báo cho người dùng khi bị đăng xuất ngoài ý muốn.
  String notice = '';

  /// Gọi sau khi dữ liệu từ tài khoản đã vào máy, hoặc dữ liệu trên máy vừa bị thay: để đặt lại lời nhắc.
  VoidCallback? onReceive;

  @visibleForTesting
  String id = ''; // mã vào cửa, sống 1 giờ, chỉ giữ trong bộ nhớ
  @visibleForTesting
  DateTime idAt = DateTime(0);
  Future<void>? _running;
  bool _again = false;
  bool _closing = false; // đang xoá tài khoản: không đồng bộ chen vào
  bool _front = true; // app đang hiện
  Timer? _timer;
  File? _file;

  /// Đồng bộ khi mở app, quay lại app, sau mỗi lần sửa và mỗi 2 phút khi app đang hiện (mất mạng thì thử lại mỗi 30 giây).
  Future<void> start() async {
    _file = File('${(await getApplicationSupportDirectory()).path}/disgret.account.json');
    try {
      switch (jsonDecode(await _file!.readAsString())) {
        case {'uid': final String uid, 'email': final String email, 'refresh': final String refresh}:
          session = (uid: uid, email: email, refresh: refresh);
        case {'notice': final String text}:
          notice = text;
      }
    } catch (_) {
      // Chưa đăng nhập, hoặc file hỏng: coi như khách.
    }
    _s.afterChange = soon;
    WidgetsBinding.instance.addObserver(this);
    var beat = 0;
    Timer.periodic(const Duration(seconds: 30), (_) {
      if (_front && (++beat % 4 == 0 || status == SyncStatus.offline)) unawaited(sync());
    });
    unawaited(sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
    // Vừa rời app mà còn thứ chưa gửi thì gửi luôn.
    if (_front || (state == AppLifecycleState.paused && _s.journal.dirty)) unawaited(sync());
  }

  void _set(VoidCallback f) {
    final before = session;
    f();
    if (session != before) _saveSession();
    notifyListeners();
  }

  void _saveSession() {
    final s = session;
    try {
      _file?.writeAsStringSync(jsonEncode(s == null ? {'notice': notice} : {'uid': s.uid, 'email': s.email, 'refresh': s.refresh}), flush: true);
    } catch (_) {
      // Không ghi được: lần mở sau phải đăng nhập lại.
    }
  }

  // ---------- Vào, ra ----------

  Future<Ask?> signUp(String email, String password) async => _enter(await cloud.signUp(email.trim(), password));
  Future<Ask?> signIn(String email, String password) async => _enter(await cloud.signIn(email.trim(), password));
  Future<void> reset(String email) => cloud.sendReset(email.trim());

  /// Trả về [Ask] nếu cần người dùng chọn; chưa chọn thì chưa tính là đã đăng nhập.
  Future<Ask?> _enter(Login login) async {
    final remote = <String, Cell>{for (final p in (await cloud.pull(login.uid, login.id)).values) ...p.cells};
    final j = _s.journal;
    touch(j, _s, _s.now().millisecondsSinceEpoch);
    if (j.owner != login.uid) {
      final foreign = j.owner != null;
      if (hasData(j.cells) && (foreign || hasData(remote))) return (login: login, foreign: foreign, remote: remote);
      _adopt(remote);
    }
    await _finish(login);
    return null;
  }

  Future<void> choose(Ask ask, {required bool merge}) async {
    if (!merge) _s.forget();
    _adopt(ask.remote);
    await _finish(ask.login);
  }

  void _adopt(Cells remote) {
    adoptGuest(_s.journal, remote);
    _s.receive(_s.journal.cells);
    onReceive?.call();
  }

  Future<void> _finish(Login login) async {
    // Mỗi lần vào là một mã máy mới: hai máy chép cùng một bản sao lưu cũng không dùng chung ô ngọc trai.
    _s.journal
      ..owner = login.uid
      ..device = newId();
    if (_s.persist) await _s.flush();
    id = login.id;
    idAt = DateTime.now();
    _set(() {
      session = (uid: login.uid, email: login.email, refresh: login.refresh);
      notice = '';
      lastAt = null;
    });
    await sync();
  }

  /// [wipe] = xoá dữ liệu khỏi máy này (trên tài khoản vẫn còn).
  Future<void> signOut({required bool wipe}) async {
    _timer?.cancel();
    await _running;
    id = '';
    if (wipe) _s.forget();
    _set(() {
      session = null;
      status = SyncStatus.idle;
      lastAt = null;
      notice = '';
    });
    if (_s.persist) await _s.flush();
    if (wipe) onReceive?.call();
  }

  /// Xoá dữ liệu trên mạng rồi xoá tài khoản. Dữ liệu trên máy này vẫn còn.
  Future<void> remove(String password) async {
    _timer?.cancel();
    _closing = true;
    try {
      await _running;
      final me = await cloud.signIn(session!.email, password);
      final parts = (await cloud.pull(me.uid, me.id)).keys;
      if (parts.isNotEmpty) await cloud.erase(me.uid, me.id, parts);
      await cloud.deleteUser(me.id);
      // Máy khác có thể vừa kịp gửi lên giữa hai bước trên: quét lại cho sạch.
      try {
        final late = (await cloud.pull(me.uid, me.id)).keys;
        if (late.isNotEmpty) await cloud.erase(me.uid, me.id, late);
      } catch (_) {}
      _leave('');
    } finally {
      _closing = false;
    }
  }

  /// Tài khoản không còn: dữ liệu trên máy trở lại thành của khách.
  void _leave(String text) {
    _s.journal
      ..owner = null
      ..synced = false
      ..dirty = true;
    if (_s.persist) unawaited(_s.flush());
    id = '';
    _set(() {
      session = null;
      status = SyncStatus.idle;
      lastAt = null;
      notice = text;
    });
  }

  // ---------- Đồng bộ ----------

  /// Gọi sau mỗi lần sửa: gom vài giây rồi gửi một lần.
  void soon() {
    if (session == null) return;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), sync);
  }

  Future<void> sync() {
    if (session == null || _closing) return Future.value();
    if (_running case final r?) {
      _again = true; // có thay đổi trong lúc đang gửi: chạy thêm một lượt
      return r;
    }
    return _running = _loop().whenComplete(() {
      _running = null;
    });
  }

  Future<void> _loop() async {
    do {
      _again = false;
      await _once();
    } while (_again && session != null);
  }

  Future<void> _once() async {
    _set(() => status = SyncStatus.syncing);
    var renewed = false;
    try {
      for (var i = 0; ; i++) {
        try {
          await _exchange();
          break;
        } on CloudError catch (e) {
          if (const {'UNAUTHENTICATED', 'PERMISSION_DENIED'}.contains(e.code) && !renewed) {
            renewed = true; // mã vào cửa không còn dùng được: xin mã mới
            id = '';
          } else if (!cloud.isConflict(e) || i >= 5) {
            rethrow; // còn lại là máy khác vừa ghi chen vào: kéo lại, gộp lại
          }
        }
      }
      _set(() {
        status = session == null ? SyncStatus.idle : SyncStatus.ok;
        if (session != null) lastAt = _s.now();
      });
    } catch (e) {
      final code = e is CloudError ? e.code : '';
      if (_gone.contains(code)) {
        _leave('Tài khoản này không còn nữa. Dữ liệu vẫn còn trên máy này.');
      } else if (_expired.contains(code)) {
        id = '';
        _set(() {
          session = null;
          status = SyncStatus.idle;
          notice = 'Phiên đăng nhập đã hết hạn. Đăng nhập lại để đồng bộ tiếp.';
        });
      } else {
        _s.journal.dirty = true;
        if (code != 'OFFLINE') debugPrint('Đồng bộ lỗi: $e');
        _set(() => status = code == 'OFFLINE' ? SyncStatus.offline : SyncStatus.error);
      }
    }
  }

  Future<void> _exchange() async {
    final ss = session!;
    if (id.isEmpty || DateTime.now().difference(idAt) > const Duration(minutes: 50)) {
      final r = await cloud.refreshId(ss.refresh);
      id = r.id;
      idAt = DateTime.now();
      if (r.refresh != ss.refresh) _set(() => session = (uid: ss.uid, email: ss.email, refresh: r.refresh));
    }
    final remote = await cloud.pull(ss.uid, id);
    final j = _s.journal;
    if (j.owner != ss.uid) {
      // Sổ trên máy bị mất.
      return _set(() {
        session = null;
        notice = 'Đăng nhập lại để đồng bộ tiếp.';
      });
    }
    // Kho trống dù từng đồng bộ: có thể tài khoản đã bị xoá ở máy khác. Hỏi lại trước khi đẩy dữ liệu lên.
    if (remote.isEmpty && j.synced) await cloud.checkUser(id);
    final merged = {...j.cells};
    var won = false;
    for (final p in remote.values) {
      won = merge(merged, p.cells) || won;
    }
    if (won) {
      _s.receive(merged);
      onReceive?.call();
    }

    final parts = <String, Cells>{}, stale = <String>{};
    for (final e in j.cells.entries) {
      final part = partOf(e.key);
      (parts[part] ??= {})[e.key] = e.value;
      if (remote[part]?.cells[e.key]?.$1 != e.value.$1) stale.add(part);
    }
    j.dirty = false;
    if (stale.isNotEmpty) await cloud.push(ss.uid, id, [for (final p in stale) (part: p, cells: parts[p]!, updateTime: remote[p]?.updateTime)]);
    j.synced = true;
    if (_s.persist) await _s.flush();
  }
}

String errorText(Object e) => switch (e is CloudError ? e.code : '') {
  'EMAIL_EXISTS' => 'Email này đã có tài khoản. Bạn đăng nhập nhé.',
  'INVALID_LOGIN_CREDENTIALS' || 'INVALID_PASSWORD' || 'EMAIL_NOT_FOUND' => 'Email hoặc mật khẩu không đúng.',
  'INVALID_EMAIL' => 'Email này chưa đúng.',
  'WEAK_PASSWORD' => 'Mật khẩu cần ít nhất 8 ký tự.',
  'TOO_MANY_ATTEMPTS_TRY_LATER' => 'Thử sai nhiều lần quá. Đợi vài phút rồi thử lại nhé.',
  'USER_DISABLED' => 'Tài khoản này đang bị khoá.',
  'OFFLINE' => 'Không có mạng. Thử lại sau nhé.',
  _ => 'Có lỗi, thử lại sau nhé.',
};
