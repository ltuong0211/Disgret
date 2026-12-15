import 'package:disgret/app.dart';
import 'package:disgret/data/models.dart';
import 'package:disgret/data/store.dart';
import 'package:disgret/logic/clips.dart';
import 'package:disgret/ui/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recommender_test.dart' show loadLib;

AppState seeded({bool onboarded = true}) {
  final s = AppState(clock: () => DateTime(2026, 12, 9, 14), persist: false)
    ..library = loadLib()
    ..profile.name = 'Khang'
    ..profile.onboarded = onboarded;
  s.habits.add(Habit(id: 'h1', name: 'Đọc sách 20 phút', anchor: 'Sau khi ăn trưa', startKey: '2026-12-01'));
  s.tasks.add(Task(id: 't1', title: 'Nộp bài tập Toán', dueKey: '2026-12-08'));
  return s;
}

void main() {
  testWidgets('chưa xong mở đầu thì vào màn chào', (t) async {
    await t.pumpWidget(DisGretApp(state: seeded(onboarded: false)));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.textContaining('Dizzy'), findsWidgets);
  });

  testWidgets('Trang chủ: thói quen, việc quá hạn, tick được', (t) async {
    final s = seeded();
    await t.pumpWidget(DisGretApp(state: s));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Đọc sách 20 phút'), findsOneWidget);
    expect(find.text('Quá hạn từ hôm qua'), findsOneWidget);
    await t.tap(find.byType(TickCircle).first);
    await t.pump();
    expect(s.isTicked(s.habits.first, s.todayK), isTrue);
  });

  testWidgets('uống nước: bấm nút đếm từ 0/8 lên 1/8, bớt về 0/8', (t) async {
    t.view.physicalSize = const Size(360, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = seeded();
    s.habits.add(Habit(id: 'w', name: 'Uống 8 ly nước', startKey: '2026-12-01', goal: 8, unit: 'ly'));
    await t.pumpWidget(DisGretApp(state: s));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('0/8 ly'), findsOneWidget);
    await t.tap(find.byType(CounterButton));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('1/8 ly'), findsOneWidget);
    await t.tap(find.byTooltip('Bớt 1 ly'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('0/8 ly'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('thêm việc lẻ có đếm số lần', (t) async {
    t.view.physicalSize = const Size(360, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = seeded();
    await t.pumpWidget(DisGretApp(state: s));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byTooltip('Thêm việc lẻ'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.enterText(find.byType(TextField).first, 'Làm đề');
    await t.tap(find.text('Đếm số lần'));
    await t.pump();
    await t.tap(find.byTooltip('Bớt 1'));
    await t.pump();
    await t.tap(find.text('Thêm việc'));
    await t.pump(const Duration(milliseconds: 500));
    expect((s.tasks.last.title, s.tasks.last.goal, s.tasks.last.unit), ('Làm đề', 7, 'lần'));
    expect(t.takeException(), isNull);
  });

  testWidgets('đi qua các tab không lỗi', (t) async {
    await t.pumpWidget(DisGretApp(state: seeded()));
    await t.pump(const Duration(milliseconds: 300));
    for (final l in ['Thói quen', 'Lịch', 'Cửa hàng', 'Trang chủ']) {
      await t.tap(find.bySemanticsLabel(l).last);
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(t.takeException(), isNull);
  });

  test('ClipCtx có hai ngữ cảnh', () => expect(ClipCtx.values.length, 2));
}
