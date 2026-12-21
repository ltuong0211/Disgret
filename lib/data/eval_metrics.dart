// 8.3 Evaluation metrics (spec 039, ADR-0027): turns one participant's anonymised export into the
// report's criteria R1–R4, and many participants into the cohort numbers of the evaluation slides.
// Pure Dart with no Flutter import, so the command-line tools under `tool/eval/` use the same rules
// as the app. Every threshold is a named constant below, taken from the report (slides 9–12).

/// The file format written by "Tải file đánh giá" and by the simulator.
const String evalSchema = 'disgret-eval/1';

class EvalRules {
  EvalRules._();

  // R1 · Reset Break on the web: Dizzy's return screen. A participant counts when they chose
  // "Quay lại học" on at least half of the screens they saw.
  static const double r1StudyShare = 0.5;
  static const int r1MinPrompts = 2;
  static const double r1Target = 0.30;

  // R2.1 · Motivation (1–5) before and after a clip: the cohort mean must rise by this much.
  static const double r21MinRise = 0.5;

  // R2.2 · A scheduled study time counts as answered when a session starts from 5 minutes before
  // to 10 minutes after it. A participant counts when at least half of their slots were answered.
  // Only slots on days with a session count: the web cannot remind a student whose page is closed.
  static const Duration r22Early = Duration(minutes: 5);
  static const Duration r22Late = Duration(minutes: 10);
  static const double r22SlotShare = 0.5;
  static const int r22MinSlots = 3;
  static const double r22Target = 0.40;

  // R3.1 · Leaving the Focus tab: back within 5 minutes in at least half of the absences.
  static const Duration r31Return = Duration(minutes: 5);
  static const double r31ReturnShare = 0.5;
  static const int r31MinAbsences = 2;
  static const double r31Target = 0.40;

  // R3.2 · A pause is a break; it is on time when it lasts at most 5 minutes (the length of the
  // phone's "Nghỉ 5 phút"). A participant counts when at least 70% of their breaks were on time.
  static const Duration r32Break = Duration(minutes: 5);
  static const double r32OnTimeShare = 0.7;
  static const int r32MinBreaks = 2;
  static const double r32Target = 0.60;

  // R4.1 · Full planned time in at least 60% of sessions.
  static const double r41CompleteShare = 0.6;
  static const int r41MinSessions = 3;
  static const double r41Target = 0.50;

  /// A session is complete when it is short of the plan by at most this (timer rounding).
  static const Duration completeSlack = Duration(seconds: 5);

  // R4.2 · Participants with at least 14 days: their latest week has as many focus minutes as
  // their first week.
  static const int r42MinDays = 14;
  static const double r42Target = 0.60;
}

// ---------- The export ----------

class EvalSession {
  const EvalSession({
    required this.start,
    required this.plannedMinutes,
    required this.focusedSeconds,
    this.habit = '',
  });

  final DateTime start;
  final int plannedMinutes;
  final int focusedSeconds;

  /// An anonymous key (h1, h2…), never the habit's name.
  final String habit;

  bool get complete => focusedSeconds >= plannedMinutes * 60 - EvalRules.completeSlack.inSeconds;

  Map<String, dynamic> toJson() => {
    'start': start.toIso8601String(),
    'plannedMinutes': plannedMinutes,
    'focusedSeconds': focusedSeconds,
    'habit': habit,
  };

  factory EvalSession.fromJson(Map<String, dynamic> json) => EvalSession(
    start: DateTime.parse(json['start'] as String),
    plannedMinutes: (json['plannedMinutes'] as num).toInt(),
    focusedSeconds: (json['focusedSeconds'] as num).toInt(),
    habit: json['habit'] as String? ?? '',
  );
}

/// One absence from the Focus tab. [prompted] is true when Dizzy's return screen was shown (the
/// absence was longer than the grace period); [action] is `study`, `reel` or null.
class EvalAway {
  const EvalAway({required this.at, required this.seconds, this.prompted = false, this.action});

  final DateTime at;
  final int seconds;
  final bool prompted;
  final String? action;

  Map<String, dynamic> toJson() => {
    'at': at.toIso8601String(),
    'seconds': seconds,
    'prompted': prompted,
    'action': action,
  };

  factory EvalAway.fromJson(Map<String, dynamic> json) => EvalAway(
    at: DateTime.parse(json['at'] as String),
    seconds: (json['seconds'] as num).toInt(),
    prompted: json['prompted'] == true,
    action: json['action'] as String?,
  );
}

/// One pause ("Tạm dừng" to "Tiếp tục").
class EvalPause {
  const EvalPause({required this.at, required this.seconds});

  final DateTime at;
  final int seconds;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'seconds': seconds};

  factory EvalPause.fromJson(Map<String, dynamic> json) => EvalPause(
    at: DateTime.parse(json['at'] as String),
    seconds: (json['seconds'] as num).toInt(),
  );
}

/// Motivation 1–5 just before and just after one clip. Either may be missing (skipped).
class EvalRating {
  const EvalRating({required this.at, this.before, this.after});

  final DateTime at;
  final int? before;
  final int? after;

  bool get paired => before != null && after != null;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'before': before, 'after': after};

  factory EvalRating.fromJson(Map<String, dynamic> json) => EvalRating(
    at: DateTime.parse(json['at'] as String),
    before: (json['before'] as num?)?.toInt(),
    after: (json['after'] as num?)?.toInt(),
  );
}

/// A scheduled study time of a habit with a start time, on a day it was due.
class EvalSlot {
  const EvalSlot({required this.at, this.habit = ''});

  final DateTime at;
  final String habit;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'habit': habit};

  factory EvalSlot.fromJson(Map<String, dynamic> json) =>
      EvalSlot(at: DateTime.parse(json['at'] as String), habit: json['habit'] as String? ?? '');
}

class EvalExport {
  const EvalExport({
    required this.participant,
    required this.joinedAt,
    required this.exportedAt,
    this.source = 'real',
    this.platform = 'web',
    this.sessions = const [],
    this.away = const [],
    this.pauses = const [],
    this.ratings = const [],
    this.slots = const [],
    this.persona,
  });

  /// A random code such as P-7K3Q; never a name, email or account id.
  final String participant;

  /// `real` for a file a student downloaded, `sim` for the simulator.
  final String source;
  final String platform;
  final DateTime joinedAt;
  final DateTime exportedAt;
  final List<EvalSession> sessions;
  final List<EvalAway> away;
  final List<EvalPause> pauses;
  final List<EvalRating> ratings;
  final List<EvalSlot> slots;

  /// Only in simulated files: the persona the simulator played.
  final Map<String, dynamic>? persona;

  Map<String, dynamic> toJson() => {
    'schema': evalSchema,
    'source': source,
    'platform': platform,
    'participant': participant,
    'joinedAt': joinedAt.toIso8601String(),
    'exportedAt': exportedAt.toIso8601String(),
    if (persona != null) 'persona': persona,
    'sessions': [for (final s in sessions) s.toJson()],
    'away': [for (final a in away) a.toJson()],
    'pauses': [for (final p in pauses) p.toJson()],
    'ratings': [for (final r in ratings) r.toJson()],
    'slots': [for (final s in slots) s.toJson()],
  };

  /// Throws [FormatException] for a file of another kind.
  factory EvalExport.fromJson(Map<String, dynamic> json) {
    if (json['schema'] != evalSchema) {
      throw FormatException('Not a $evalSchema file', json['schema']);
    }
    List<T> list<T>(String key, T Function(Map<String, dynamic>) read) => [
      for (final item in (json[key] as List? ?? const [])) read(Map<String, dynamic>.from(item)),
    ];
    return EvalExport(
      participant: json['participant'] as String,
      source: json['source'] as String? ?? 'real',
      platform: json['platform'] as String? ?? 'web',
      joinedAt: DateTime.parse(json['joinedAt'] as String),
      exportedAt: DateTime.parse(json['exportedAt'] as String),
      persona: json['persona'] == null ? null : Map<String, dynamic>.from(json['persona'] as Map),
      sessions: list('sessions', EvalSession.fromJson),
      away: list('away', EvalAway.fromJson),
      pauses: list('pauses', EvalPause.fromJson),
      ratings: list('ratings', EvalRating.fromJson),
      slots: list('slots', EvalSlot.fromJson),
    );
  }
}

// ---------- One participant ----------

/// One criterion for one participant: [rate] is their own share (or null without data), [passes]
/// is null when they have too little data to count.
class EvalCheck {
  const EvalCheck({required this.n, this.rate, this.passes});

  /// How many items the rate is over (prompts, slots, absences, breaks, sessions, days).
  final int n;
  final double? rate;
  final bool? passes;

  bool get eligible => passes != null;

  Map<String, dynamic> toJson() => {'n': n, 'rate': rate, 'passes': passes};
}

class ParticipantMetrics {
  const ParticipantMetrics({
    required this.participant,
    required this.source,
    required this.days,
    required this.sessions,
    required this.focusMinutes,
    required this.r1,
    required this.r21Before,
    required this.r21After,
    required this.r21Pairs,
    required this.r22,
    required this.r31,
    required this.r32,
    required this.r41,
    required this.r42,
    required this.r42FirstWeek,
    required this.r42LastWeek,
    required this.choices,
    this.persona,
  });

  final String participant;
  final String source;

  /// Days from joining to the export.
  final int days;
  final int sessions;
  final int focusMinutes;
  final EvalCheck r1;
  final double? r21Before;
  final double? r21After;
  final int r21Pairs;
  final EvalCheck r22;
  final EvalCheck r31;
  final EvalCheck r32;
  final EvalCheck r41;
  final EvalCheck r42;
  final int r42FirstWeek;
  final int r42LastWeek;

  /// What was chosen on Dizzy's return screens: study, reel, none.
  final Map<String, int> choices;
  final Map<String, dynamic>? persona;

  Map<String, dynamic> toJson() => {
    'participant': participant,
    'source': source,
    'days': days,
    'sessions': sessions,
    'focusMinutes': focusMinutes,
    'r1': r1.toJson(),
    'r21': {'before': r21Before, 'after': r21After, 'pairs': r21Pairs},
    'r22': r22.toJson(),
    'r31': r31.toJson(),
    'r32': r32.toJson(),
    'r41': r41.toJson(),
    'r42': {...r42.toJson(), 'firstWeek': r42FirstWeek, 'lastWeek': r42LastWeek},
    'choices': choices,
    if (persona != null) 'persona': persona,
  };
}

class EvalMetrics {
  EvalMetrics._();

  static double? _share(int part, int whole) => whole == 0 ? null : part / whole;

  static EvalCheck _check(int part, int whole, {required int min, required double need}) {
    final rate = _share(part, whole);
    return EvalCheck(n: whole, rate: rate, passes: whole < min ? null : rate! >= need);
  }

  static double? _mean(Iterable<int> values) =>
      values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;

  static ParticipantMetrics of(EvalExport e) {
    // R1: Dizzy's return screens and the choices on them.
    final prompts = e.away.where((a) => a.prompted).toList();
    final study = prompts.where((a) => a.action == 'study').length;
    final reel = prompts.where((a) => a.action == 'reel').length;
    final r1 = _check(
      study,
      prompts.length,
      min: EvalRules.r1MinPrompts,
      need: EvalRules.r1StudyShare,
    );

    // R2.1: only clips with both answers.
    final pairs = e.ratings.where((r) => r.paired).toList();

    // R2.2: a slot is answered by a session that starts close to it, on days with a session.
    final studyDays = {for (final s in e.sessions) _dayOf(s.start)};
    final slots = e.slots.where((slot) => studyDays.contains(_dayOf(slot.at))).toList();
    var answered = 0;
    for (final slot in slots) {
      final from = slot.at.subtract(EvalRules.r22Early);
      final to = slot.at.add(EvalRules.r22Late);
      if (e.sessions.any((s) => !s.start.isBefore(from) && !s.start.isAfter(to))) answered++;
    }
    final r22 = _check(
      answered,
      slots.length,
      min: EvalRules.r22MinSlots,
      need: EvalRules.r22SlotShare,
    );

    // R3.1: absences long enough for Dizzy to show, back within 5 minutes.
    final back = prompts.where((a) => a.seconds <= EvalRules.r31Return.inSeconds).length;
    final r31 = _check(
      back,
      prompts.length,
      min: EvalRules.r31MinAbsences,
      need: EvalRules.r31ReturnShare,
    );

    // R3.2: breaks back on time.
    final onTime = e.pauses.where((p) => p.seconds <= EvalRules.r32Break.inSeconds).length;
    final r32 = _check(
      onTime,
      e.pauses.length,
      min: EvalRules.r32MinBreaks,
      need: EvalRules.r32OnTimeShare,
    );

    // R4.1: sessions run to the planned end.
    final complete = e.sessions.where((s) => s.complete).length;
    final r41 = _check(
      complete,
      e.sessions.length,
      min: EvalRules.r41MinSessions,
      need: EvalRules.r41CompleteShare,
    );

    // R4.2: first week after joining against the last 7 days before the export.
    final days = _dayOf(e.exportedAt).difference(_dayOf(e.joinedAt)).inDays;
    int minutesBetween(DateTime from, DateTime to) =>
        e.sessions
            .where((s) => !s.start.isBefore(from) && s.start.isBefore(to))
            .fold<int>(0, (sum, s) => sum + s.focusedSeconds) ~/
        60;
    final joined = _dayOf(e.joinedAt);
    final first = minutesBetween(joined, joined.add(const Duration(days: 7)));
    final lastEnd = _dayOf(e.exportedAt);
    final last = minutesBetween(lastEnd.subtract(const Duration(days: 7)), lastEnd);
    final r42 = EvalCheck(
      n: days,
      rate: first == 0 ? null : last / first,
      passes: days < EvalRules.r42MinDays ? null : last >= first && last > 0,
    );

    return ParticipantMetrics(
      participant: e.participant,
      source: e.source,
      days: days,
      sessions: e.sessions.length,
      focusMinutes: e.sessions.fold<int>(0, (sum, s) => sum + s.focusedSeconds) ~/ 60,
      r1: r1,
      r21Before: _mean(pairs.map((r) => r.before!)),
      r21After: _mean(pairs.map((r) => r.after!)),
      r21Pairs: pairs.length,
      r22: r22,
      r31: r31,
      r32: r32,
      r41: r41,
      r42: r42,
      r42FirstWeek: first,
      r42LastWeek: last,
      choices: {'study': study, 'reel': reel, 'none': prompts.length - study - reel},
      persona: e.persona,
    );
  }

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}

// ---------- The cohort ----------

/// One criterion over the cohort: [eligible] participants had enough data, [passed] of them met
/// the per-participant rule; the criterion is met when passed / eligible reaches [target].
class CohortCriterion {
  const CohortCriterion({
    required this.code,
    required this.eligible,
    required this.passed,
    required this.target,
  });

  final String code;
  final int eligible;
  final int passed;
  final double target;

  double? get share => eligible == 0 ? null : passed / eligible;
  bool get met => share != null && share! >= target;

  Map<String, dynamic> toJson() => {
    'code': code,
    'eligible': eligible,
    'passed': passed,
    'share': share,
    'target': target,
    'met': met,
  };
}

class CohortReport {
  const CohortReport({
    required this.participants,
    required this.criteria,
    required this.r21Before,
    required this.r21After,
    required this.r21Participants,
    required this.beforeHistogram,
    required this.afterHistogram,
    required this.choices,
    required this.returnBuckets,
    required this.sessions,
    required this.focusMinutes,
  });

  final List<ParticipantMetrics> participants;
  final List<CohortCriterion> criteria;

  /// Mean over participants of their own mean rating (each person weighs the same).
  final double? r21Before;
  final double? r21After;
  final int r21Participants;

  /// How many clip ratings were 1, 2, 3, 4 and 5.
  final List<int> beforeHistogram;
  final List<int> afterHistogram;
  final Map<String, int> choices;

  /// Absences that brought Dizzy, by how long: <1, 1–5, 5–15, >15 minutes.
  final List<int> returnBuckets;
  final int sessions;
  final int focusMinutes;

  bool get r21Met =>
      r21Before != null && r21After != null && r21After! - r21Before! >= EvalRules.r21MinRise;

  static CohortReport of(List<EvalExport> exports) {
    final people = [for (final e in exports) EvalMetrics.of(e)];

    CohortCriterion criterion(String code, EvalCheck Function(ParticipantMetrics) pick, double t) {
      final eligible = people.map(pick).where((c) => c.eligible).toList();
      return CohortCriterion(
        code: code,
        eligible: eligible.length,
        passed: eligible.where((c) => c.passes!).length,
        target: t,
      );
    }

    final rated = people.where((p) => p.r21Before != null).toList();
    double? meanOf(Iterable<double> values) =>
        values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;

    final before = List<int>.filled(5, 0);
    final after = List<int>.filled(5, 0);
    final buckets = List<int>.filled(4, 0);
    for (final e in exports) {
      for (final r in e.ratings.where((r) => r.paired)) {
        before[r.before!.clamp(1, 5) - 1]++;
        after[r.after!.clamp(1, 5) - 1]++;
      }
      for (final a in e.away.where((a) => a.prompted)) {
        final m = a.seconds / 60;
        buckets[m < 1
            ? 0
            : m <= 5
            ? 1
            : m <= 15
            ? 2
            : 3]++;
      }
    }
    final choices = {'study': 0, 'reel': 0, 'none': 0};
    for (final p in people) {
      p.choices.forEach((k, v) => choices[k] = (choices[k] ?? 0) + v);
    }

    return CohortReport(
      participants: people,
      criteria: [
        criterion('R1', (p) => p.r1, EvalRules.r1Target),
        criterion('R2.2', (p) => p.r22, EvalRules.r22Target),
        criterion('R3.1', (p) => p.r31, EvalRules.r31Target),
        criterion('R3.2', (p) => p.r32, EvalRules.r32Target),
        criterion('R4.1', (p) => p.r41, EvalRules.r41Target),
        criterion('R4.2', (p) => p.r42, EvalRules.r42Target),
      ],
      r21Before: meanOf(rated.map((p) => p.r21Before!)),
      r21After: meanOf(rated.map((p) => p.r21After!)),
      r21Participants: rated.length,
      beforeHistogram: before,
      afterHistogram: after,
      choices: choices,
      returnBuckets: buckets,
      sessions: people.fold(0, (sum, p) => sum + p.sessions),
      focusMinutes: people.fold(0, (sum, p) => sum + p.focusMinutes),
    );
  }

  Map<String, dynamic> toJson() => {
    'participantCount': participants.length,
    'sessions': sessions,
    'focusMinutes': focusMinutes,
    'criteria': [for (final c in criteria) c.toJson()],
    'r21': {
      'before': r21Before,
      'after': r21After,
      'participants': r21Participants,
      'minRise': EvalRules.r21MinRise,
      'met': r21Met,
      'beforeHistogram': beforeHistogram,
      'afterHistogram': afterHistogram,
    },
    'choices': choices,
    'returnBuckets': returnBuckets,
    'participants': [for (final p in participants) p.toJson()],
  };
}
