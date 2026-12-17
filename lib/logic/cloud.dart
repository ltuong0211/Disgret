// Gọi Firebase (project disgret) qua REST: đăng nhập bằng email và kho dữ liệu của từng tài khoản. Giống src/logic/cloud.ts của web.
// Khoá dưới đây là khoá công khai của app, không phải mật khẩu; quyền đọc ghi do firestore.rules (bên repo web) quyết định.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'cells.dart';

/// flutter run --dart-define=DISGRET_EMULATOR=true: dùng Firebase giả lập trên máy (nhớ adb reverse cổng 9099 và 8085).
const emulator = bool.fromEnvironment('DISGRET_EMULATOR');
const _key = emulator ? 'gia-lap' : 'AIzaSyAQ0UU22mDcp3xOWnMYhpTGw1bycOQpLow';
const _auth = emulator ? 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1' : 'https://identitytoolkit.googleapis.com/v1';
const _token = emulator ? 'http://127.0.0.1:9099/securetoken.googleapis.com/v1' : 'https://securetoken.googleapis.com/v1';
const _store = emulator ? 'http://127.0.0.1:8085/v1' : 'https://firestore.googleapis.com/v1';
const _root = 'projects/${emulator ? 'demo-disgret' : 'disgret'}/databases/(default)/documents';

/// [code] là 'OFFLINE' khi không tới được máy chủ, còn lại là mã của Firebase.
class CloudError implements Exception {
  CloudError(this.code);
  final String code;
  @override
  String toString() => 'CloudError: $code';
}

typedef Login = ({String uid, String email, String refresh, String id});
typedef Part = ({Cells cells, String updateTime});
typedef Write = ({String part, Cells cells, String? updateTime});

Future<Map<String, Object?>> _call(String url, {Object? json, String? form, String? bearer, Map<String, String> headers = const {}}) async {
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  final int status;
  final Object? body;
  try {
    final req = await (json == null && form == null ? http.getUrl(Uri.parse(url)) : http.postUrl(Uri.parse(url)));
    headers.forEach(req.headers.set);
    if (bearer != null) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
    if (form != null) {
      req.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
      req.write(form);
    } else if (json != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(json));
    }
    final res = await req.close().timeout(const Duration(seconds: 15));
    status = res.statusCode;
    final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
    body = jsonDecode(text.isEmpty ? '{}' : text);
  } catch (_) {
    throw CloudError('OFFLINE'); // mất mạng, hoặc wifi công cộng trả về trang đăng nhập
  } finally {
    http.close(force: true);
  }
  if (status == 200) return (body! as Map).cast();
  final e = switch (body) {
    [{'error': final Map<String, Object?> e}, ...] || {'error': final Map<String, Object?> e} => e,
    _ => const <String, Object?>{},
  };
  // Phần đăng nhập để mã trong message ("WEAK_PASSWORD : ..."), kho dữ liệu để mã trong status.
  final word = '${e['message'] ?? ''}'.split(' ').first;
  throw CloudError(RegExp(r'^[A-Z_]{6,}$').hasMatch(word) ? word : '${e['status'] ?? 'HTTP_$status'}');
}

Future<Login> _enter(String how, String email, String password) async {
  final r = await _call('$_auth/accounts:$how?key=$_key', json: {'email': email, 'password': password, 'returnSecureToken': true});
  return (uid: r['localId']! as String, email: r['email']! as String, refresh: r['refreshToken']! as String, id: r['idToken']! as String);
}

Future<Login> signUp(String email, String password) => _enter('signUp', email, password);
Future<Login> signIn(String email, String password) => _enter('signInWithPassword', email, password);
Future<void> sendReset(String email) =>
    _call('$_auth/accounts:sendOobCode?key=$_key', json: {'requestType': 'PASSWORD_RESET', 'email': email}, headers: {'X-Firebase-Locale': 'vi'});
Future<void> checkUser(String id) => _call('$_auth/accounts:lookup?key=$_key', json: {'idToken': id});
Future<void> deleteUser(String id) => _call('$_auth/accounts:delete?key=$_key', json: {'idToken': id});
Future<({String id, String refresh})> refreshId(String refresh) async {
  final r = await _call('$_token/token?key=$_key', form: 'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(refresh)}');
  return (id: r['id_token']! as String, refresh: r['refresh_token']! as String);
}

Future<Map<String, Part>> pull(String uid, String id) async {
  final out = <String, Part>{};
  var page = '';
  do {
    final r = await _call('$_store/$_root/users/$uid/parts?pageSize=100${page.isEmpty ? '' : '&pageToken=${Uri.encodeQueryComponent(page)}'}', bearer: id);
    for (final d in (r['documents'] as List? ?? const [])) {
      if (d case {'name': final String name, 'updateTime': final String at, 'fields': {'cells': {'stringValue': final String cells}}}) {
        out[name.split('/').last] = (cells: cellsFrom(jsonDecode(cells)), updateTime: at);
      }
    }
    page = (r['nextPageToken'] ?? '') as String;
  } while (page.isNotEmpty);
  return out;
}

/// Ghi nhiều phần một lượt, chỉ khi chưa ai ghi chen vào. Bị chen thì lỗi và không phần nào được ghi.
Future<void> push(String uid, String id, List<Write> parts) => _call(
  '$_store/$_root:commit',
  bearer: id,
  json: {
    'writes': [
      for (final p in parts)
        {
          'update': {
            'name': '$_root/users/$uid/parts/${p.part}',
            'fields': {
              'cells': {'stringValue': jsonEncode(cellsJson(p.cells))},
            },
          },
          'currentDocument': p.updateTime == null ? {'exists': false} : {'updateTime': p.updateTime},
        },
    ],
  },
);
Future<void> erase(String uid, String id, Iterable<String> parts) => _call(
  '$_store/$_root:commit',
  bearer: id,
  json: {
    'writes': [
      for (final p in parts) {'delete': '$_root/users/$uid/parts/$p'},
    ],
  },
);
bool isConflict(Object e) => e is CloudError && const {'FAILED_PRECONDITION', 'ABORTED', 'ALREADY_EXISTS', 'NOT_FOUND'}.contains(e.code);
