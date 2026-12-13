// Trạng thái toàn app. Lưu một file JSON trong thư mục riêng của app, ghi lại sau mỗi thay đổi.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../logic/clip_source.dart';
import '../logic/clips.dart';
import 'day.dart';
import 'models.dart';
import 'options.dart';

class ShopItem {
  const ShopItem(this.id, this.name, this.price, {this.slot = '', this.scene = false, this.sub = ''});
  final String id;
  final String name;
  final int price;

  /// Chỗ đeo: hat, eyes, neck, lure. Rỗng với cảnh quan.
  final String slot;
  final bool scene;
  final String sub;
}

const slotNames = {'hat': 'Mũ', 'eyes': 'Kính', 'neck': 'Cổ', 'lure': 'Đèn'};

const shopItems = [
  ShopItem('bow', 'Nơ hồng', 15, slot: 'hat'),
  ShopItem('sailor', 'Nón thuỷ thủ', 20, slot: 'hat'),
  ShopItem('beanie', 'Mũ len', 25, slot: 'hat'),
  ShopItem('nonla', 'Nón lá', 30, slot: 'hat'),
  ShopItem('phones', 'Tai nghe', 35, slot: 'hat'),
  ShopItem('crown', 'Vương miện san hô', 40, slot: 'hat'),
  ShopItem('grad', 'Mũ tốt nghiệp', 50, slot: 'hat'),
  ShopItem('goggles', 'Kính bơi', 20, slot: 'eyes'),
  ShopItem('round', 'Kính tròn học bá', 20, slot: 'eyes'),
  ShopItem('shades', 'Kính râm', 30, slot: 'eyes'),
  ShopItem('bowtie', 'Nơ cổ', 15, slot: 'neck'),
  ShopItem('scarf', 'Khăn len', 25, slot: 'neck'),
  ShopItem('pearl', 'Chuỗi ngọc trai', 45, slot: 'neck'),
  ShopItem('gold', 'Đèn vàng', 0, slot: 'lure'),
  ShopItem('coral', 'Đèn san hô', 25, slot: 'lure'),
  ShopItem('jade', 'Đèn ngọc bích', 25, slot: 'lure'),
  ShopItem('violet', 'Đèn tím', 25, slot: 'lure'),
  ShopItem('day', 'Biển ban ngày', 0, scene: true, sub: 'Mặc định'),
  ShopItem('night', 'Biển đêm', 30, scene: true, sub: 'Trăng, sao, ngọc trai sáng'),
  ShopItem('rain', 'Mưa rào', 30, scene: true, sub: 'Mây xám, mưa lất phất'),
  ShopItem('sunset', 'Hoàng hôn', 35, scene: true, sub: 'Mặt trời soi bóng trên sóng'),
  ShopItem('forest', 'Rừng sương', 40, scene: true, sub: 'Nền dịu cho khoảng dừng'),
  ShopItem('reef', 'Rạn san hô', 45, scene: true, sub: 'Tia nắng, san hô, bong bóng'),
  ShopItem('tet', 'Xuân về', 50, scene: true, sub: 'Cành mai vàng, đèn lồng đỏ'),
  ShopItem('aurora', 'Cực quang', 60, scene: true, sub: 'Dải sáng xanh tím trên núi băng'),
];

ShopItem? shopItem(String id) => shopItems.where((i) => i.id == id).firstOrNull;

class AppState extends ChangeNotifier {
  AppState({DateTime Function()? clock, this.persist = true}) : now = clock ?? DateTime.now;

  final DateTime Function() now;
  final bool persist;
  File? _file;
  Timer? _saveTimer;

  Profile profile = Profile();
  List<Habit> habits = [];
  Map<String, Set<String>> ticks = {}; // habitId -> dayKeys
  List<Task> tasks = [];
  List<CalEvent> events = [];
  Map<String, Mood> moods = {}; // dayKey của ngày được chấm (hôm qua)
  List<FocusLog> focusLogs = [];
  List<DateTime> pauseLog = [];
  int pearls = 0;
  Set<String> owned = {'day', 'gold'};

  /// Mỗi chỗ đeo một món: hat, eyes, neck, lure.
  Map<String, String> wear = {};
  String scene = 'day';
  Set<String> perfectPaid = {};
  String? moodPromptShownKey;
  ClipState clipState = ClipState();
  ClipLibrary? library;
  Recommender? _rec;

  Recommender get rec => _rec ??= Recommender(library!, clipState);

  // ---------- Lưu, tải ----------

  Future<void> load() async {
    if (!persist) {
      library ??= await ClipLibrary.load();
      return;
    }
    final dir = await getApplicationSupportDirectory();
    _clipCache = File('${dir.path}/clips-cache.json');
    // Mở app ngay bằng bản sao lần trước (hoặc clips.json đóng gói), rồi cập nhật từ database ở nền.
    library ??= await _cachedLibrary() ?? await ClipLibrary.load();
    unawaited(refreshLibrary());
    _file = File('${dir.path}/disgret.json');
    if (await _file!.exists()) {
      try {
        fromJson(jsonDecode(await _file!.readAsString()) as Map<String, Object?>);
      } catch (_) {
        // File hỏng: giữ bản sao để không mất dữ liệu, rồi bắt đầu lại.
        await _file!.copy('${_file!.path}.broken');
      }
    }
  }

  // ---------- Kho clip từ database ----------

  File? _clipCache;

  Future<ClipLibrary?> _cachedLibrary() async {
    final f = _clipCache;
    if (f == null || !ClipSource.instance.enabled || !await f.exists()) return null;
    try {
      final lib = ClipLibrary.fromJsonString(await f.readAsString());
      return lib.clips.isEmpty ? null : lib;
    } catch (_) {
      return null;
    }
  }

  /// Tải danh sách clip mới nhất từ Supabase, lưu bản sao trên máy. Trả về true nếu đã cập nhật.
  Future<bool> refreshLibrary() async {
    final src = ClipSource.instance;
    if (!src.enabled) return false;
    try {
      final rows = await src.fetchAllRows();
      if (rows.isEmpty) return false;
      library = ClipLibrary.fromRows(rows);
      _rec = null; // bộ gợi ý dựng lại với kho mới, giữ nguyên lịch sử xem và tim (clipState)
      await _clipCache?.writeAsString(jsonEncode({'clips': rows}));
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'profile': profile.toJson(),
    'habits': [for (final h in habits) h.toJson()],
    'ticks': ticks.map((k, v) => MapEntry(k, v.toList()..sort())),
    'tasks': [for (final t in tasks) t.toJson()],
    'events': [for (final e in events) e.toJson()],
    'moods': moods.map((k, v) => MapEntry(k, v.toJson())),
    'focusLogs': [for (final f in focusLogs) f.toJson()],
    'pauseLog': [for (final p in pauseLog) p.toIso8601String()],
    'pearls': pearls,
    'owned': owned.toList(),
    'wear': wear,
    'scene': scene,
    'perfectPaid': perfectPaid.toList(),
    'moodPromptShownKey': moodPromptShownKey,
    'clips': clipState.toJson(),
  };

  void fromJson(Map<String, Object?> j) {
    _rec = null;
    profile = Profile.fromJson((j['profile'] as Map).cast<String, Object?>());
    habits = [for (final h in (j['habits'] as List? ?? [])) Habit.fromJson((h as Map).cast())];
    ticks = ((j['ticks'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as List).cast<String>().toSet()));
    tasks = [for (final t in (j['tasks'] as List? ?? [])) Task.fromJson((t as Map).cast())];
    events = [for (final e in (j['events'] as List? ?? [])) CalEvent.fromJson((e as Map).cast())];
    moods = ((j['moods'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, Mood.fromJson((v as Map).cast())));
    focusLogs = [for (final f in (j['focusLogs'] as List? ?? [])) FocusLog.fromJson((f as Map).cast())];
    pauseLog = [for (final p in (j['pauseLog'] as List? ?? [])) DateTime.parse(p as String)];
    pearls = (j['pearls'] ?? 0) as int;
    owned = {...((j['owned'] as List?) ?? const []).cast<String>(), 'day', 'gold'};
    wear = ((j['wear'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as String));
    // Bản cũ chỉ đeo một món (wearing): chuyển sang chỗ đeo tương ứng.
    final old = shopItem((j['wearing'] ?? '') as String);
    if (old != null && old.slot.isNotEmpty) wear.putIfAbsent(old.slot, () => old.id);
    scene = (j['scene'] ?? 'day') as String;
    perfectPaid = ((j['perfectPaid'] as List?) ?? []).cast<String>().toSet();
    moodPromptShownKey = j['moodPromptShownKey'] as String?;
    clipState = ClipState.fromJson((j['clips'] as Map?)?.cast());
    _rec = null;
  }

  void changed() {
    notifyListeners();
    if (!persist || _file == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), flush);
  }

  Future<void> flush() async {
    if (_file == null) return;
    final tmp = File('${_file!.path}.tmp');
    await tmp.writeAsString(jsonEncode(toJson()));
    await tmp.rename(_file!.path);
  }

  Future<File> exportFile() async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/disgret-du-lieu-${todayKey(now())}.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(toJson()));
    return f;
  }

  Future<void> wipe() async {
    final lib = library;
    fromJson({'profile': Profile().toJson()});
    library = lib;
    changed();
    await flush();
  }

  // ---------- Ngày, tâm trạng ----------

  DateTime get today => dayOf(now());
  String get todayK => keyOf(today);
  String get yesterdayK => keyOf(addDays(today, -1));

  /// Điểm tâm trạng dùng cho hôm nay = điểm chấm cho ngày hôm qua (sáng hôm sau tính lại).
  int? get moodToday => moods[yesterdayK]?.score;

  String get toneToday => (moodToday ?? 3) <= 2 ? 'gentle' : profile.tone;

  String get levelToday {
    if ((moodToday ?? 3) > 2) return profile.level;
    return switch (profile.level) {
      'hard' => 'mid',
      _ => 'light',
    };
  }

  /// Màn hỏi tâm trạng tự hiện ở lần mở app đầu tiên trước 12:00, nếu chưa chấm.
  bool get shouldAskMood {
    final t = now();
    return profile.onboarded && profile.moodAsk && !moods.containsKey(yesterdayK) && moodPromptShownKey != todayK && t.hour >= 7 && t.hour < 12;
  }

  void markMoodPromptShown() {
    moodPromptShownKey = todayK;
    changed();
  }

  void setMood(String dayKey, Mood m) {
    moods[dayKey] = m;
    changed();
  }

  /// 3 sáng liền chấm Rất tệ hoặc Tệ.
  bool get lowStreak3 {
    for (var i = 1; i <= 3; i++) {
      final m = moods[keyOf(addDays(today, -i))];
      if (m == null || m.score > 2) return false;
    }
    return true;
  }

  // ---------- Thói quen ----------

  List<Habit> get activeHabits => habits.where((h) => !h.archived).toList();

  bool habitDue(Habit h, DateTime d) => !h.archived && h.onWeekday(d.weekday) && keyOf(d).compareTo(h.startKey) >= 0;

  List<Habit> get todayHabits => activeHabits.where((h) => habitDue(h, today)).toList();

  bool isTicked(Habit h, String dayKey) => ticks[h.id]?.contains(dayKey) ?? false;

  /// Chỉ tick được hôm nay. Ngày khoá lúc 03:00 sáng hôm sau.
  void toggleHabit(Habit h) {
    final s = ticks.putIfAbsent(h.id, () => {});
    if (s.remove(todayK)) {
      pearls = (pearls - 1).clamp(0, 1 << 30);
    } else {
      s.add(todayK);
      pearls += 1;
      _checkPerfect();
    }
    changed();
  }

  void addHabit(Habit h) {
    habits.add(h);
    changed();
  }

  void removeHabit(Habit h) {
    h.archived = true;
    changed();
  }

  // ---------- Việc lẻ ----------

  List<Task> get todayTasks {
    final k = todayK;
    return tasks.where((t) {
      if (t.doneAt != null) return keyOf(dayOf(t.doneAt!)) == k;
      return t.dueKey.compareTo(k) <= 0;
    }).toList()..sort((a, b) {
      if ((a.doneAt == null) != (b.doneAt == null)) return a.doneAt == null ? -1 : 1;
      return a.dueKey.compareTo(b.dueKey);
    });
  }

  List<Task> get openTasks => todayTasks.where((t) => t.doneAt == null).toList();

  void addTask(Task t) {
    tasks.add(t);
    changed();
  }

  void toggleTask(Task t) {
    if (t.doneAt == null) {
      t.doneAt = now();
      pearls += 1;
      _checkPerfect();
    } else {
      t.doneAt = null;
      pearls = (pearls - 1).clamp(0, 1 << 30);
    }
    changed();
  }

  int removeTask(Task t) {
    final i = tasks.indexOf(t);
    tasks.removeAt(i);
    changed();
    return i;
  }

  void restoreTask(Task t, int index) {
    tasks.insert(index.clamp(0, tasks.length), t);
    changed();
  }

  void postponeTask(Task t) {
    t.dueKey = keyOf(addDays(today, 1));
    changed();
  }

  // ---------- Tổng hôm nay ----------

  int get todayTotal => todayHabits.length + todayTasks.length;
  int get todayDone => todayHabits.where((h) => isTicked(h, todayK)).length + todayTasks.where((t) => t.doneAt != null).length;
  int get todayLeft => todayTotal - todayDone;

  void _checkPerfect() {
    if (todayTotal > 0 && todayDone == todayTotal && perfectPaid.add(todayK)) pearls += 10;
  }

  // ---------- Focus ----------

  /// Xong phiên: +5 ngọc trai, tự tick thói quen gắn với Focus.
  List<Habit> finishFocus(FocusLog log, {required bool completed}) {
    focusLogs.add(log);
    final ticked = <Habit>[];
    if (completed) {
      pearls += 5;
      for (final h in todayHabits.where((h) => h.autoFocus)) {
        final s = ticks.putIfAbsent(h.id, () => {});
        if (s.add(todayK)) {
          ticked.add(h);
          pearls += 1;
        }
      }
      _checkPerfect();
    }
    changed();
    return ticked;
  }

  void logPause() {
    pauseLog.add(now());
    changed();
  }

  // ---------- Lịch ----------

  List<CalEvent> eventsOn(DateTime d) {
    final k = keyOf(d);
    return events.where((e) => e.occursOn(d, k)).toList()..sort((a, b) => a.start.compareTo(b.start));
  }

  /// Giờ trống: khoảng giữa các lịch bận, dài ít nhất 20 phút, trước 22:00.
  List<(int, int)> freeSlots(DateTime d, {int from = quietEnd}) {
    final busy = eventsOn(d).where((e) => e.quiet).map((e) => (e.start, e.end)).toList();
    final out = <(int, int)>[];
    var cur = from;
    for (final (s, e) in busy) {
      if (s - cur >= 20) out.add((cur, s));
      if (e > cur) cur = e;
    }
    if (quietStart - cur >= 20) out.add((cur, quietStart));
    return out;
  }

  /// Lần nhắc kế tiếp hôm nay (đầu khoảng trống gần nhất), null nếu không còn.
  (int, int)? nextFreeSlot() {
    final t = now();
    final m = t.hour * 60 + t.minute;
    for (final s in freeSlots(today, from: quietEnd)) {
      if (s.$2 <= m) continue;
      final start = s.$1 < m ? m + 5 : s.$1;
      if (s.$2 - start >= 20) return (start, s.$2);
    }
    return null;
  }

  // ---------- Cửa hàng ----------

  bool buy(ShopItem it) {
    if (owned.contains(it.id)) return true;
    if (pearls < it.price) return false;
    pearls -= it.price;
    owned.add(it.id);
    changed();
    return true;
  }

  bool isWorn(ShopItem it) => it.scene ? scene == it.id : (wear[it.slot] ?? (it.slot == 'lure' ? 'gold' : null)) == it.id;

  /// Đeo hoặc tháo (cảnh thì dùng). Đèn không tháo được, chỉ đổi màu.
  void use(ShopItem it) {
    if (!owned.contains(it.id)) return;
    if (it.scene) {
      scene = it.id;
    } else if (isWorn(it)) {
      if (it.slot != 'lure') wear.remove(it.slot);
    } else {
      wear[it.slot] = it.id;
    }
    changed();
  }

  // ---------- Tiện ích ----------

  List<String> get blockedPackages => [
    for (final a in blockApps)
      if (profile.blocked.contains(a.id)) ...a.packages,
  ];

  String blockedName(String pkg) =>
      blockApps.firstWhere((a) => a.packages.contains(pkg), orElse: () => const BlockApp('', 'app này', [], Color(0x00000000))).name;
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppX on BuildContext {
  AppState get app => AppScope.of(this);
  AppState get appRead => AppScope.read(this);
}
