// Cầu nối Android: khoảng dừng 10 giây khi mở app giải trí trong giờ Focus.
// Dịch vụ trợ năng chỉ đọc tên gói của app đang mở, không đọc nội dung màn hình.
import 'package:flutter/services.dart';

class NativeBridge {
  static const _ch = MethodChannel('disgret/native');

  static Future<void> setFocus({required bool active, required List<String> packages, required int endsAtMs, int allowUntilMs = 0}) async {
    try {
      await _ch.invokeMethod('setFocus', {'active': active, 'packages': packages, 'endsAt': endsAtMs, 'allowUntil': allowUntilMs});
    } on MissingPluginException {
      // Không chạy trên Android (test, iOS): bỏ qua.
    } on PlatformException {
      // Bỏ qua.
    }
  }

  static Future<bool> accessibilityEnabled() async {
    try {
      return (await _ch.invokeMethod<bool>('accessibilityEnabled')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await _ch.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<void> openApp(String package) async {
    try {
      await _ch.invokeMethod('openApp', {'package': package});
    } catch (_) {}
  }

  /// App mở bị chặn trong giờ Focus: Android gửi tên gói lên Flutter để hiện khoảng dừng.
  static void onPause(void Function(String package) handler) {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'pause') handler(call.arguments as String);
      return null;
    });
  }

  static Future<String?> initialPause() async {
    try {
      return await _ch.invokeMethod<String>('initialPause');
    } catch (_) {
      return null;
    }
  }
}
