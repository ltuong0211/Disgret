// Trạng thái toàn app. Lưu một file JSON trong thư mục riêng của app, ghi lại sau mỗi thay đổi.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../logic/account.dart';
import '../logic/cells.dart';
import '../logic/clip_store.dart';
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
  Map<String, Map<String, int>> counts = {}; // habitId -> dayKey -> số lần đã làm (thói quen đếm, chưa đủ)
  List<Task> tasks = [];
  List<CalEvent> events = [];
  Map<String, Mood> moods = {}; // dayKey của ngày được chấm (hôm qua)
  List<FocusLog> focusLogs = [];
  List<DateTime> pauseLog = [];
  double pearls = 0;
  Set<String> owned = {'day', 'gold'};

  /// Mỗi chỗ đeo một món: hat, eyes, neck, lure.
  Map<String, String> wear = {};
  String scene = 'day';
  Set<String> perfectPaid = {};
  Set<String> focusPaid = {}; // dayKeys đã thưởng đủ phút Focus
  String? moodPromptShownKey;
  ClipState clipState = ClipState();
  ClipLibrary? library;
  Recommender? _rec;

  /// Sổ ghi mốc để đồng bộ tài khoản, lưu chung file với dữ liệu nên không bao giờ lệch nhau.
  Journal journal = Journal();
  late final account = Account(this);

  /// Gọi sau mỗi lần sửa có gì đó cần đồng bộ (không gọi khi nhận dữ liệu từ tài khoản).
  VoidCallback? afterChange;

  Recommender get rec => _rec ??= Recommender(library!, clipState);

  // ---------- Lưu, tải ----------

  Future<void> load() async {
    if (!persist) {
      library ??= await ClipLibrary.load();
      return;
    }
    final dir = await getApplicationSupportDirectory();
    final catalog = File('${dir.path}/catalog.json');
    library ??= await savedLibrary(catalog) ?? await ClipLibrary.load();
    unawaited(refreshLibrary(catalog));
    _file = File('${dir.path}/disgret.json');
    if (await _file!.exists()) {
      try {
        final j = jsonDecode(await _file!.readAsString()) as Map<String, Object?>;
        fromJson(j);
        if (j['sync'] case final Map<String, Object?> sync) journal = Journal.fromJson(sync);
      } catch (_) {
        // File hỏng: giữ bản sao để không mất dữ liệu, rồi bắt đầu lại.
        await _file!.copy('${_file!.path}.broken');
      }
    }
  }

  /// Danh mục clip nhận được lần trước. null khi chưa có hoặc file hỏng.
  static Future<ClipLibrary?> savedLibrary(File file) async {
    try {
      return ClipLibrary.fromCatalog(jsonDecode(await file.readAsString()));
    } catch (_) {
      return null;
    }
  }

  /// Hỏi danh mục mới ở nền. Không có mạng thì giữ danh mục đang dùng.
  Future<void> refreshLibrary(File? file, {Future<Map<String, Object?>?> Function(String) fetch = fetchCatalog}) async {
    final j = await fetch(library?.version ?? '');
    final lib = ClipLibrary.fromCatalog(j);
    if (lib == null) return;
    library = lib;
    _rec = null;
    try {
      await file?.writeAsString(jsonEncode(j));
    } catch (_) {
      // Không ghi được: lần mở sau hỏi lại.
    }
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'profile': profile.toJson(),
    'habits': [for (final h in habits) h.toJson()],
    'ticks': ticks.map((k, v) => MapEntry(k, v.toList()..sort())),
    'counts': counts,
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
    'focusPaid': focusPaid.toList(),
    'moodPromptShownKey': moodPromptShownKey,
    'clips': clipState.toJson(),
  };

  void fromJson(Map<String, Object?> j) {
    _rec = null;
    profile = Profile.fromJson((j['profile'] as Map).cast<String, Object?>());
    habits = [for (final h in (j['habits'] as List? ?? [])) Habit.fromJson((h as Map).cast())];
    ticks = ((j['ticks'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as List).cast<String>().toSet()));
    counts = ((j['counts'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as Map).map((d, n) => MapEntry(d as String, (n as num).toInt()))));
    tasks = [for (final t in (j['tasks'] as List? ?? [])) Task.fromJson((t as Map).cast())];
    events = [for (final e in (j['events'] as List? ?? [])) CalEvent.fromJson((e as Map).cast())];
    moods = ((j['moods'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, Mood.fromJson((v as Map).cast())));
    focusLogs = [for (final f in (j['focusLogs'] as List? ?? [])) FocusLog.fromJson((f as Map).cast())];
    pauseLog = [for (final p in (j['pauseLog'] as List? ?? [])) DateTime.parse(p as String)];
    pearls = ((j['pearls'] ?? 0) as num).toDouble();
    owned = {...((j['owned'] as List?) ?? const []).cast<String>(), 'day', 'gold'};
    wear = ((j['wear'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as String));
    // Bản cũ chỉ đeo một món (wearing): chuyển sang chỗ đeo tương ứng.
    final old = shopItem((j['wearing'] ?? '') as String);
    if (old != null && old.slot.isNotEmpty) wear.putIfAbsent(old.slot, () => old.id);
    scene = (j['scene'] ?? 'day') as String;
    perfectPaid = ((j['perfectPaid'] as List?) ?? []).cast<String>().toSet();
    focusPaid = ((j['focusPaid'] as List?) ?? []).cast<String>().toSet();
    moodPromptShownKey = j['moodPromptShownKey'] as String?;
    clipState = ClipState.fromJson((j['clips'] as Map?)?.cast());
    _rec = null;
  }

  void changed() {
    final hit = touch(journal, this, now().millisecondsSinceEpoch);
    notifyListeners();
    _saveSoon();
    if (hit) afterChange?.call();
  }

  void _saveSoon() {
    if (!persist || _file == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), flush);
  }

  Future<void> _writing = Future.value();

  /// Ghi lần lượt, không để hai lần ghi chồng lên cùng một file tạm.
  Future<void> flush() => _writing = _writing.then((_) => _write(), onError: (_) => _write());
  Future<void> _write() async {
    if (_file == null) return;
    final tmp = File('${_file!.path}.tmp');
    await tmp.writeAsString(jsonEncode({...toJson(), 'sync': journal.toJson()}));
    await tmp.rename(_file!.path);
  }

  /// Nhận dữ liệu đã gộp từ tài khoản. Có ô hỏng thì ném lỗi và không đổi gì trên máy.
  void receive(Cells cells) {
    applyCells(this, cells);
    journal.cells = cells;
    notifyListeners();
    _saveSoon();
  }

  /// Xoá dữ liệu khỏi máy này mà không xoá trên tài khoản. Giữ cài đặt riêng của máy.
  void forget() {
    fromJson({
      'profile':
          (Profile()
                ..blocked = profile.blocked
                ..notifAllowed = profile.notifAllowed
                ..themeMode = profile.themeMode)
              .toJson(),
    });
    journal = Journal();
    notifyListeners();
    _saveSoon();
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

  /// Số lần đã làm hôm nay. Đã xong thì bằng đúng goal.
  int countOf(Habit h) => isTicked(h, todayK) ? h.goal : min(h.goal, counts[h.id]?[todayK] ?? 0);

  /// Chỉ tick được hôm nay. Ngày khoá lúc 03:00 sáng hôm sau.
  /// Thói quen đếm: mỗi lần bấm +1, đủ thì tính là xong; bấm khi đã đủ thì làm lại từ 0.
  void toggleHabit(Habit h) => _setCount(h, isTicked(h, todayK) ? 0 : countOf(h) + 1);

  /// Bớt 1 lần khi lỡ bấm nhầm.
  void undoCount(Habit h) => _setCount(h, countOf(h) - 1);

  void _setCount(Habit h, int to) {
    final n = to.clamp(0, h.goal);
    final s = ticks.putIfAbsent(h.id, () => {});
    // Chỉ giữ số đếm của hôm nay, ngày cũ đã khoá.
    counts.remove(h.id);
    if (n > 0 && n < h.goal) counts[h.id] = {todayK: n};
    if (n >= h.goal) {
      if (s.add(todayK)) {
        _addPearls(pearlTick);
        _checkPerfect();
      }
    } else if (s.remove(todayK)) {
      _addPearls(-pearlTick);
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

  /// Số lần đã làm của việc đếm. Đã xong thì bằng đúng goal.
  int taskCount(Task t) => t.doneAt != null ? t.goal : min(t.goal, t.count);

  /// Việc đếm: mỗi lần bấm +1, đủ thì xong; bấm khi đã đủ thì làm lại từ 0.
  void toggleTask(Task t) => _setTaskCount(t, t.doneAt != null ? 0 : taskCount(t) + 1);

  /// Bớt 1 lần khi lỡ bấm nhầm.
  void undoTask(Task t) => _setTaskCount(t, taskCount(t) - 1);

  void _setTaskCount(Task t, int to) {
    final n = to.clamp(0, t.goal);
    t.count = n;
    if (n >= t.goal && t.doneAt == null) {
      t.doneAt = now();
      _addPearls(pearlTick);
      _checkPerfect();
    } else if (n < t.goal && t.doneAt != null) {
      t.doneAt = null;
      _addPearls(-pearlTick);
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
    if (todayTotal > 0 && todayDone == todayTotal && perfectPaid.add(todayK)) _addPearls(pearlPerfect);
  }

  /// Làm tròn một chữ số lẻ để cộng 0,2 nhiều lần không bị lệch.
  void _addPearls(double n) => pearls = max(0.0, ((pearls + n) * 10).round() / 10);

  // ---------- Focus ----------

  /// Tổng phút Focus trong một ngày. Phiên thuộc về ngày nó bắt đầu.
  int focusMinutesOn(String dayKey) => focusLogs.where((l) => keyOf(dayOf(l.start)) == dayKey).fold(0, (a, l) => a + l.done);

  /// Ghi phiên. Ngày đủ 60 phút Focus được thưởng một lần; xong trọn phiên thì tự tick thói quen gắn với Focus.
  List<Habit> finishFocus(FocusLog log, {required bool completed}) {
    focusLogs.add(log);
    final day = keyOf(dayOf(log.start));
    if (focusMinutesOn(day) >= pearlFocusGoal && focusPaid.add(day)) _addPearls(pearlFocusDay);
    final ticked = <Habit>[];
    if (completed) {
      for (final h in todayHabits.where((h) => h.autoFocus)) {
        final s = ticks.putIfAbsent(h.id, () => {});
        if (s.add(todayK)) {
          ticked.add(h);
          _addPearls(pearlTick);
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
    _addPearls(-it.price.toDouble());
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
