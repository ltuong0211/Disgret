import 'dart:io';

import 'package:disgret/app.dart';
import 'package:disgret/data/models.dart';
import 'package:disgret/data/store.dart';
import 'package:disgret/logic/clip_store.dart';
import 'package:disgret/logic/clips.dart';
import 'package:disgret/release.dart';
import 'package:disgret/ui/focus/reel.dart';
import 'package:disgret/ui/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  testWidgets('mất mạng: báo không tải được clip, vẫn vào học được, không tính là lướt qua', (t) async {
    final s = seeded();
    final dir = Directory.systemTemp.createTempSync('kho');
    addTearDown(() => dir.deleteSync(recursive: true));
    ClipCache.instance = ClipCache(() async => dir); // flutter_test chặn mạng: mọi lượt tải đều lỗi
    var done = false;
    await t.pumpWidget(DisGretApp(state: s));
    navKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => ReelScreen(clips: [s.library!.clips.first], onDone: () => done = true),
      ),
    );
    // Đọc ghi file là việc thật, nên phải xen kẽ thời gian thật với khung hình giả.
    for (var i = 0; i < 20; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Không tải được clip'), findsOneWidget);
    for (final label in ['Thử lại', 'Vào học']) {
      final color = t.renderObject<RenderParagraph>(find.text(label)).text.style!.color!;
      expect(color.computeLuminance(), greaterThan(.5), reason: 'chữ "$label" phải sáng vì nằm trên nền tối');
    }
    await t.tap(find.widgetWithText(TextButton, 'Vào học'));
    await t.pump();
    expect(done, isTrue);
    expect(s.clipState.affinity, isEmpty);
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

  testWidgets('bản phát hành không có đăng nhập: màn chào và Cài đặt không nhắc tới tài khoản', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final login = RegExp('đăng nhập|tài khoản', caseSensitive: false);
    await t.pumpWidget(DisGretApp(state: seeded(onboarded: false)));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining(login), findsNothing);
    await t.pumpWidget(DisGretApp(state: seeded()));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byTooltip('Cài đặt'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Giọng của Dizzy'), findsOneWidget);
    expect(find.textContaining(login), findsNothing);
    await t.scrollUntilVisible(find.text('Quyền riêng tư'), 300, scrollable: find.byType(Scrollable).first);
    await t.pump();
    await t.tap(find.text('Quyền riêng tư'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('lưu trong máy này'), findsOneWidget);
    expect(find.textContaining('Muốn giữ lại, dùng Xuất dữ liệu'), findsOneWidget);
    expect(find.textContaining(login), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('màn chào có chỗ đăng nhập; tạo tài khoản thì thấy rõ cái gì được lưu, cái gì ở lại máy', (t) async {
    accountsOn = true;
    addTearDown(() => accountsOn = false);
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = seeded(onboarded: false);
    await t.pumpWidget(DisGretApp(state: s));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Đã có tài khoản? Đăng nhập'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.widgetWithText(BigButton, 'Đăng nhập'));
    await t.pump();
    expect(find.text('Nhập email trước nhé.'), findsOneWidget);
    await t.ensureVisible(find.text('Tạo tài khoản'));
    await t.pump();
    await t.tap(find.text('Tạo tài khoản'));
    await t.pump();
    expect(find.textContaining('Tâm trạng và những gì bạn viết về nó'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(0), 'a@example.com');
    await t.enterText(find.byType(TextField).at(1), 'ngan');
    await t.pump(const Duration(milliseconds: 500)); // ô nhập tự cuộn cho thấy con trỏ
    await t.ensureVisible(find.text('Đồng ý và tạo tài khoản'));
    await t.pump();
    await t.tap(find.text('Đồng ý và tạo tài khoản'));
    await t.pump();
    expect(find.text('Mật khẩu cần ít nhất 8 ký tự.'), findsOneWidget);
    expect(s.account.session, isNull);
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
