// 1.5 Tâm trạng buổi sáng (spec 026): date key → mood value, in the profile box. Not synced
// (not on the ADR-0013 allow-list).
import 'package:hive/hive.dart';

import '../daily_mood.dart';
import '../date_utils.dart';
import '../hive_boxes.dart';

class MoodRepository {
  static const String _key = 'daily_mood';

  /// Days older than this are dropped when a new answer is saved.
  static const int keepDays = 60;

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  Map<String, int> get _all {
    final raw = _box.get(_key);
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is int) entry.key as String: entry.value as int,
    };
  }

  DailyMood? moodOn(DateTime day) => DailyMood.fromValue(_all[dateKey(day)]);

  Future<void> save(DateTime day, DailyMood mood) {
    final oldest = dateKey(dateOnly(day).subtract(const Duration(days: keepDays)));
    final next = {
      for (final entry in _all.entries)
        if (entry.key.compareTo(oldest) > 0) entry.key: entry.value,
      dateKey(day): mood.value,
    };
    return _box.put(_key, next);
  }
}
