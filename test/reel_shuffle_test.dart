// 1.3 Spec 025: shuffled dose, anti-repeat, "Không hợp", topic and energy points.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/event.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/models/reel_labels.dart';
import 'package:focus_app/data/models/reel_preferences.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/services/reel_recommender.dart';

import 'test_helpers.dart';

final DateTime _now = DateTime(2026, 12, 9, 20);
int _eventId = 0;

Event _watched(String reelId, DateTime time) => Event(
  id: 'w${_eventId++}',
  type: EventType.reelWatched,
  time: time,
  meta: {ReelWatchMeta.reelId: reelId, ReelWatchMeta.secondsWatched: 10},
);

UserProfile _profile({QuizAnswers answers = const {}, List<String> hidden = const []}) =>
    UserProfile(
      motivationTypes: const [],
      preferredReelLength: 30,
      quizAnswers: answers,
      hiddenReelIds: hidden,
    );

/// Simulates [openings] openings of the motivation step, one every [gap], watching every clip.
List<String> _simulate({
  required int openings,
  required int seed,
  UserProfile? profile,
  Duration gap = const Duration(hours: 4),
}) {
  final recommender = ReelRecommender(catalogReels);
  final random = Random(seed);
  final history = <Event>[];
  final shown = <String>[];
  var time = _now;
  for (var i = 0; i < openings; i++) {
    final dose = recommender.recommend(
      profile ?? _profile(),
      ReelContext.start,
      history,
      now: time,
      random: random,
    );
    for (final reel in dose) {
      shown.add(reel.id);
      history.add(_watched(reel.id, time));
    }
    time = time.add(gap);
  }
  return shown;
}

void main() {
  group('Shuffled dose (spec 025)', () {
    test('Each opening brings new clips: no repeat within the last 40 views', () {
      final shown = _simulate(openings: 40, seed: 1);
      for (var i = 0; i < shown.length; i++) {
        final window = shown.sublist(max(0, i - ReelRecommender.repeatViews), i);
        expect(window.contains(shown[i]), isFalse, reason: 'view $i: ${shown[i]}');
      }
    });

    test('The first week (2 openings a day) shows only new clips', () {
      final shown = _simulate(openings: 14, seed: 7, gap: const Duration(hours: 12));
      expect(shown.toSet(), hasLength(shown.length));
    });

    test('Two openings in a row never give the same dose', () {
      final first = _simulate(openings: 1, seed: 3);
      final both = _simulate(openings: 2, seed: 3);
      expect(both.sublist(3).toSet().intersection(first.toSet()), isEmpty);
    });

    test('A dose does not repeat a creator or a topic when it can avoid it', () {
      final recommender = ReelRecommender(catalogReels);
      var mixed = 0;
      for (var seed = 0; seed < 50; seed++) {
        final dose = recommender.recommend(
          _profile(),
          ReelContext.start,
          const [],
          now: _now,
          random: Random(seed),
        );
        if (dose.map((reel) => reel.topic).toSet().length == dose.length) mixed++;
      }
      expect(mixed, greaterThan(35));
    });

    test('When every clip was seen lately, the ones seen longest ago come back', () {
      final reels = catalogReels.where((reel) => reel.id.startsWith('r')).toList();
      final history = [
        for (var i = 0; i < reels.length; i++)
          _watched(reels[i].id, _now.subtract(Duration(hours: i + 1))),
      ];
      final dose = ReelRecommender(
        reels,
      ).recommend(_profile(), ReelContext.start, history, now: _now, random: Random(1), limit: 2);
      expect(dose, hasLength(2));
      // r6 is distracted-only; among start clips the oldest are r5 and r4.
      expect(dose.map((reel) => reel.id), unorderedEquals(['r5', 'r4']));
    });

    test('A pinned clip leads at most once a day', () {
      final recommender = ReelRecommender(catalogReels);
      final fresh = recommender.recommend(
        _profile(),
        ReelContext.distracted,
        const [],
        now: _now,
        random: Random(2),
      );
      expect(fresh.single.id, 'r6');
      final again = recommender.recommend(
        _profile(),
        ReelContext.distracted,
        [_watched('r6', _now.subtract(const Duration(hours: 2)))],
        now: _now,
        random: Random(2),
      );
      expect(again.single.id, isNot('r6'));
    });
  });

  group('Answers and "Không hợp" (spec 025)', () {
    test('Hidden clips are never shown, in either mode', () {
      final hidden = [for (final reel in catalogReels.take(150)) reel.id];
      final recommender = ReelRecommender(catalogReels);
      for (var seed = 0; seed < 20; seed++) {
        final dose = recommender.recommend(
          _profile(hidden: hidden),
          ReelContext.start,
          const [],
          now: _now,
          random: Random(seed),
        );
        expect(dose.where((reel) => hidden.contains(reel.id)), isEmpty);
      }
      final fixed = recommender.recommend(_profile(hidden: hidden), ReelContext.start, const []);
      expect(fixed.where((reel) => hidden.contains(reel.id)), isEmpty);
    });

    test('Chosen topics come up far more often than in the catalogue', () {
      final profile = _profile(
        answers: const {
          'q12': ['q12.sport'],
        },
      );
      final shown = _simulate(openings: 20, seed: 5, profile: profile);
      final byId = {for (final reel in catalogReels) reel.id: reel};
      final sport = shown.where((id) => byId[id]!.topic == ReelTopic.sport).length;
      final catalogShare =
          catalogReels.where((reel) => reel.topic == ReelTopic.sport).length / catalogReels.length;
      expect(sport / shown.length, greaterThan(catalogShare * 1.5));
    });

    test('Asking for calm clips keeps intense ones rare', () {
      final profile = _profile(
        answers: const {
          'q13': ['q13.calm'],
        },
      );
      final shown = _simulate(openings: 20, seed: 9, profile: profile);
      final byId = {for (final reel in catalogReels) reel.id: reel};
      final intense = shown.where((id) => byId[id]!.energy == ReelEnergy.intense).length;
      expect(intense / shown.length, lessThan(0.15));
    });

    test('Energy points: match +2, calm and intense are opposite −2, else 0', () {
      expect(ReelRecommender.energyScore(ReelEnergy.calm, ReelEnergy.calm), 2);
      expect(ReelRecommender.energyScore(ReelEnergy.intense, ReelEnergy.calm), -2);
      expect(ReelRecommender.energyScore(ReelEnergy.warm, ReelEnergy.calm), 0);
      expect(ReelRecommender.energyScore(ReelEnergy.intense, ReelEnergy.unknown), 0);
    });

    test('q12 and q13 answers become preferences', () {
      final preferences = ReelPreferences.fromAnswers(const {
        'q12': ['q12.study', 'q12.anime'],
        'q13': ['q13.intense'],
      });
      expect(preferences.topics, {ReelTopic.study, ReelTopic.anime});
      expect(preferences.energy, ReelEnergy.intense);
    });

    test('Profiles from before spec 025 read with no hidden clips; the list round-trips', () {
      final old = UserProfile.fromMap({'motivationTypes': <String>[], 'preferredReelLength': 30});
      expect(old.hiddenReelIds, isEmpty);
      final saved = UserProfile.fromMap(_profile(hidden: ['k007']).toMap());
      expect(saved.hiddenReelIds, ['k007']);
    });
  });
}
