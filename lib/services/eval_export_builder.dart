// 8.3 "Tải file đánh giá" (spec 039, ADR-0027): turns this browser's local records into the
// anonymised evaluation file. Only what the rules of `eval_metrics.dart` read leaves the device,
// and only when the student downloads it: times, minutes, choices and 1–5 answers. Never a name,
// email, habit name, note, account id or anything typed.
import '../data/eval_metrics.dart';
import '../data/habit_schedule.dart';
import '../data/models/event.dart';
import '../data/models/habit.dart';
import '../data/models/session.dart';
import '../web/data/web_away_log.dart';

class EvalExportBuilder {
  EvalExportBuilder._();

  static EvalExport build({
    required String participant,
    required DateTime joinedAt,
    required DateTime now,
    required List<Session> sessions,
    required List<Event> events,
    required List<Habit> habits,
  }) {
    bool inWindow(DateTime t) => !t.isBefore(joinedAt) && !t.isAfter(now);

    // Habits become h1, h2… in a fixed order, so the file never holds their names.
    final ordered = [...habits]..sort((a, b) => a.id.compareTo(b.id));
    final keys = {for (var i = 0; i < ordered.length; i++) ordered[i].id: 'h${i + 1}'};

    final saved = sessions.where((s) => inWindow(s.start)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final savedIds = {for (final s in saved) s.id};

    final away = <EvalAway>[];
    final pauses = <EvalPause>[];
    final answers = <String, Map<String, int>>{};
    final answerTimes = <String, DateTime>{};
    for (final event in events) {
      if (!inWindow(event.time)) continue;
      switch (event.type) {
        case EventType.tabAway:
          final entry = AwayEntry.of(event);
          // Only absences of saved sessions, as the web's own statistics.
          if (entry == null || !savedIds.contains(entry.sessionId)) continue;
          away.add(
            EvalAway(
              at: entry.leftAt,
              seconds: entry.seconds,
              prompted: entry.level != null,
              action: entry.action?.name,
            ),
          );
        case EventType.focusPaused:
          final seconds = event.meta[FocusPausedMeta.seconds];
          if (seconds is int) pauses.add(EvalPause(at: event.time, seconds: seconds));
        case EventType.motivationRating:
          final pair = event.meta[MotivationRatingMeta.pair];
          final phase = event.meta[MotivationRatingMeta.phase];
          final score = event.meta[MotivationRatingMeta.score];
          if (pair is! String || phase is! String || score is! int) continue;
          (answers[pair] ??= {})[phase] = score.clamp(1, 5);
          answerTimes[pair] ??= event.time;
        default:
          break;
      }
    }

    // Scheduled study times of habits with a start time, on the days they were due.
    final slots = <EvalSlot>[];
    for (
      var day = DateTime(joinedAt.year, joinedAt.month, joinedAt.day);
      !day.isAfter(now);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      for (final habit in ordered) {
        if (!habit.hasStartTime || !HabitSchedule.isDueOn(habit, day)) continue;
        final parts = habit.reminderTime.split(':');
        final hour = int.tryParse(parts.first);
        final minute = parts.length > 1 ? int.tryParse(parts[1]) : 0;
        if (hour == null || minute == null) continue;
        final at = DateTime(day.year, day.month, day.day, hour, minute);
        if (inWindow(at)) slots.add(EvalSlot(at: at, habit: keys[habit.id]!));
      }
    }

    return EvalExport(
      participant: participant,
      joinedAt: joinedAt,
      exportedAt: now,
      sessions: [
        for (final s in saved)
          EvalSession(
            start: s.start,
            plannedMinutes: s.plannedMinutes,
            focusedSeconds: s.focusedSeconds,
            habit: keys[s.habitId] ?? '',
          ),
      ],
      away: away..sort((a, b) => a.at.compareTo(b.at)),
      pauses: pauses..sort((a, b) => a.at.compareTo(b.at)),
      ratings: [
        for (final entry in answers.entries)
          EvalRating(
            at: answerTimes[entry.key]!,
            before: entry.value['before'],
            after: entry.value['after'],
          ),
      ]..sort((a, b) => a.at.compareTo(b.at)),
      slots: slots,
    );
  }
}
