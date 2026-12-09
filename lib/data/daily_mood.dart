// 1.5 Tâm trạng buổi sáng (spec 026): one answer a day, asked on Hôm nay. Kept on the phone only.

enum DailyMood {
  veryBad(1, 'Rất tệ'),
  bad(2, 'Tệ'),
  okay(3, 'Bình thường'),
  good(4, 'Tốt'),
  great(5, 'Rất tốt');

  const DailyMood(this.value, this.label);

  /// 1 (Rất tệ) to 5 (Rất tốt), as stored.
  final int value;
  final String label;

  /// Rất tệ or Tệ: the motivation step picks gentler clips (spec 026 FR-004).
  bool get isLow => value <= 2;

  /// Unknown stored values (from a later version) read as no answer.
  static DailyMood? fromValue(Object? value) {
    for (final mood in values) {
      if (mood.value == value) return mood;
    }
    return null;
  }
}
