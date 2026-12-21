// 6.2 Mô hình dữ liệu – nhật ký sự kiện để thống kê hành vi.

enum EventType {
  reelWatched('reel_watched'),
  interventionShown('intervention_shown'),
  choseStudy('chose_study'),
  choseReel('chose_reel'),
  choseBreak('chose_break'),
  sessionDistracted('session_distracted'),

  /// Spec 002: the motivation step was skipped ("Bỏ qua"); see [MotivationSkippedMeta].
  motivationSkipped('motivation_skipped'),

  /// Spec 038: the web's local away log (one absence from the Focus tab); see [TabAwayMeta].
  /// Written by the web only and never synced.
  tabAway('tab_away'),

  /// Spec 039: a pause of a web Focus session ("Tạm dừng" to "Tiếp tục"); see [FocusPausedMeta].
  /// Local only, never synced.
  focusPaused('focus_paused'),

  /// Spec 039: one answer to "Lúc này bạn muốn học cỡ nào?" around a clip, asked only while the
  /// student takes part in the evaluation; see [MotivationRatingMeta]. Local only, never synced.
  motivationRating('motivation_rating'),

  // Social reel events from before spec 002. Never logged any more; kept only so events stored
  // by older versions still parse ([fromValue] throws on unknown values).
  reelLiked('reel_liked'),
  reelUnliked('reel_unliked'),
  reelCommented('reel_commented'),
  reelShared('reel_shared');

  const EventType(this.value);

  /// Tên sự kiện lưu trong Hive, đúng theo mô hình dữ liệu 6.2.
  final String value;

  static EventType fromValue(String value) => values.firstWhere((type) => type.value == value);
}

/// Tên các khoá trong meta của sự kiện reel_watched.
class ReelWatchMeta {
  ReelWatchMeta._();

  static const String reelId = 'reelId';
  static const String secondsWatched = 'secondsWatched';
  static const String completed = 'completed';

  /// Only present when a session was started from this reel's end card ("Bắt đầu N phút" or
  /// "Chỉ 5 phút thôi").
  static const String startedFocus = 'startedFocus';
}

/// Meta keys of motivation_skipped (spec 002 data-model.md).
class MotivationSkippedMeta {
  MotivationSkippedMeta._();

  /// [ReelContext.start] or [ReelContext.distracted].
  static const String context = 'context';

  /// 1-based index of the reel on screen when the step was skipped.
  static const String position = 'position';
}

/// Meta keys of tab_away (spec 038 FR-023). The event time is when the student left.
class TabAwayMeta {
  TabAwayMeta._();

  static const String sessionId = 'sessionId';
  static const String seconds = 'seconds';

  /// An [AwayLevel] name, or absent when the absence was within the grace period.
  static const String level = 'level';

  /// An [AwayAction] name, or absent when nothing was chosen.
  static const String action = 'action';
}

/// Meta keys of focus_paused (spec 039). The event time is when the pause began.
class FocusPausedMeta {
  FocusPausedMeta._();

  static const String sessionId = 'sessionId';
  static const String seconds = 'seconds';
}

/// Meta keys of motivation_rating (spec 039).
class MotivationRatingMeta {
  MotivationRatingMeta._();

  /// Both answers around one clip share this id.
  static const String pair = 'pair';

  /// `before` or `after` the clip.
  static const String phase = 'phase';

  /// 1 to 5.
  static const String score = 'score';
}

/// Tên các khoá trong meta của sự kiện session_distracted.
class SessionDistractedMeta {
  SessionDistractedMeta._();

  static const String awaySeconds = 'awaySeconds';
  static const String distractionIndex = 'distractionIndex';
}

/// 8.2 Tên các khoá trong meta của sự kiện intervention_shown, do phần Kotlin ghi.
class InterventionShownMeta {
  InterventionShownMeta._();

  static const String packageName = 'packageName';
  static const String appLabel = 'appLabel';
  static const String waitSeconds = 'waitSeconds';
}

/// 8.2 Tên khoá trong meta của sự kiện chose_break, do phần Kotlin ghi.
class ChoseBreakMeta {
  ChoseBreakMeta._();

  static const String minutes = 'minutes';
}

class Event {
  const Event({required this.id, required this.type, required this.time, this.meta = const {}});

  final String id;
  final EventType type;
  final DateTime time;

  /// Thông tin thêm tuỳ loại sự kiện, ví dụ {'reelId': 'r1'}.
  final Map<String, dynamic> meta;

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.value,
    'time': time.toIso8601String(),
    'meta': meta,
  };

  factory Event.fromMap(Map<String, dynamic> map) => Event(
    id: map['id'] as String,
    type: EventType.fromValue(map['type'] as String),
    time: DateTime.parse(map['time'] as String),
    meta: Map<String, dynamic>.from(map['meta'] as Map),
  );
}
