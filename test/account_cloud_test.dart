// Thử tài khoản và đồng bộ với Firebase giả lập (chạy "npm run emulators" bên repo web trước):
// flutter test --dart-define=DISGRET_EMULATOR=true test/account_cloud_test.dart
import 'package:disgret/data/models.dart';
import 'package:disgret/data/store.dart';
import 'package:disgret/logic/account.dart';
import 'package:disgret/logic/cells.dart';
import 'package:disgret/logic/cloud.dart' as cloud;
import 'package:flutter_test/flutter_test.dart';

var _n = 0;
String mail() => 'thu-app-${DateTime.now().millisecondsSinceEpoch}-${++_n}@example.com';
const pw = 'mat-khau-thu';

class Device {
  final s = AppState(persist: false);
  Account get a => s.account;
  void add(String id) => s.addHabit(Habit(id: id, name: id, startKey: '2026-01-01'));
  List<String> get ids => [for (final h in s.habits) h.id]..sort();
}

Future<String> code(Future<Object?> f) => f.then((_) => 'OK', onError: (Object e) => (e as cloud.CloudError).code);

void main() => group('tài khoản với Firebase giả lập', skip: !cloud.emulator, () {
  test('tạo tài khoản trên máy có dữ liệu, đăng nhập ở máy mới thì thấy đủ', () async {
    final email = mail(), one = Device(), two = Device();
    one.s.profile
      ..name = 'An'
      ..onboarded = true;
    one.add('h1');
    one.s.toggleHabit(one.s.habits.single);
    one.s.moods['2026-12-15'] = Mood(score: 1, text: 'chuyện riêng');
    one.s.changed();
    expect(await one.a.signUp(email, pw), isNull);
    expect(one.a.status, SyncStatus.ok);
    expect(await two.a.signIn(email, pw), isNull);
    expect(
      [two.s.profile.name, two.s.profile.onboarded, two.ids, two.s.pearls],
      [
        'An',
        true,
        ['h1'],
        0.4,
      ],
    );
    expect(two.s.moods, isEmpty);
  });

  test('hai máy gửi lên cùng một lúc, sửa ngay lúc đang gửi: không mất bên nào', () async {
    final email = mail(), one = Device(), two = Device();
    await one.a.signUp(email, pw);
    await two.a.signIn(email, pw);
    one.add('h1');
    two.add('h2');
    final sending = [one.a.sync(), two.a.sync()];
    one.add('h3');
    await Future.wait([...sending, one.a.sync()]);
    await Future.wait([one.a.sync(), two.a.sync()]);
    await one.a.sync();
    expect(one.ids, ['h1', 'h2', 'h3']);
    expect(two.ids, ['h1', 'h2', 'h3']);
  });

  test('cả hai bên đều có dữ liệu: hỏi; chưa chọn thì chưa đổi gì', () async {
    final email = mail(), one = Device(), two = Device(), three = Device();
    one.add('h1');
    await one.a.signUp(email, pw);
    two.add('khach');
    final ask = await two.a.signIn(email, pw);
    expect(
      [ask?.foreign, two.a.session, two.ids],
      [
        false,
        null,
        ['khach'],
      ],
    );
    await two.a.choose(ask!, merge: true);
    expect(two.ids, ['h1', 'khach']);
    three.add('bo');
    await three.a.choose((await three.a.signIn(email, pw))!, merge: false);
    expect(three.ids, ['h1', 'khach']);
  });

  test('máy dùng chung: đăng xuất rồi người khác vào thì không lẫn dữ liệu', () async {
    final m = Device(), an = mail(), binh = mail();
    m.add('cua-an');
    await m.a.signUp(an, pw);
    await m.a.signOut(wipe: true);
    expect([m.ids, m.a.session], [<String>[], null]);
    expect(await m.a.signUp(binh, pw), isNull);
    m.add('cua-binh');
    await m.a.sync();
    await m.a.signOut(wipe: false);
    final ask = await m.a.signIn(an, pw);
    expect(ask?.foreign, isTrue);
    await m.a.choose(ask!, merge: false);
    expect(m.ids, ['cua-an']);
  });

  test('xoá tài khoản: máy khác không đẩy dữ liệu trở lại, dữ liệu trên máy vẫn còn', () async {
    final email = mail(), one = Device(), two = Device();
    one.add('h1');
    await one.a.signUp(email, pw);
    await two.a.signIn(email, pw);
    expect(await code(one.a.remove('sai-mat-khau')), contains('INVALID'));
    expect(one.a.session, isNotNull);
    await one.a.remove(pw);
    expect(
      [one.a.session, one.ids],
      [
        null,
        ['h1'],
      ],
    );
    two.add('h2');
    await two.a.sync();
    expect(
      [two.a.session, two.ids],
      [
        null,
        ['h1', 'h2'],
      ],
    );
    expect(two.a.notice, contains('không còn'));
  });

  test('mã vào cửa không còn dùng được thì tự xin mã mới; sổ bị mất thì mời đăng nhập lại', () async {
    final one = Device();
    one.s.pearls = 7;
    await one.a.signUp(mail(), pw);
    one.a.id = (await cloud.signUp(mail(), pw)).id;
    one.add('h1');
    await one.a.sync();
    expect([one.a.status, one.s.journal.dirty], [SyncStatus.ok, false]);
    one.a
      ..id = 'hong.hong.hong'
      ..idAt = DateTime.now().subtract(const Duration(minutes: 51));
    one.add('h2');
    await one.a.sync();
    expect([one.a.status, one.s.journal.dirty], [SyncStatus.ok, false]);
    one.s.journal = Journal();
    await one.a.sync();
    expect(
      [one.a.session, one.ids, one.s.pearls],
      [
        null,
        ['h1', 'h2'],
        7.0,
      ],
    );
  });

  test('lỗi đăng nhập có câu tiếng Việt', () async {
    final email = mail();
    await cloud.signUp(email, pw);
    Future<String> say(Future<Object?> f) => f.then((_) => '', onError: (Object e) => errorText(e));
    expect(await say(cloud.signUp(email, pw)), contains('đã có tài khoản'));
    expect(await say(cloud.signIn(email, 'sai-roi-nhe')), contains('không đúng'));
    expect(await say(cloud.signUp('khong-phai-email', pw)), contains('Email'));
  });
});
