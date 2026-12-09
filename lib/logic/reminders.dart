// Lịch nhắc của Dizzy. Mỗi lần dữ liệu đổi, app tính lại lời nhắc của hôm nay và đặt thông báo cục bộ.
//
// - Giờ trống = khoảng giữa các lịch bận, dài ít nhất 20 phút, trước 22:00. Nhắc ở đầu khoảng trống.
// - Mức Nhẹ, Vừa, Gắt: cách nhau 60, 30, 15 phút; tối đa 3, 6, 10 lần mỗi ngày.
// - Mỗi việc tối đa 3 bước (nhắc nhẹ → động lực đã hẹn kèm 1 clip → dời hay làm bản nhỏ) rồi dừng.
// - Còn nhiều việc mà ít giờ (việc còn lại chiếm quá 80% thời gian tới 22:00): gộp thành 1 lời nhắc.
// - 22:00 đến 07:00 im lặng. Không nhắc khi đang Focus hay trong lịch bận.
// - Câu hỏi tâm trạng lúc 07:00 (hoặc ngay sau lịch bận lúc 07:00) không tính vào số lần nhắc.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/day.dart';
import '../data/options.dart';
import '../data/store.dart';
import 'voice.dart';

class Planned {
  Planned(this.id, this.at, this.title, this.body, this.payload);
  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String payload;
}

/// Hàm thuần: lời nhắc của một ngày, để test và để màn Lịch hiển thị.
List<Planned> planDay(AppState s, {DateTime? at, bool inFocus = false}) {
  final now = at ?? s.now();
  final day = dayOf(now);
  final nowMin = now.hour * 60 + now.minute + (keyOf(day) == keyOf(DateTime(now.year, now.month, now.day)) ? 0 : 24 * 60);
  final p = s.profile;
  final tone = s.toneToday;
  final level = s.levelToday;
  final out = <Planned>[];
  DateTime t(int m) => DateTime(day.year, day.month, day.day).add(Duration(minutes: m));

  // Chuẩn bị trước lịch 15 phút.
  if (p.prepReminder) {
    var id = 200;
    for (final e in s.eventsOn(day).where((e) => e.prep)) {
      final m = e.start - 15;
      if (m > nowMin && !isQuiet(m)) {
        out.add(Planned(id++, t(m), 'Dizzy', '15 phút nữa: ${e.title}${e.place.isEmpty ? '' : ' · ${e.place}'}', 'home'));
      }
    }
  }

  // Tổng kết cuối ngày 21:00.
  if (p.daySummary && 21 * 60 > nowMin) {
    out.add(Planned(2, t(21 * 60), 'Dizzy · Tổng kết ngày', summary(tone, s.todayDone, s.todayTotal), 'home'));
  }

  if (!p.freeSlotReminders || inFocus) return out;
  final open = <String>[...s.openTasks.map((x) => x.title), ...s.todayHabits.where((h) => !s.isTicked(h, s.todayK)).map((h) => h.name)];
  if (open.isEmpty) return out;

  final gap = levelGap[level]!;
  final maxN = levelMax[level]!;
  final slots = s.freeSlots(day, from: quietEnd).where((x) => x.$2 > nowMin + 5).toList();
  final freeLeft = slots.fold(0, (a, x) => a + x.$2 - (x.$1 < nowMin ? nowMin : x.$1));
  final need = s.openTasks.fold(0, (a, x) => a + (x.minutes ?? 30)) + s.todayHabits.where((h) => !s.isTicked(h, s.todayK)).length * 20;
  if (freeLeft > 0 && need > freeLeft * .8 && open.length > 2) {
    final first = slots.first;
    final m = first.$1 < nowMin ? nowMin + 5 : first.$1;
    out.add(Planned(10, t(m), 'Dizzy', 'Hôm nay còn ${open.length} việc mà không nhiều giờ. Chọn 1 việc quan trọng nhất nhé.', 'home'));
    return out;
  }

  var count = 0;
  var step = 0;
  var lastAt = -9999;
  final focusName = open.first;
  for (final (start, end) in slots) {
    var m = start < nowMin ? nowMin + 5 : start;
    if (m - lastAt < gap) m = lastAt + gap;
    while (m + 10 <= end && count < maxN && step < 3 && !isQuiet(m)) {
      final until = hhmm(end);
      final later = hhmm(((end + 30) ~/ 30) * 30);
      final (body, payload) = switch (step) {
        0 => (step1(tone, open.length, open, until), 'home'),
        1 => (step2(tone, p.pledge), 'clip'),
        _ => (step3(tone, focusName, later), 'home'),
      };
      out.add(Planned(10 + count, t(m), 'Dizzy', body, payload));
      count++;
      step++;
      lastAt = m;
      m += gap;
    }
    if (count >= maxN || step >= 3) break;
  }
  return out;
}

/// Giờ hỏi tâm trạng sáng mai: 07:00, hoặc ngay khi lịch bận lúc 07:00 kết thúc.
DateTime moodAskTime(AppState s, DateTime day) {
  var m = 7 * 60;
  for (final e in s.eventsOn(day)) {
    if (e.start <= m && e.end > m) m = e.end;
  }
  return DateTime(day.year, day.month, day.day).add(Duration(minutes: m));
}

class Reminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static void Function(String payload)? onTap;

  static Future<String?> init() async {
    if (kIsWeb) return null;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    }
    try {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload ?? 'home'),
      );
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) return launch!.notificationResponse?.payload;
    } catch (_) {}
    return null;
  }

  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    final a = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a != null) return (await a.requestNotificationsPermission()) ?? false;
    final i = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return (await i?.requestPermissions(alert: true, sound: true)) ?? false;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'dizzy',
      'Lời nhắc của Dizzy',
      channelDescription: 'Nhắc vào giờ rảnh, hỏi tâm trạng buổi sáng, tổng kết ngày',
      importance: Importance.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> reschedule(AppState s, {bool inFocus = false}) async {
    if (!_ready || !s.profile.onboarded || !s.profile.notifAllowed) return;
    try {
      await _plugin.cancelAll();
      final now = s.now();
      final plans = planDay(s, inFocus: inFocus);
      if (s.profile.moodAsk) {
        final tomorrow = addDays(s.today, 1);
        final name = s.profile.name.isEmpty ? '' : ' ${s.profile.name}';
        plans.add(Planned(1, moodAskTime(s, tomorrow), 'Dizzy', 'Chào buổi sáng$name ☀️ Ngày hôm qua của bạn như thế nào?', 'mood'));
      }
      for (final p in plans) {
        if (!p.at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          p.id,
          p.title,
          p.body,
          tz.TZDateTime.from(p.at, tz.local),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: p.payload,
        );
      }
    } catch (e) {
      debugPrint('reminders: $e');
    }
  }

  static Future<void> show(String title, String body, {String payload = 'home'}) async {
    if (!_ready) return;
    await _plugin.show(99, title, body, _details, payload: payload);
  }
}
