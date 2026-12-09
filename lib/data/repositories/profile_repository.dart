// 6.2 Lưu trữ local – hồ sơ người dùng và cờ "đã qua onboarding".
import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  static const String _profileKey = 'user';
  static const String _onboardingDoneKey = 'onboarding_done';
  static const String _tourPendingKey = 'tour_pending';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  /// False ở lần mở app đầu tiên; router dựa vào đây để vào onboarding hay home.
  bool get isOnboardingDone => _box.get(_onboardingDoneKey, defaultValue: false) as bool;

  UserProfile? get profile {
    final value = _box.get(_profileKey);
    return value == null ? null : UserProfile.fromMap(Map<String, dynamic>.from(value as Map));
  }

  Future<void> saveProfile(UserProfile profile) => _put(_profileKey, profile.toMap());

  /// Lưu hồ sơ và đánh dấu đã xong onboarding.
  Future<void> completeOnboarding(UserProfile profile) async {
    await saveProfile(profile);
    await _put(_onboardingDoneKey, true);
  }

  /// Cho phép xem lại onboarding, hồ sơ đã lưu vẫn được giữ.
  Future<void> resetOnboarding() => _put(_onboardingDoneKey, false);

  Future<void> _put(String key, Object value) => _box.put(key, value);

  /// 5.7 The guided tour waits to be shown on Hôm nay (spec 022).
  bool get isTourPending => _box.get(_tourPendingKey, defaultValue: false) as bool;

  Future<void> setTourPending(bool pending) => _box.put(_tourPendingKey, pending);
}
