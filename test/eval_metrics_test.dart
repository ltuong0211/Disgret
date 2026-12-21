// Spec 039: the evaluation rules R1–R4 over one participant and over a cohort.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/eval_metrics.dart';

final DateTime _joined = DateTime(2026, 12, 1);

EvalExport _export({
  List<EvalSession> sessions = const [],
  List<EvalAway> away = const [],
  List<EvalPause> pauses = const [],
  List<EvalRating> ratings = const [],
  List<EvalSlot> slots = const [],
  int days = 20,
}) => EvalExport(
  participant: 'P-TEST',
  joinedAt: _joined,
  exportedAt: _joined.add(Duration(days: days)),
  sessions: sessions,
  away: away,
  pauses: pauses,
  ratings: ratings,
  slots: slots,
);

EvalSession _session(int day, {int planned = 25, int? focused, int hour = 20, int minute = 0}) =>
    EvalSession(
      start: _joined.add(Duration(days: day, hours: hour, minutes: minute)),
      plannedMinutes: planned,
      focusedSeconds: focused ?? planned * 60,
    );

EvalAway _away(int seconds, String? action) =>
    EvalAway(at: _joined, seconds: seconds, prompted: true, action: action);

void main() {
  group('R1 Dizzy return screen', () {
    test('passes with study on at least half of the screens', () {
      final m = EvalMetrics.of(
        _export(away: [_away(60, 'study'), _away(60, 'reel'), _away(60, null), _away(60, 'study')]),
      );
      expect(m.r1.n, 4);
      expect(m.r1.rate, 0.5);
      expect(m.r1.passes, isTrue);
      expect(m.choices, {'study': 2, 'reel': 1, 'none': 1});
    });

    test('absences within the grace period are not screens', () {
      final m = EvalMetrics.of(
        _export(
          away: [
            EvalAway(at: _joined, seconds: 8),
            _away(60, 'study'),
          ],
        ),
      );
      expect(m.r1.n, 1);
      expect(m.r1.passes, isNull, reason: 'fewer than ${EvalRules.r1MinPrompts} screens');
    });
  });

  test('R2.1 averages only clips with both answers', () {
    final m = EvalMetrics.of(
      _export(
        ratings: [
          EvalRating(at: _joined, before: 2, after: 4),
          EvalRating(at: _joined, before: 3, after: 4),
          EvalRating(at: _joined, before: 1),
        ],
      ),
    );
    expect(m.r21Pairs, 2);
    expect(m.r21Before, 2.5);
    expect(m.r21After, 4);
  });

  test('R2.2 counts slots on study days, answered from 5 minutes early to 10 late', () {
    DateTime at(int day) => _joined.add(Duration(days: day, hours: 20));
    final m = EvalMetrics.of(
      _export(
        slots: [for (var d = 0; d < 4; d++) EvalSlot(at: at(d))],
        sessions: [
          _session(0, hour: 19, minute: 55), // 5 early: counts
          _session(1, hour: 20, minute: 10), // 10 late: counts
          _session(2, hour: 20, minute: 11), // too late
          // day 3: no session, so its slot is not counted
        ],
      ),
    );
    expect(m.r22.n, 3);
    expect(m.r22.rate, closeTo(2 / 3, 1e-9));
    expect(m.r22.passes, isTrue);
  });

  test('R3.1 back within 5 minutes in half of the absences', () {
    final m = EvalMetrics.of(
      _export(away: [_away(300, 'study'), _away(301, null), _away(40, null)]),
    );
    expect(m.r31.rate, closeTo(2 / 3, 1e-9));
    expect(m.r31.passes, isTrue);
  });

  test('R3.2 needs 70% of breaks back within 5 minutes', () {
    final pauses = [
      for (final s in [100, 200, 299, 400]) EvalPause(at: _joined, seconds: s),
    ];
    final m = EvalMetrics.of(_export(pauses: pauses));
    expect(m.r32.rate, 0.75);
    expect(m.r32.passes, isTrue);
    final fewer = EvalMetrics.of(_export(pauses: pauses.sublist(2)));
    expect(fewer.r32.passes, isFalse);
  });

  test('R4.1 a session short by a few seconds is still complete', () {
    final m = EvalMetrics.of(
      _export(
        sessions: [
          _session(0, focused: 25 * 60 - 3),
          _session(1, focused: 10 * 60),
          _session(2),
          _session(3, focused: 24 * 60),
          _session(4),
        ],
      ),
    );
    expect(m.r41.rate, 0.6);
    expect(m.r41.passes, isTrue);
  });

  group('R4.2', () {
    test('compares the first week with the last 7 days', () {
      final m = EvalMetrics.of(_export(sessions: [_session(1), _session(15), _session(17)]));
      expect(m.r42FirstWeek, 25);
      expect(m.r42LastWeek, 50);
      expect(m.r42.passes, isTrue);
    });

    test('does not count a participant under 14 days', () {
      final m = EvalMetrics.of(_export(days: 10, sessions: [_session(1)]));
      expect(m.r42.passes, isNull);
    });

    test('nothing in the last week fails', () {
      final m = EvalMetrics.of(_export(sessions: [_session(1)]));
      expect(m.r42.passes, isFalse);
    });
  });

  test('the cohort counts only eligible participants', () {
    final good = _export(
      sessions: [_session(1), _session(2), _session(15)],
      away: [_away(30, 'study'), _away(30, 'study')],
      ratings: [EvalRating(at: _joined, before: 2, after: 4)],
    );
    final weak = _export(
      sessions: [_session(1, focused: 60), _session(2, focused: 60), _session(3, focused: 60)],
      ratings: [EvalRating(at: _joined, before: 3, after: 3)],
    );
    final report = CohortReport.of([good, weak]);
    final r1 = report.criteria.firstWhere((c) => c.code == 'R1');
    expect(r1.eligible, 1);
    expect(r1.met, isTrue);
    final r41 = report.criteria.firstWhere((c) => c.code == 'R4.1');
    expect(r41.eligible, 2);
    expect(r41.share, 0.5);
    expect(r41.met, isTrue);
    expect(report.r21Before, 2.5);
    expect(report.r21After, 3.5);
    expect(report.r21Met, isTrue);
    expect(report.beforeHistogram, [0, 1, 1, 0, 0]);
  });

  test('a file round-trips and another schema is refused', () {
    final e = _export(
      sessions: [_session(1)],
      pauses: [EvalPause(at: _joined, seconds: 30)],
    );
    final back = EvalExport.fromJson(e.toJson());
    expect(back.sessions.single.focusedSeconds, 1500);
    expect(back.pauses.single.seconds, 30);
    expect(() => EvalExport.fromJson({'schema': 'other'}), throwsFormatException);
  });
}
