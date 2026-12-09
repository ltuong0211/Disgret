// 1.3 Bộ đề xuất reel theo luật cố định, không dùng AI.
// Toàn bộ là hàm thuần: cùng dữ liệu vào luôn cho cùng kết quả, nên dễ giải thích và dễ test.
import 'dart:math';

import '../data/daily_mood.dart';
import '../data/models/event.dart';
import '../data/models/motivation_type.dart';
import '../data/models/reel.dart';
import '../data/models/reel_labels.dart';
import '../data/models/reel_preferences.dart';
import '../data/models/user_profile.dart';

class ReelRecommender {
  const ReelRecommender(this.reels);

  /// At most this many reels per opening of the motivation step (before a session).
  static const int maxResults = 3;

  /// Playlist length per context (spec 002 FR-002): up to 3 before a session, 1 after a
  /// distraction.
  static int limitFor(String context) => context == ReelContext.distracted ? 1 : maxResults;

  /// Reel xem trong khoảng thời gian này được coi là "mới xem".
  static const Duration recentWindow = Duration(hours: 24);

  final List<Reel> reels;

  /// Score weights (spec 015, quiz-and-tags-design.md §5.3). The reason stays the largest weight.
  static const int reasonPoints = 3;
  static const int themePoints = 2;
  static const int tonePoints = 2;
  static const int messengerPoints = 1;
  static const int goalPoints = 1;
  static const int contextThemePoints = 2;
  static const int freshPoints = 1;
  static const int lastWatchedPenalty = 3;

  /// Spec 025: a clip on a topic chosen in q12, or with the energy chosen in q13.
  static const int topicPoints = 2;
  static const int energyPoints = 2;

  /// Spec 025: a loud clip for someone who asked for calm ones (or the reverse).
  static const int energyMismatchPenalty = 2;

  /// Spec 025 shuffle: a clip among the last [repeatViews] watched, or watched within
  /// [repeatWindow], is not shown again while other clips are left.
  static const int repeatViews = 40;
  static const Duration repeatWindow = Duration(hours: 72);

  /// Spec 025 shuffle: the draw is among the best [drawPool] clips, each weighted by
  /// exp(score / [drawTemperature]); a clip by the same creator or on the same topic as one
  /// already in the dose has its weight multiplied by [sameSourceFactor].
  static const int drawPool = 24;
  static const double drawTemperature = 2;
  static const double sameSourceFactor = 0.25;

  /// Spec 026: on a Rất tệ / Tệ morning, intense clips lose this many points and clips with a
  /// sad or loud flag are not shown.
  static const int lowMoodIntensePenalty = 4;
  static const Set<ReelFlag> lowMoodFlags = {ReelFlag.sad, ReelFlag.loud};

  /// At most this many reason or theme matches count.
  static const int maxMatches = 2;

  /// §5.4: a reel of a new format may take the next slot if it is at most this far behind.
  static const int varietyMargin = 2;

  /// Themes that bring a user back after a distraction (§5.3 context bonus).
  static const Set<ReelTheme> distractedThemes = {ReelTheme.digitalDetox, ReelTheme.startSmall};

  /// §5.2: a reel with a flag or language the user never wants to see is never shown.
  static bool isAvoided(Reel reel, ReelPreferences preferences) =>
      reel.flags.any(preferences.avoidFlags.contains) ||
      preferences.avoidLanguages.contains(reel.language);

  /// Spec 025: + for the energy the user asked for, − for the opposite end (calm ↔ intense).
  static int energyScore(ReelEnergy reel, ReelEnergy wanted) {
    if (reel == ReelEnergy.unknown || wanted == ReelEnergy.unknown) return 0;
    if (reel == wanted) return energyPoints;
    final opposite = {reel, wanted}.containsAll({ReelEnergy.calm, ReelEnergy.intense});
    return opposite ? -energyMismatchPenalty : 0;
  }

  /// §5.3. Every part is a whole number so the result can be explained ("vì bạn chọn …").
  static int score(
    Reel reel, {
    required List<MotivationType> motivationTypes,
    required Set<String> recentlyWatchedIds,
    required String? lastWatchedId,
    ReelPreferences preferences = ReelPreferences.none,
    String context = ReelContext.start,
  }) {
    final reasons = reel.tags.where(motivationTypes.contains).length;
    final themes = reel.themes.where(preferences.themes.contains).length;
    var points = reasonPoints * min<int>(reasons, maxMatches);
    points += themePoints * min<int>(themes, maxMatches);
    points += preferences.formatBonus(reel.format);
    if (reel.tone != VideoTone.unknown && reel.tone == preferences.tone) points += tonePoints;
    if (preferences.messengers.contains(reel.messenger)) points += messengerPoints;
    if (preferences.goal != null && reel.goals.contains(preferences.goal)) points += goalPoints;
    if (context == ReelContext.distracted && reel.themes.any(distractedThemes.contains)) {
      points += contextThemePoints;
    }
    if (preferences.topics.contains(reel.topic)) points += topicPoints;
    points += energyScore(reel.energy, preferences.energy);
    if (!recentlyWatchedIds.contains(reel.id)) points += freshPoints;
    if (reel.id == lastWatchedId) points -= lastWatchedPenalty;
    return points;
  }

  /// Lọc theo ngữ cảnh rồi lấy các reel điểm cao nhất. Tag chỉ cộng điểm chứ không dùng để lọc,
  /// nên dù không reel nào trùng tag vẫn có reel phù hợp ngữ cảnh để xem.
  /// Điểm bằng nhau thì giữ thứ tự trong reels.json.
  /// Reel ghim cho ngữ cảnh này (trường pinFirst) luôn đứng đầu, bỏ qua điểm và luật
  /// "vừa xem gần nhất"; các chỗ còn lại vẫn xếp theo điểm.
  /// Spec 015: reels the user avoids are dropped first (pinned ones too), and the next slots
  /// prefer a format not shown yet (§5.4).
  /// Returns at most [limit] reels, by default [limitFor] the context.
  ///
  /// Spec 025: with a [random], the dose is shuffled instead of always the top scores: clips seen
  /// lately are left out ([repeatViews], [repeatWindow]), a pinned clip leads at most once per
  /// [recentWindow], and each slot is drawn from the best clips weighted by score, so better fits
  /// come more often but every opening brings new clips.
  List<Reel> recommend(
    UserProfile? profile,
    String context,
    List<Event> history, {
    DateTime? now,
    int? limit,
    Random? random,
    DailyMood? mood,
  }) {
    final currentTime = now ?? DateTime.now();
    final watched = history
        .where(
          (event) =>
              event.type == EventType.reelWatched && event.meta[ReelWatchMeta.reelId] is String,
        )
        .toList();

    final recentlyWatchedIds = {
      for (final event in watched)
        if (currentTime.difference(event.time) < recentWindow) _reelIdOf(event),
    };
    final lastWatchedId = _lastWatchedId(watched);

    final motivationTypes = profile?.motivationTypes ?? const <MotivationType>[];
    final preferences = profile?.preferences ?? ReelPreferences.none;
    final lowMood = mood?.isLow ?? false;
    final allowed = reels
        .where((reel) => !isAvoided(reel, preferences))
        .where((reel) => !lowMood || !reel.flags.any(lowMoodFlags.contains))
        .toList();
    int moodPoints(Reel reel) =>
        lowMood && reel.energy == ReelEnergy.intense ? -lowMoodIntensePenalty : 0;
    if (random != null) {
      return _shuffled(
        allowed,
        context: context,
        watched: watched,
        now: currentTime,
        count: limit ?? limitFor(context),
        random: random,
        scoreOf: (reel) =>
            score(
              reel,
              motivationTypes: motivationTypes,
              recentlyWatchedIds: recentlyWatchedIds,
              lastWatchedId: lastWatchedId,
              preferences: preferences,
              context: context,
            ) +
            moodPoints(reel),
      );
    }
    final pinned = allowed.where((reel) => reel.pinFirst.contains(context)).toList();
    final candidates = allowed
        .where((reel) => reel.context.contains(context) && !pinned.contains(reel))
        .toList();
    final points = {
      for (final reel in candidates)
        reel.id:
            moodPoints(reel) +
            score(
              reel,
              motivationTypes: motivationTypes,
              recentlyWatchedIds: recentlyWatchedIds,
              lastWatchedId: lastWatchedId,
              preferences: preferences,
              context: context,
            ),
    };

    final ranked = [...candidates]
      ..sort((a, b) {
        final byPoints = points[b.id]!.compareTo(points[a.id]!);
        // Hàm sort của Dart không đảm bảo giữ thứ tự cũ khi bằng điểm nên phải so thêm vị trí.
        return byPoints != 0 ? byPoints : candidates.indexOf(a).compareTo(candidates.indexOf(b));
      });

    final count = limit ?? limitFor(context);
    final playlist = [...pinned.take(count)];
    while (playlist.length < count && ranked.isNotEmpty) {
      final best = ranked.first;
      final shownFormats = {
        for (final reel in playlist)
          if (reel.format != VideoFormat.other) reel.format,
      };
      final fresh = ranked.where((reel) => !shownFormats.contains(reel.format)).firstOrNull;
      final next = fresh != null && points[fresh.id]! >= points[best.id]! - varietyMargin
          ? fresh
          : best;
      playlist.add(next);
      ranked.remove(next);
    }
    return playlist;
  }

  List<Reel> _shuffled(
    List<Reel> allowed, {
    required String context,
    required List<Event> watched,
    required DateTime now,
    required int count,
    required Random random,
    required int Function(Reel reel) scoreOf,
  }) {
    // Newest first.
    final views = [...watched]..sort((a, b) => b.time.compareTo(a.time));
    final lastSeen = <String, DateTime>{};
    for (final event in views) {
      lastSeen.putIfAbsent(_reelIdOf(event), () => event.time);
    }
    final blocked = {
      for (final event in views.take(repeatViews)) _reelIdOf(event),
      for (final event in views)
        if (now.difference(event.time) < repeatWindow) _reelIdOf(event),
    };

    final playlist = <Reel>[];
    for (final reel in allowed) {
      if (playlist.length >= count) break;
      final seen = lastSeen[reel.id];
      final seenLately = seen != null && now.difference(seen) < recentWindow;
      if (reel.pinFirst.contains(context) && !seenLately) playlist.add(reel);
    }

    final candidates = allowed
        .where((reel) => reel.context.contains(context) && !playlist.contains(reel))
        .toList();
    var pool = candidates.where((reel) => !blocked.contains(reel.id)).toList();
    if (pool.length < count - playlist.length) {
      // Everything was seen lately: take back the clips seen longest ago.
      final byOldest = candidates.where((reel) => !pool.contains(reel)).toList()
        ..sort((a, b) => lastSeen[a.id]!.compareTo(lastSeen[b.id]!));
      pool = [...pool, ...byOldest.take(count - playlist.length - pool.length)];
    }

    final points = {for (final reel in pool) reel.id: scoreOf(reel)};
    pool.sort((a, b) => points[b.id]!.compareTo(points[a.id]!));
    final draw = pool.take(drawPool).toList();
    while (playlist.length < count && draw.isNotEmpty) {
      final weights = [for (final reel in draw) _weight(reel, points[reel.id]!, playlist)];
      final total = weights.fold<double>(0, (sum, weight) => sum + weight);
      var ticket = random.nextDouble() * total;
      var index = 0;
      while (index < draw.length - 1 && ticket >= weights[index]) {
        ticket -= weights[index];
        index++;
      }
      playlist.add(draw.removeAt(index));
    }
    return playlist;
  }

  static double _weight(Reel reel, int points, List<Reel> playlist) {
    var weight = exp(points / drawTemperature);
    final sameSource = playlist.any(
      (other) =>
          (reel.author.isNotEmpty && other.author == reel.author) ||
          (reel.topic != ReelTopic.none && other.topic == reel.topic),
    );
    if (sameSource) weight *= sameSourceFactor;
    return weight;
  }

  String _reelIdOf(Event event) => event.meta[ReelWatchMeta.reelId] as String;

  String? _lastWatchedId(List<Event> watched) {
    if (watched.isEmpty) return null;
    final latest = watched.reduce((a, b) => a.time.isAfter(b.time) ? a : b);
    return _reelIdOf(latest);
  }
}
