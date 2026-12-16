// Thư viện clip và thuật toán gợi ý.
//
// Mỗi clip có bộ nhãn (motive, theme, sport, format, energy, need, lang, độ dài, moment, flags).
// Câu trả lời mở đầu tạo ra cùng bộ nhãn cho người dùng, tâm trạng buổi sáng chỉnh lại trong ngày,
// hành vi khi xem (xem hết, thả tim, vào Focus, lướt qua) chỉnh dần theo thời gian.
//
// Mỗi lần cần clip:
// 1. Lọc cứng: ngôn ngữ, độ dài, "Không muốn thấy", tâm trạng thấp bỏ heavy_sad và loud.
// 2. Túi xáo trộn: clip đủ điều kiện vào túi, xem rồi rút khỏi túi, còn dưới 25% thì đổ đầy lại.
// 3. Chặn lặp: bỏ 40 clip vừa xem (thư viện nhỏ thì 60% thư viện) và mọi clip xem trong 72 giờ.
// 4. Tính điểm, lấy 24 clip điểm cao nhất.
// 5. Bốc thăm có trọng số e^(điểm/2): clip hợp hơn hay ra hơn nhưng mỗi lần một clip khác.
// 6. Trong cùng một lượt 3 clips, trùng tác giả hoặc chủ đề thì trọng số ×0,25.
//    Clip đã thả tim được ghim lên đầu tối đa 1 lần mỗi ngày.
// 7. Lời nhắc lấy 1 clip ≤45 giây, cùng túi nên không trùng clip của phiên Focus.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../data/models.dart';

class ClipItem {
  ClipItem.fromJson(Map<String, Object?> j)
    : id = j['id'] as String,
      file = j['file'] as String,
      title = j['title'] as String,
      author = j['author'] as String,
      theme = j['theme'] as String,
      sport = j['sport'] as String?,
      motive = (j['motive'] as List).cast<String>(),
      format = j['format'] as String,
      energy = j['energy'] as String,
      need = j['need'] as String,
      lang = j['lang'] as String,
      sec = j['sec'] as int,
      moment = (j['moment'] as List).cast<String>(),
      flags = (j['flags'] as List).cast<String>();

  /// Clip đọc từ database, nơi ô null và danh sách rỗng bị bỏ hẳn. null khi thiếu thông tin cần để chọn và phát.
  static ClipItem? tryParse(Object? v) {
    if (v is! Map) return null;
    const text = ['id', 'file', 'title', 'theme', 'format', 'energy', 'need', 'lang'];
    if (text.any((k) => v[k] is! String || (v[k] as String).isEmpty)) return null;
    if (!const {'calm', 'warm', 'intense'}.contains(v['energy'])) return null;
    final sec = v['sec'];
    if (sec is! num || sec <= 0) return null;
    List<String> list(String k) => [...(v[k] is List ? v[k] as List : const []).whereType<String>()];
    return ClipItem.fromJson({
      for (final k in text) k: v[k],
      'author': v['author'] is String ? v['author'] : '—',
      'sport': v['sport'] is String ? v['sport'] : null,
      'sec': sec.round(),
      'motive': list('motive'),
      'moment': list('moment'),
      'flags': list('flags'),
    });
  }

  final String id, file, title, author, theme, format, energy, need, lang;
  final String? sport;
  final List<String> motive, moment, flags;
  final int sec;
}

class ClipLibrary {
  ClipLibrary(this.clips, {this.base = 'https://disgret-video.web.app/', this.version = ''}) : byId = {for (final c in clips) c.id: c};
  final List<ClipItem> clips;

  /// Địa chỉ kho video. Video không nằm trong app.
  final String base, version;
  final Map<String, ClipItem> byId;

  String urlOf(ClipItem c) => '$base${c.file}';

  /// Danh mục lấy từ database. null khi không dùng được, lúc đó app giữ danh mục đang có.
  static ClipLibrary? fromCatalog(Object? j) {
    if (j is! Map || j['clips'] is! Map) return null;
    final base = j['base'], version = j['version'];
    if (base is! String || !base.startsWith('https://') || version is! String) return null;
    final clips = [for (final c in (j['clips'] as Map).values) ?ClipItem.tryParse(c)];
    return clips.isEmpty ? null : ClipLibrary(clips, base: base, version: version);
  }

  /// Danh mục đóng gói sẵn, dùng cho tới khi nhận được danh mục từ database.
  static Future<ClipLibrary> load() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/clips/clips.json')) as Map<String, Object?>;
    return ClipLibrary([for (final c in raw['clips'] as List) ClipItem.fromJson(c as Map<String, Object?>)]);
  }
}

/// Trạng thái gợi ý được lưu lại: túi, lịch sử xem, trọng số học được, clip thả tim.
class ClipState {
  Set<String> bag = {};
  List<(int, String)> history = []; // (epoch ms, id)
  Map<String, double> affinity = {};
  Set<String> liked = {};
  Map<String, String> pinnedDay = {};

  Map<String, Object?> toJson() => {
    'bag': bag.toList(),
    'history': [
      for (final h in history) [h.$1, h.$2],
    ],
    'affinity': affinity,
    'liked': liked.toList(),
    'pinnedDay': pinnedDay,
  };

  static ClipState fromJson(Map<String, Object?>? j) {
    final s = ClipState();
    if (j == null) return s;
    s.bag = ((j['bag'] as List?) ?? []).cast<String>().toSet();
    s.history = [for (final h in (j['history'] as List?) ?? []) ((h as List)[0] as int, h[1] as String)];
    s.affinity = ((j['affinity'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toDouble()));
    s.liked = ((j['liked'] as List?) ?? []).cast<String>().toSet();
    s.pinnedDay = ((j['pinnedDay'] as Map?) ?? {}).cast<String, String>();
    return s;
  }
}

enum ClipCtx { focus, notif }

enum Signal { done, heart, unheart, focus, skip }

class Recommender {
  Recommender(this.lib, this.state, {Random? rng}) : rng = rng ?? Random();
  final ClipLibrary lib;
  final ClipState state;
  final Random rng;

  static const wMotive = 3.0, motiveCap = 2, wTheme = 2.0, wFormat = 2.0, wEnergy = 2.0, wNeed = 1.0, wMoment = 1.0;
  static const topK = 24, tau = 2.0, recentN = 40, recentHours = 72, refill = .25;

  Set<String> langsOf(Profile p) => switch (p.lang) {
    'vi' => {'vi', 'vi_sub'},
    'vi_en' => {'vi', 'vi_sub', 'en'},
    _ => {'vi', 'vi_sub', 'en', 'other'},
  };

  /// Nhu cầu hôm nay: tâm trạng sáng ghi đè câu trả lời Câu 11.
  String needToday(Profile p, int? mood) {
    if (mood != null && mood <= 2) return 'comfort';
    if (mood != null && mood >= 4) return 'push';
    return p.need;
  }

  double energyFit(ClipItem c, Profile p, int? mood) {
    if (mood != null && mood <= 2) return const {'calm': 1.0, 'warm': 1.0, 'intense': -2.0}[c.energy]!;
    if (p.energy == 'mood') return (mood != null && mood >= 4 && c.energy != 'calm') ? 1 : 0;
    if (c.energy == p.energy) return 1;
    return {p.energy, c.energy}.containsAll(['calm', 'intense']) ? -1 : 0;
  }

  bool allowed(ClipItem c, Profile p, int? mood, ClipCtx ctx) {
    if (!langsOf(p).contains(c.lang)) return false;
    if (c.flags.any(p.never.contains)) return false;
    if (mood != null && mood <= 2 && c.flags.any(const {'heavy_sad', 'loud'}.contains)) return false;
    if (ctx == ClipCtx.focus && c.sec > p.maxLen) return false;
    if (ctx == ClipCtx.notif && c.sec > 45) return false;
    return true;
  }

  double score(ClipItem c, Profile p, int? mood, ClipCtx ctx) {
    var s = wMotive * min(motiveCap, c.motive.where(p.motives.contains).length);
    if (p.themes.contains(c.theme)) {
      final sportMiss = c.theme == 'sport' && p.sports.isNotEmpty && !p.sports.contains(c.sport);
      s += sportMiss ? wTheme / 2 : wTheme;
    }
    if (p.formats.isNotEmpty && p.formats.contains(c.format)) s += wFormat;
    s += wEnergy * energyFit(c, p, mood);
    final need = needToday(p, mood);
    if (c.need == need || c.need == 'both') s += wNeed;
    final moment = ctx == ClipCtx.focus ? 'start' : 'distracted';
    if (c.moment.contains(moment)) s += wMoment;
    for (final k in ['theme:${c.theme}', 'format:${c.format}', 'energy:${c.energy}', 'author:${c.author}']) {
      s += state.affinity[k] ?? 0;
    }
    return s;
  }

  List<ClipItem> eligible(Profile p, int? mood, ClipCtx ctx) {
    var pool = lib.clips.where((c) => allowed(c, p, mood, ctx)).toList();
    // Thư viện quá nhỏ với bộ lọc độ dài: nới độ dài trước, không bao giờ nới "Không muốn thấy".
    if (pool.length < 12 && ctx == ClipCtx.focus) {
      final relaxed = Profile.fromJson(p.toJson())..maxLen = 999;
      pool = lib.clips.where((c) => allowed(c, relaxed, mood, ctx)).toList();
    }
    return pool;
  }

  /// Bốc [n] clip mới. [now] dùng để chặn lặp 72 giờ và ghim clip tim 1 lần mỗi ngày.
  List<ClipItem> pick(int n, Profile p, {int? mood, ClipCtx ctx = ClipCtx.focus, DateTime? now}) {
    final t = now ?? DateTime.now();
    final pool = eligible(p, mood, ctx);
    if (pool.isEmpty) return [];
    final ids = pool.map((c) => c.id).toSet();
    state.bag.retainAll(ids);
    if (state.bag.length < max(n, refill * ids.length)) state.bag.addAll(ids);

    final rn = min(recentN, (ids.length * .6).floor());
    final recent = <String>{
      for (final h in state.history.skip(max(0, state.history.length - rn))) h.$2,
      for (final h in state.history)
        if (t.millisecondsSinceEpoch - h.$1 < recentHours * 3600 * 1000) h.$2,
    };
    var cand = [
      for (final id in state.bag)
        if (!recent.contains(id)) lib.byId[id]!,
    ];
    if (cand.length < n) cand = [for (final id in state.bag) lib.byId[id]!];

    final scored = {for (final c in cand) c.id: score(c, p, mood, ctx)};
    final ranked = [...cand]..sort((a, b) => scored[b.id]!.compareTo(scored[a.id]!));
    final top = ranked.take(topK).toList();

    final out = <ClipItem>[];
    final usedAuthor = <String>{}, usedTheme = <String>{};
    void take(ClipItem c) {
      out.add(c);
      if (c.author != '—') usedAuthor.add(c.author);
      usedTheme.add(c.theme);
      top.remove(c);
    }

    final day = '${t.year}-${t.month}-${t.day}';
    if (ctx == ClipCtx.focus) {
      final liked = cand.where((c) => state.liked.contains(c.id) && state.pinnedDay[c.id] != day).toList();
      if (liked.isNotEmpty) {
        final c = liked[rng.nextInt(liked.length)];
        state.pinnedDay[c.id] = day;
        take(c);
      }
    }
    while (top.isNotEmpty && out.length < n) {
      final ws = [for (final c in top) exp(scored[c.id]! / tau) * ((usedAuthor.contains(c.author) || usedTheme.contains(c.theme)) ? .25 : 1)];
      final total = ws.fold(0.0, (a, b) => a + b);
      var r = rng.nextDouble() * total;
      var i = 0;
      while (i < ws.length - 1 && (r -= ws[i]) > 0) {
        i++;
      }
      take(top[i]);
    }
    for (final c in out) {
      state.bag.remove(c.id);
      state.history.add((t.millisecondsSinceEpoch, c.id));
    }
    if (state.history.length > 600) state.history = state.history.sublist(state.history.length - 600);
    return out;
  }

  /// Hành vi khi xem chỉnh trọng số theme, format, energy và tác giả, mỗi trọng số kẹp trong [−2, 2].
  void feedback(ClipItem c, Signal s) {
    final d = switch (s) {
      Signal.done => .2,
      Signal.heart => .6,
      Signal.unheart => -.6,
      Signal.focus => .4,
      Signal.skip => -.3,
    };
    for (final k in ['theme:${c.theme}', 'format:${c.format}', 'energy:${c.energy}', if (c.author != '—') 'author:${c.author}']) {
      state.affinity[k] = ((state.affinity[k] ?? 0) + d).clamp(-2.0, 2.0);
    }
    if (s == Signal.heart) state.liked.add(c.id);
    if (s == Signal.unheart) state.liked.remove(c.id);
  }
}
