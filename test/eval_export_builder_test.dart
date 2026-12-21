// Spec 039: the evaluation file holds only what the rules read, from the day the student joined.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/eval_metrics.dart';
import 'package:focus_app/data/models/event.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/services/eval_export_builder.dart';

void main() {
  final joined = DateTime(2026, 12, 1, 8);
  final now = DateTime(2026, 12, 3, 23);

  Session session(String id, DateTime start, {String note = ''}) => Session(
    id: id,
    habitId: 'secret-habit',
    start: start,
    end: start.add(const Duration(minutes: 25)),
    plannedMinutes: 25,
    focusedSeconds: 1500,
    distractionCount: 0,
    note: note,
  );

  Event event(String id, EventType type, DateTime time, Map<String, dynamic> meta) =>
      Event(id: id, type: type, time: time, meta: meta);

  test('anonymous, from joining on, with paired answers and due slots', () {
    final habit = Habit(
      id: 'secret-habit',
      goalId: 'g',
      name: 'Ôn Giải tích',
      minMinutesPerDay: 25,
      reminderTime: '20:00',
      hasStartTime: true,
    );
    final export = EvalExportBuilder.build(
      participant: 'P-ABCD',
      joinedAt: joined,
      now: now,
      habits: [habit],
      sessions: [
        session('old', DateTime(2026, 11, 20, 20)),
        session('s1', DateTime(2026, 12, 1, 20, 4), note: 'riêng tư'),
      ],
      events: [
        event('a1', EventType.tabAway, DateTime(2026, 12, 1, 20, 10), {
          TabAwayMeta.sessionId: 's1',
          TabAwayMeta.seconds: 90,
          TabAwayMeta.level: 'annoyed',
          TabAwayMeta.action: 'study',
        }),
        event('a2', EventType.tabAway, DateTime(2026, 12, 1, 20, 12), {
          TabAwayMeta.sessionId: 'unsaved',
          TabAwayMeta.seconds: 40,
        }),
        event('p1', EventType.focusPaused, DateTime(2026, 12, 1, 20, 15), {
          FocusPausedMeta.sessionId: 's1',
          FocusPausedMeta.seconds: 120,
        }),
        event('r-before', EventType.motivationRating, DateTime(2026, 12, 1, 20, 11), {
          MotivationRatingMeta.pair: 'r',
          MotivationRatingMeta.phase: 'before',
          MotivationRatingMeta.score: 2,
        }),
        event('r-after', EventType.motivationRating, DateTime(2026, 12, 1, 20, 12), {
          MotivationRatingMeta.pair: 'r',
          MotivationRatingMeta.phase: 'after',
          MotivationRatingMeta.score: 4,
        }),
      ],
    );

    expect(export.sessions.single.habit, 'h1');
    expect(export.away.single.prompted, isTrue);
    expect(export.away.single.action, 'study');
    expect(export.pauses.single.seconds, 120);
    expect(export.ratings.single.before, 2);
    expect(export.ratings.single.after, 4);
    expect(export.slots.map((s) => s.at.day), [1, 2, 3]);

    final text = export.toJson().toString();
    for (final secret in ['Ôn Giải tích', 'secret-habit', 'riêng tư']) {
      expect(text, isNot(contains(secret)));
    }
    final metrics = EvalMetrics.of(EvalExport.fromJson(export.toJson()));
    expect(metrics.r22.n, 1, reason: 'only the slot of the day with a session');
    expect(metrics.r22.passes, isNull);
  });
}
