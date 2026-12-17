import 'dart:convert';
import 'dart:io';

import 'package:disgret/data/models.dart';
import 'package:disgret/data/store.dart';
import 'package:disgret/logic/cells.dart';
import 'package:flutter_test/flutter_test.dart';

final cases = jsonDecode(File('test/sync-cases.json').readAsStringSync()) as Map<String, Object?>;
final t0 = DateTime(2026, 12, 16, 10).millisecondsSinceEpoch;
Object? copy(Object? x) => jsonDecode(jsonEncode(x));

class Device {
  Device(String id) : j = Journal(device: id);
  int t = t0;
  late final s = AppState(clock: () => DateTime.fromMillisecondsSinceEpoch(t), persist: false);
  final Journal j;
  Device act(void Function(AppState) f, [int after = 1000]) {
    t += after;
    f(s);
    touch(j, s, t);
    return this;
  }
}

/// Qua JSON như thật để bắt lỗi kiểu dữ liệu.
void sync(Device d, Cells server) {
  touch(d.j, d.s, d.t);
  if (merge(d.j.cells, cellsFrom(copy(cellsJson(server))))) applyCells(d.s, d.j.cells);
  server.addAll(cellsFrom(copy(cellsJson(d.j.cells))));
}

void adopt(Device d, Cells server) {
  adoptGuest(d.j, cellsFrom(copy(cellsJson(server))));
  applyCells(d.s, d.j.cells);
}

Map<String, Object?> live(Cells c) => {
  for (final e in c.entries)
    if (e.value.$2 != null) e.key: e.value.$2,
};
Habit habit(String id) => Habit(id: id, name: id, startKey: '2026-12-01');

void main() {
  group('ca thử chung với web', () {
    final want = (cases['cells']! as Map).cast<String, Object?>();
    test('trải trạng thái ra đúng các ô, không có tâm trạng và cài đặt riêng của máy', () {
      final d = Device('may1')..act((s) => s.fromJson((copy(cases['state'])! as Map).cast()));
      final got = (copy(live(d.j.cells))! as Map).cast<String, Object?>();
      expect(got.keys.toSet(), want.keys.toSet());
      for (final k in want.keys) {
        expect(sameValue(got[k], want[k]), isTrue, reason: '$k: ${got[k]} khác ${want[k]}');
      }
      expect(jsonEncode(got).contains('riêng tư'), isFalse);
    });
    test('dựng lại trạng thái từ các ô, không sinh thay đổi giả', () {
      final d = Device('may2');
      d.j.cells = want.map((k, v) => MapEntry(k, (5, v)));
      applyCells(d.s, d.j.cells);
      expect(touch(d.j, d.s, t0), isFalse);
      expect(d.s.profile.blocked, ['youtube', 'tiktok', 'facebook', 'instagram', 'threads', 'lienquan']);
      expect(d.s.pearls, 12.4);
      expect(d.s.owned, {'day', 'gold', 'night'});
    });
    test('chia phần', () {
      for (final e in (cases['parts']! as Map).entries) {
        expect(partOf(e.key as String), e.value, reason: '${e.key}');
      }
    });
    for (final c in (cases['merge']! as List).cast<Map<String, Object?>>()) {
      test('gộp: ${c['name']}', () {
        final local = cellsFrom(copy(c['local']));
        expect(merge(local, cellsFrom(c['remote'])), c['won']);
        expect(sameValue(cellsJson(local), c['out']), isTrue, reason: '${cellsJson(local)}');
      });
    }
  });

  group('hai máy dùng chung một tài khoản', () {
    test('mất mạng, mỗi máy làm một việc: có đủ cả hai, ngọc trai cộng dồn', () {
      final server = <String, Cell>{};
      final a = Device('a')
        ..act(
          (s) => s
            ..addHabit(habit('h1'))
            ..addHabit(habit('h2'))
            ..pearls = 10,
        );
      sync(a, server);
      final b = Device('b');
      sync(b, server);
      a.act((s) => s.toggleHabit(s.habits[0]));
      b.act((s) => s.toggleHabit(s.habits[1]), 5000);
      for (final d in [a, b, a]) {
        sync(d, server);
      }
      for (final d in [a, b]) {
        expect(d.s.ticks, {
          'h1': {'2026-12-16'},
          'h2': {'2026-12-16'},
        });
        expect(d.s.pearls, 10.4);
      }
    });
    test('xoá việc trên một máy thì máy kia cũng mất, không sống lại', () {
      final server = <String, Cell>{};
      final a = Device('a')..act((s) => s.addTask(Task(id: 't', title: 'x', dueKey: '2026-12-16')));
      sync(a, server);
      final b = Device('b');
      sync(b, server);
      expect(b.s.tasks.single.title, 'x');
      a.act((s) => s.removeTask(s.tasks.single));
      sync(a, server);
      b.act((s) => s.profile.pledge = 'cố lên');
      sync(b, server);
      sync(a, server);
      expect([a.s.tasks, b.s.tasks], [isEmpty, isEmpty]);
      expect(a.s.profile.pledge, 'cố lên');
    });
    test('sửa danh sách ngay trong hồ sơ vẫn được nhận ra', () {
      final server = <String, Cell>{};
      final a = Device('a')..act((s) => s.profile.motives.add('exam'));
      a.act((s) => s.profile.motives.add('family'));
      sync(a, server);
      expect(server['profile/motives']!.$2, ['exam', 'family']);
    });
    test('đồng bộ lặp lại nhiều lần không sinh thay đổi', () {
      final server = <String, Cell>{};
      final a = Device('a')..act((s) => s.fromJson((copy(cases['state'])! as Map).cast()));
      final b = Device('b');
      for (final d in [a, b, a, b]) {
        sync(d, server);
      }
      final before = jsonEncode(cellsJson(server));
      for (final d in [a, b, a, b]) {
        d.t += 60000;
        sync(d, server);
      }
      expect(jsonEncode(cellsJson(server)), before);
    });
    test('gặp loại dữ liệu của bản mới hơn thì để yên; giữ đối tượng không đổi', () {
      final server = <String, Cell>{'ghichu/1': (5, 'x'), 'profile/truongMoi': (5, 'x')};
      final a = Device('a')..act((s) => s.addHabit(habit('h1')));
      final keep = a.s.habits.single;
      sync(a, server);
      a.act((s) => s.profile.name = 'An');
      sync(a, server);
      expect([server['ghichu/1'], server['profile/truongMoi']], [(5, 'x'), (5, 'x')]);
      expect(identical(a.s.habits.single, keep), isTrue);
    });
    test('một ô hỏng không làm hỏng dữ liệu trên máy', () {
      final a = Device('a')..act((s) => s.addHabit(habit('h1')));
      expect(() => applyCells(a.s, {'habits/x': (5, 'không phải bản ghi')}), throwsA(anything));
      expect(a.s.habits.single.id, 'h1');
    });
  });

  test('khách gộp vào tài khoản: giữ hồ sơ của tài khoản, thêm thói quen và ngọc trai của khách', () {
    final server = <String, Cell>{};
    sync(
      Device('a')..act(
        (s) => s
          ..addHabit(habit('h1'))
          ..pearls = 10
          ..profile.name = 'An',
      ),
      server,
    );
    final b = Device('b')
      ..act(
        (s) => s
          ..addHabit(habit('h9'))
          ..pearls = 3
          ..profile.name = 'Khách',
        90000,
      );
    adopt(b, server);
    expect(b.s.pearls, 13); // gộp xong ngay trên máy, chưa cần gửi
    sync(b, server);
    expect(b.s.profile.name, 'An');
    expect(b.s.habits.map((h) => h.id).toSet(), {'h1', 'h9'});
    expect(b.s.pearls, 13);
    expect(hasData({}), isFalse);
    expect(hasData({'profile/onboarded': (1, true)}), isTrue);
  });

  test('máy này là bản chép từ máy kia (xuất, nhập file): ngọc trai không bị tính hai lần', () {
    final server = <String, Cell>{};
    final a = Device('a')
      ..act(
        (s) => s
          ..addHabit(habit('h1'))
          ..pearls = 10,
      );
    final b = Device('b')..act((s) => s.fromJson((copy(a.s.toJson())! as Map).cast()));
    b.act((s) => s.pearls = 12); // rồi kiếm thêm 2
    sync(a, server);
    expect(isCopy(b.j.cells, server), isTrue);
    adopt(b, server);
    sync(b, server);
    expect([b.s.pearls, b.s.habits.length], [12, 1]);
  });
}
