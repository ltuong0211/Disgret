// 8.3 Simulated participants for a dry run of the evaluation (spec 039). Plays students with
// different habits on the web version day by day and writes the same anonymised file a real
// student downloads, marked `"source": "sim"` and carrying the persona that was played, so the
// dashboard always tells simulated data apart from real data.
//
//   dart run tool/eval/simulate.dart [--users 37] [--seed 2026] [--until 2026-12-20]
//                                    [--out eval/exports/sim]
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:focus_app/data/eval_metrics.dart';

/// One kind of student. Every number is a centre; each participant gets their own draw around it.
class Archetype {
  const Archetype({
    required this.label,
    required this.about,
    required this.activeDays,
    required this.trend,
    required this.sessionsPerDay,
    required this.minutes,
    required this.hour,
    required this.scheduled,
    required this.punctual,
    required this.leavesPerSession,
    required this.awayMedianSec,
    required this.studyChoice,
    required this.reelChoice,
    required this.completes,
    required this.pausesPerSession,
    required this.pauseMedianSec,
    required this.answers,
    required this.motivation,
    required this.clipLift,
    this.weekendFactor = 0.8,
    this.examBoost = 1.0,
    this.dropAfterDays,
  });

  final String label;
  final String about;

  /// Chance to study on a weekday, before trend and weekend.
  final double activeDays;

  /// Change of [activeDays] per week (−0.15 = fades, +0.1 = ramps up).
  final double trend;
  final double sessionsPerDay;
  final List<int> minutes;

  /// Usual hour of the first session.
  final double hour;

  /// Chance the student schedules habits at a fixed time.
  final double scheduled;

  /// Chance to start within the 10-minute window when a time is scheduled.
  final double punctual;
  final double leavesPerSession;
  final double awayMedianSec;
  final double studyChoice;
  final double reelChoice;
  final double completes;
  final double pausesPerSession;
  final double pauseMedianSec;

  /// Chance to answer the 1–5 question instead of "Bỏ qua".
  final double answers;

  /// Usual motivation before a clip (1–5).
  final double motivation;

  /// Usual rise after a clip.
  final double clipLift;
  final double weekendFactor;

  /// Multiplier on activity in the exam weeks (from 9 December).
  final double examBoost;

  /// Stops using the app after about this many days.
  final int? dropAfterDays;
}

const List<Archetype> archetypes = [
  Archetype(
    label: 'Kỷ luật buổi sáng',
    about: 'Học đều đặn trước giờ lên lớp, ít rời tab, hiếm khi xem clip.',
    activeDays: .85,
    trend: .0,
    sessionsPerDay: 1.6,
    minutes: [45, 25, 60],
    hour: 6.5,
    scheduled: .9,
    punctual: .8,
    leavesPerSession: .35,
    awayMedianSec: 70,
    studyChoice: .8,
    reelChoice: .1,
    completes: .85,
    pausesPerSession: .3,
    pauseMedianSec: 200,
    answers: .7,
    motivation: 3.3,
    clipLift: .9,
  ),
  Archetype(
    label: 'Cú đêm hay lướt',
    about: 'Học khuya, hay chuyển sang tab khác, thường chọn xem clip khi Dizzy hiện.',
    activeDays: .6,
    trend: .0,
    sessionsPerDay: 1.3,
    minutes: [25, 15],
    hour: 22.8,
    scheduled: .3,
    punctual: .3,
    leavesPerSession: 1.8,
    awayMedianSec: 340,
    studyChoice: .3,
    reelChoice: .5,
    completes: .4,
    pausesPerSession: .7,
    pauseMedianSec: 420,
    answers: .8,
    motivation: 1.8,
    clipLift: 2.0,
    weekendFactor: 1.1,
  ),
  Archetype(
    label: 'Ôn thi nước rút',
    about: 'Tuần đầu dùng ít, gần thi thì học dày lên hẳn.',
    activeDays: .35,
    trend: .12,
    sessionsPerDay: 1.8,
    minutes: [45, 60, 25],
    hour: 19.5,
    scheduled: .5,
    punctual: .55,
    leavesPerSession: .9,
    awayMedianSec: 180,
    studyChoice: .55,
    reelChoice: .3,
    completes: .65,
    pausesPerSession: .8,
    pauseMedianSec: 260,
    answers: .6,
    motivation: 2.3,
    clipLift: 1.6,
    examBoost: 1.6,
  ),
  Archetype(
    label: 'Hăng hái rồi nguội',
    about: 'Tuần đầu rất chăm, sau đó thưa dần khi hết hứng.',
    activeDays: .9,
    trend: -.22,
    sessionsPerDay: 1.5,
    minutes: [25, 45],
    hour: 20.5,
    scheduled: .7,
    punctual: .5,
    leavesPerSession: 1.1,
    awayMedianSec: 220,
    studyChoice: .5,
    reelChoice: .3,
    completes: .55,
    pausesPerSession: .5,
    pauseMedianSec: 300,
    answers: .75,
    motivation: 2.6,
    clipLift: 1.4,
  ),
  Archetype(
    label: 'Mê clip động lực',
    about: 'Gần như luôn bấm xem clip, điểm động lực tăng rõ sau clip.',
    activeDays: .65,
    trend: .03,
    sessionsPerDay: 1.2,
    minutes: [25],
    hour: 20.0,
    scheduled: .4,
    punctual: .45,
    leavesPerSession: 1.3,
    awayMedianSec: 150,
    studyChoice: .25,
    reelChoice: .7,
    completes: .6,
    pausesPerSession: .4,
    pauseMedianSec: 240,
    answers: .9,
    motivation: 2.0,
    clipLift: 2.2,
  ),
  Archetype(
    label: 'Không tin clip',
    about: 'Thấy clip sến, thường bỏ qua và quay lại học luôn.',
    activeDays: .7,
    trend: .0,
    sessionsPerDay: 1.3,
    minutes: [25, 45],
    hour: 15.5,
    scheduled: .5,
    punctual: .6,
    leavesPerSession: .8,
    awayMedianSec: 120,
    studyChoice: .65,
    reelChoice: .1,
    completes: .7,
    pausesPerSession: .4,
    pauseMedianSec: 220,
    answers: .5,
    motivation: 3.0,
    clipLift: .3,
  ),
  Archetype(
    label: 'Bận đi làm thêm',
    about: 'Lịch lộn xộn, hay lỡ giờ đã đặt, phiên ngắn 15 phút.',
    activeDays: .5,
    trend: -.03,
    sessionsPerDay: 1.1,
    minutes: [15, 25],
    hour: 21.5,
    scheduled: .6,
    punctual: .25,
    leavesPerSession: .9,
    awayMedianSec: 200,
    studyChoice: .5,
    reelChoice: .2,
    completes: .6,
    pausesPerSession: .6,
    pauseMedianSec: 380,
    answers: .5,
    motivation: 2.4,
    clipLift: 1.1,
    weekendFactor: 1.3,
  ),
  Archetype(
    label: 'Cầu toàn',
    about: 'Phiên dài, luôn cố chạy hết giờ, nghỉ đúng hẹn.',
    activeDays: .75,
    trend: .02,
    sessionsPerDay: 1.4,
    minutes: [60, 45],
    hour: 14.0,
    scheduled: .8,
    punctual: .7,
    leavesPerSession: .5,
    awayMedianSec: 90,
    studyChoice: .75,
    reelChoice: .15,
    completes: .9,
    pausesPerSession: 1.2,
    pauseMedianSec: 180,
    answers: .65,
    motivation: 3.4,
    clipLift: .7,
  ),
  Archetype(
    label: 'Dùng thử vài ngày',
    about: 'Cài thử, dùng vài buổi rồi bỏ.',
    activeDays: .7,
    trend: .0,
    sessionsPerDay: 1.0,
    minutes: [25],
    hour: 20.0,
    scheduled: .3,
    punctual: .4,
    leavesPerSession: 1.2,
    awayMedianSec: 260,
    studyChoice: .4,
    reelChoice: .3,
    completes: .45,
    pausesPerSession: .4,
    pauseMedianSec: 300,
    answers: .5,
    motivation: 2.2,
    clipLift: 1.2,
    dropAfterDays: 6,
  ),
  Archetype(
    label: 'Học sinh lớp 12',
    about: 'Học buổi chiều sau giờ học thêm, cuối tuần học nhiều hơn.',
    activeDays: .7,
    trend: .05,
    sessionsPerDay: 1.5,
    minutes: [25, 45],
    hour: 17.0,
    scheduled: .6,
    punctual: .55,
    leavesPerSession: 1.0,
    awayMedianSec: 160,
    studyChoice: .55,
    reelChoice: .3,
    completes: .62,
    pausesPerSession: .6,
    pauseMedianSec: 280,
    answers: .7,
    motivation: 2.5,
    clipLift: 1.5,
    weekendFactor: 1.4,
    examBoost: 1.2,
  ),
];

const List<String> aliases = [
  'An',
  'Bảo',
  'Chi',
  'Duy',
  'Giang',
  'Hà',
  'Hải',
  'Hân',
  'Hiếu',
  'Hoà',
  'Huy',
  'Khánh',
  'Khoa',
  'Linh',
  'Long',
  'Mai',
  'Minh',
  'My',
  'Nam',
  'Ngân',
  'Nghĩa',
  'Ngọc',
  'Nhi',
  'Phát',
  'Phúc',
  'Quân',
  'Quỳnh',
  'Sơn',
  'Tâm',
  'Thảo',
  'Thịnh',
  'Thu',
  'Trâm',
  'Trung',
  'Tú',
  'Uyên',
  'Vy',
  'Yến',
  'Đạt',
  'Đức',
];

const List<String> levels = [
  'THPT lớp 11',
  'THPT lớp 12',
  'ĐH năm 1',
  'ĐH năm 2',
  'ĐH năm 3',
  'ĐH năm 4',
];

class Sim {
  Sim(this.random);

  final Random random;

  double unit() => random.nextDouble();

  /// Normal draw (Box–Muller).
  double normal(double mean, double sd) {
    final u = 1 - unit();
    final v = unit();
    return mean + sd * sqrt(-2 * log(u)) * cos(2 * pi * v);
  }

  /// A positive length around [median], with a long tail.
  double logNormal(double median, double spread) => median * exp(normal(0, spread));

  int poisson(double lambda) {
    final limit = exp(-lambda);
    var k = 0;
    var p = 1.0;
    do {
      k++;
      p *= unit();
    } while (p > limit);
    return k - 1;
  }

  double jitter(double value, double sd, {double low = 0, double high = 1}) =>
      normal(value, sd).clamp(low, high).toDouble();

  T pick<T>(List<T> items) => items[random.nextInt(items.length)];
}

String code(Random random) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return 'P-${List.generate(4, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
}

EvalExport simulate(Sim s, Archetype a, String participant, String alias, DateTime until) {
  // This student's own version of the archetype.
  final active = s.jitter(a.activeDays, .1, low: .15, high: .98);
  final perDay = s.jitter(a.sessionsPerDay, .25, low: 1, high: 3);
  final hour = s.normal(a.hour, .8);
  final punctual = s.jitter(a.punctual, .12);
  final leaves = s.jitter(a.leavesPerSession, .25, low: 0, high: 4);
  final awayMedian = s.logNormal(a.awayMedianSec, .3);
  final study = s.jitter(a.studyChoice, .1);
  final reel = s.jitter(a.reelChoice, .1, high: 1 - study);
  final completes = s.jitter(a.completes, .1, low: .1, high: .98);
  final pauses = s.jitter(a.pausesPerSession, .2, low: 0, high: 3);
  final pauseMedian = s.logNormal(a.pauseMedianSec, .25);
  final answers = s.jitter(a.answers, .15);
  final motivation = s.jitter(a.motivation, .4, low: 1, high: 5);
  final lift = s.normal(a.clipLift, .35);
  final scheduled = s.unit() < a.scheduled;
  final minutes = [...a.minutes]..shuffle(s.random);
  final dropAfter = a.dropAfterDays == null ? null : a.dropAfterDays! + s.random.nextInt(4);

  // Joined between 2 and 4 weeks before the export.
  final joinedDay = until.subtract(Duration(days: 12 + s.random.nextInt(18)));
  final joinedAt = DateTime(
    joinedDay.year,
    joinedDay.month,
    joinedDay.day,
    9 + s.random.nextInt(10),
  );
  final exportedAt = DateTime(until.year, until.month, until.day, 21, s.random.nextInt(60));

  // A scheduled student keeps one or two fixed study times.
  final slotTimes = <(String, int, int, bool)>[
    if (scheduled) ('h1', hour.round().clamp(5, 23), s.pick([0, 0, 30]), s.unit() < .5),
    if (scheduled && s.unit() < .35)
      ('h2', (hour + 2 + s.random.nextInt(3)).round().clamp(6, 23), s.pick([0, 30]), true),
  ];

  final sessions = <EvalSession>[];
  final away = <EvalAway>[];
  final pauseList = <EvalPause>[];
  final ratings = <EvalRating>[];
  final slots = <EvalSlot>[];
  final examFrom = DateTime(2026, 12, 9);

  var day = DateTime(joinedAt.year, joinedAt.month, joinedAt.day);
  var dayIndex = 0;
  while (!day.isAfter(exportedAt)) {
    final weekend = day.weekday >= DateTime.saturday;
    // Due slots (weekdays only for some), counted whether or not the student studies.
    final todaySlots = <DateTime>[
      for (final (_, h, m, weekdaysOnly) in slotTimes)
        if (!(weekdaysOnly && weekend)) DateTime(day.year, day.month, day.day, h, m),
    ];
    for (var i = 0; i < todaySlots.length; i++) {
      final at = todaySlots[i];
      if (!at.isBefore(joinedAt) && at.isBefore(exportedAt)) {
        slots.add(EvalSlot(at: at, habit: slotTimes[i].$1));
      }
    }

    final dropped = dropAfter != null && dayIndex > dropAfter;
    var chance = active + a.trend * (dayIndex / 7);
    if (weekend) chance *= a.weekendFactor;
    if (!day.isBefore(examFrom)) chance *= a.examBoost;
    if (!dropped && s.unit() < chance.clamp(.03, .97)) {
      final count = max(1, s.poisson(perDay - .6) + 1).clamp(1, 4);
      var start = todaySlots.isNotEmpty && s.unit() < punctual
          ? todaySlots.first.add(Duration(minutes: s.random.nextInt(14) - 4))
          : DateTime(
              day.year,
              day.month,
              day.day,
            ).add(Duration(minutes: (s.normal(hour, 1.2).clamp(5.5, 23.6) * 60).round()));
      for (var n = 0; n < count; n++) {
        if (!start.isAfter(joinedAt) || start.isAfter(exportedAt)) break;
        final planned = s.unit() < .7 ? minutes.first : s.pick(minutes);
        // Tired late at night: a little less likely to finish.
        final late = start.hour >= 23 || start.hour < 5 ? .1 : 0;
        final done = s.unit() < completes - late;
        final focused = done
            ? planned * 60 - s.random.nextInt(3)
            : (planned * 60 * s.jitter(.55, .2, low: .1, high: .93)).round();
        sessions.add(EvalSession(start: start, plannedMinutes: planned, focusedSeconds: focused));

        final end = start.add(Duration(seconds: focused));
        for (var k = s.poisson(leaves); k > 0; k--) {
          final at = start.add(Duration(seconds: s.random.nextInt(max(60, focused))));
          // Some absences are a quick look at something else (within the grace period).
          final quick = s.unit() < .3;
          final seconds = quick
              ? 3 + s.random.nextInt(17)
              : s.logNormal(awayMedian, .8).round().clamp(21, 3 * 3600);
          final prompted = seconds > 20;
          String? action;
          if (prompted) {
            final r = s.unit();
            action = r < study
                ? 'study'
                : r < study + reel
                ? 'reel'
                : null;
          }
          away.add(EvalAway(at: at, seconds: seconds, prompted: prompted, action: action));
          if (action == 'reel') {
            // The evaluation question around the clip.
            final before = s.unit() < answers ? s.normal(motivation, .7).round().clamp(1, 5) : null;
            final after = before != null && s.unit() < answers + .1
                ? (before + s.normal(lift, .8)).round().clamp(1, 5)
                : null;
            if (before != null || after != null) {
              ratings.add(
                EvalRating(
                  at: at.add(Duration(seconds: seconds)),
                  before: before,
                  after: after,
                ),
              );
            }
          }
        }
        for (var k = s.poisson(pauses); k > 0; k--) {
          final at = start.add(Duration(seconds: s.random.nextInt(max(60, focused))));
          pauseList.add(
            EvalPause(at: at, seconds: s.logNormal(pauseMedian, .55).round().clamp(15, 3600)),
          );
        }
        // The next session, after a break.
        start = end.add(Duration(minutes: 10 + s.random.nextInt(80)));
        if (start.day != day.day) break;
      }
    }
    day = DateTime(day.year, day.month, day.day + 1);
    dayIndex++;
  }

  int byTime(dynamic x, dynamic y) => (x.at as DateTime).compareTo(y.at as DateTime);
  return EvalExport(
    participant: participant,
    source: 'sim',
    joinedAt: joinedAt,
    exportedAt: exportedAt,
    persona: {
      'alias': alias,
      'level': s.pick(a.label == 'Học sinh lớp 12' ? ['THPT lớp 12'] : levels),
      'archetype': a.label,
      'about': a.about,
      'scheduled': scheduled,
    },
    sessions: sessions..sort((x, y) => x.start.compareTo(y.start)),
    away: away..sort(byTime),
    pauses: pauseList..sort(byTime),
    ratings: ratings..sort(byTime),
    slots: slots..sort(byTime),
  );
}

void main(List<String> args) {
  String option(String name, String fallback) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
  }

  final count = int.parse(option('users', '37'));
  final seed = int.parse(option('seed', '2026'));
  final until = DateTime.parse(option('until', '2026-12-20'));
  final out = Directory(option('out', 'eval/exports/sim'));
  if (out.existsSync()) {
    for (final f in out.listSync().whereType<File>()) {
      if (f.path.endsWith('.json')) f.deleteSync();
    }
  }
  out.createSync(recursive: true);

  final s = Sim(Random(seed));
  final names = [...aliases]..shuffle(s.random);
  final used = <String>{};
  for (var i = 0; i < count; i++) {
    // Every archetype at least three times, the rest at random.
    final a = i < archetypes.length * 3 ? archetypes[i % archetypes.length] : s.pick(archetypes);
    var id = code(s.random);
    while (!used.add(id)) {
      id = code(s.random);
    }
    final export = simulate(s, a, id, names[i % names.length], until);
    File('${out.path}/disgret-eval-$id.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(export.toJson()));
  }
  stdout.writeln('Wrote $count simulated participants to ${out.path}');
}
