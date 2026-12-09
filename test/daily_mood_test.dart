// 1.5 Spec 026: morning mood on Hôm nay, kept per day, and gentler clips on a bad morning.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/daily_mood.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/models/reel_labels.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/mood_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/services/reel_recommender.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

void main() {
  final today = DateTime.now();
  final now = DateTime(today.year, today.month, today.day, 9);

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
  });

  tearDown(() async {
    await Hive.close();
  });

  group('Mood store', () {
    test('One answer per day, older days kept, unknown values read as none', () async {
      final repository = MoodRepository();
      expect(repository.moodOn(now), isNull);
      await repository.save(now, DailyMood.bad);
      await repository.save(now.subtract(const Duration(days: 1)), DailyMood.great);
      await repository.save(now, DailyMood.okay);
      expect(repository.moodOn(now), DailyMood.okay);
      expect(repository.moodOn(now.subtract(const Duration(days: 1))), DailyMood.great);
      expect(DailyMood.fromValue(9), isNull);
    });

    test('Answers older than 60 days are dropped on the next save', () async {
      final repository = MoodRepository();
      final old = now.subtract(const Duration(days: 61));
      await repository.save(old, DailyMood.good);
      await repository.save(now, DailyMood.good);
      expect(repository.moodOn(old), isNull);
    });

    test('Only Rất tệ and Tệ count as a low mood', () {
      expect(DailyMood.values.where((mood) => mood.isLow), [DailyMood.veryBad, DailyMood.bad]);
    });
  });

  group('Clips on a bad morning', () {
    const profile = UserProfile(motivationTypes: [], preferredReelLength: 30);

    List<Reel> shown(DailyMood? mood) {
      final recommender = ReelRecommender(catalogReels);
      return [
        for (var seed = 0; seed < 40; seed++)
          ...recommender.recommend(
            profile,
            ReelContext.start,
            const [],
            now: now,
            random: Random(seed),
            mood: mood,
          ),
      ];
    }

    test('No sad or loud clip, and intense clips become rare', () {
      final low = shown(DailyMood.bad);
      expect(low.where((reel) => reel.flags.any(ReelRecommender.lowMoodFlags.contains)), isEmpty);
      final intenseLow = low.where((reel) => reel.energy == ReelEnergy.intense).length;
      final intenseOkay = shown(DailyMood.good)
          .where((reel) => reel.energy == ReelEnergy.intense)
          .length;
      expect(intenseLow, lessThan(intenseOkay));
      expect(intenseLow / low.length, lessThan(0.1));
    });

    test('A good or missing answer changes nothing', () {
      final recommender = ReelRecommender(catalogReels);
      List<String> ids(DailyMood? mood) => recommender
          .recommend(profile, ReelContext.start, const [], now: now, random: Random(4), mood: mood)
          .map((reel) => reel.id)
          .toList();
      expect(ids(DailyMood.great), ids(null));
    });
  });

  group('Card on Hôm nay', () {
    testWidgets('Asks once, keeps the answer for the day, and can be changed', (tester) async {
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
      );
      await GoalRepository().save(const Goal(id: 'g1', title: 'Mục tiêu', reason: 'Lý do'));
      await HabitRepository().save(
        Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 25, startDate: now),
      );
      await pumpApp(tester, size: const Size(412, 915), clock: () => now);

      await tester.scrollUntilVisible(find.text('Sáng nay bạn thấy thế nào?'), 200);
      await tapAndSettle(tester, find.byKey(const ValueKey('mood-bad')));

      expect(MoodRepository().moodOn(now), DailyMood.bad);
      expect(find.text('Hôm nay: Tệ'), findsOneWidget);
      expect(find.text('Hôm nay Dizzy sẽ chọn clip nhẹ nhàng hơn.'), findsOneWidget);
      expect(find.text('Sáng nay bạn thấy thế nào?'), findsNothing);

      await tapAndSettle(tester, find.text('Đổi'));
      await tapAndSettle(tester, find.byKey(const ValueKey('mood-good')));
      expect(MoodRepository().moodOn(now), DailyMood.good);
      expect(find.text('Hôm nay: Tốt'), findsOneWidget);
    });
  });
}
