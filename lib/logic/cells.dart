// Đồng bộ tài khoản: trải trạng thái thành các ô nhỏ "đường dẫn -> [mốc sửa, giá trị]", rồi gộp theo từng ô.
// Phải khớp với src/logic/cells.ts của web; test/sync-cases.json là ca thử chung.
// Không có ở đây nghĩa là không rời máy: tâm trạng, app bị chặn, quyền thông báo, sáng/tối, lịch sử xem clip.
import 'dart:math';

import '../data/models.dart';
import '../data/options.dart';
import '../data/store.dart';

/// [mốc ms, giá trị]. Giá trị null = đã xoá.
typedef Cell = (int, Object?);
typedef Cells = Map<String, Cell>;

Cells cellsFrom(Object? j) => {
  for (final e in ((j as Map?) ?? const {}).entries)
    if (e.value case [final num at, final v]) e.key as String: (at.toInt(), v),
};
Map<String, Object?> cellsJson(Cells c) => c.map((k, v) => MapEntry(k, [v.$1, v.$2]));

/// Sổ ghi mốc của máy này, lưu cạnh dữ liệu.
class Journal {
  Journal({String? device, Cells? cells}) : device = device ?? newId(), cells = cells ?? {};
  String device;
  String? owner; // uid của tài khoản mà dữ liệu trên máy thuộc về
  bool synced = false; // đã từng đồng bộ xong với tài khoản đó
  bool dirty = false; // có thay đổi chưa gửi lên
  Cells cells;

  Map<String, Object?> toJson() => {'device': device, 'owner': owner, 'synced': synced, 'dirty': dirty, 'cells': cellsJson(cells)};
  static Journal fromJson(Map<String, Object?> j) => Journal(device: j['device'] as String?, cells: cellsFrom(j['cells']))
    ..owner = j['owner'] as String?
    ..synced = j['synced'] == true
    ..dirty = j['dirty'] == true;
}

const _local = {'blocked', 'notifAllowed', 'themeMode', 'tourPending'};
final _defaults = Profile().toJson();
const _free = {'day', 'gold'}; // món ai cũng có
final _deletable = RegExp(r'^(habits|ticks|counts|tasks|events|focus|owned|wear|perfect|paid|liked)/'); // loại lạ là của bản mới hơn: để yên
double _tenth(num n) => (n * 10).round() / 10;

/// So giá trị, không kể thứ tự trường; 1 và 1.0 là một.
bool sameValue(Object? a, Object? b) {
  if (a is List && b is List) return a.length == b.length && [for (var i = 0; i < a.length; i++) sameValue(a[i], b[i])].every((x) => x);
  if (a is Map && b is Map) return a.length == b.length && a.keys.every((k) => b.containsKey(k) && sameValue(a[k], b[k]));
  return a == b;
}

/// Giờ UTC tới mili giây, giống toISOString của trình duyệt.
String utc(DateTime t) => DateTime.fromMillisecondsSinceEpoch(t.millisecondsSinceEpoch, isUtc: true).toIso8601String();
Map<String, Object?> _noId(Map<String, Object?> j) => {...j}..remove('id');
Object? _flatHabit(Habit h) => {..._noId(h.toJson()), 'icon': iconName(h.icon)};
Object? _flatTask(Task t) => {..._noId(t.toJson()), 'doneAt': t.doneAt == null ? null : utc(t.doneAt!)};
Object? _flatEvent(CalEvent e) => _noId(e.toJson());
Object? _flatLog(FocusLog f) => {...f.toJson()}..remove('start');

Map<String, Object?> _flatten(AppState s) {
  final p = s.profile.toJson();
  return {
    for (final e in p.entries)
      if (!_local.contains(e.key)) 'profile/${e.key}': e.value,
    for (final h in s.habits) 'habits/${h.id}': _flatHabit(h),
    for (final e in s.ticks.entries)
      for (final d in e.value) 'ticks/${e.key}/$d': 1,
    for (final e in s.counts.entries)
      if (e.value.isNotEmpty) 'counts/${e.key}': {...e.value},
    for (final t in s.tasks) 'tasks/${t.id}': _flatTask(t),
    for (final e in s.events) 'events/${e.id}': _flatEvent(e),
    for (final f in s.focusLogs) 'focus/${utc(f.start)}': _flatLog(f),
    for (final id in s.owned)
      if (!_free.contains(id)) 'owned/$id': 1,
    for (final e in s.wear.entries) 'wear/${e.key}': e.value,
    'scene': s.scene,
    for (final d in s.perfectPaid) 'perfect/$d': 1,
    for (final d in s.focusPaid) 'paid/$d': 1,
    for (final id in s.clipState.liked) 'liked/$id': 1,
  };
}

bool _isDefault(String p, Object? v) => p == 'scene' ? v == 'day' : p.startsWith('profile/') && sameValue(v, _defaults[p.substring(8)]);

/// Ngọc trai: mỗi máy giữ một ô riêng, tổng là cộng mọi máy. Nhờ vậy hai máy cùng kiếm thì cộng dồn.
num _pearlSum(Cells c) => c.entries.fold(0, (a, e) => e.key.startsWith('pearls/') && e.value.$2 is num ? a + (e.value.$2! as num) : a);
double pearlTotal(Cells c) => max(0.0, _tenth(_pearlSum(c)));

/// Chép sâu để sổ không dùng chung danh sách với màn hình.
Object? _copy(Object? v) => switch (v) {
  final Map<Object?, Object?> m => <String, Object?>{for (final e in m.entries) e.key as String: _copy(e.value)},
  final List<Object?> l => [for (final x in l) _copy(x)],
  _ => v,
};

/// Chấm mốc cho những gì vừa đổi trên máy này. Trả về true nếu có thay đổi.
bool touch(Journal j, AppState s, int now) {
  var hit = false;
  void put(String p, Object? v) {
    j.cells[p] = (max(now, (j.cells[p]?.$1 ?? 0) + 1), _copy(v));
    hit = true;
  }

  final flat = _flatten(s);
  for (final e in flat.entries) {
    final c = j.cells[e.key];
    if (c != null ? !sameValue(c.$2, e.value) : !_isDefault(e.key, e.value)) put(e.key, e.value);
  }
  for (final e in [...j.cells.entries]) {
    if (e.value.$2 != null && !flat.containsKey(e.key) && _deletable.hasMatch(e.key)) put(e.key, null);
  }
  if (_tenth(s.pearls) != pearlTotal(j.cells)) {
    final p = 'pearls/${j.device}';
    put(p, _tenth(((j.cells[p]?.$2 ?? 0) as num) + s.pearls - _pearlSum(j.cells)));
  }
  if (hit) j.dirty = true;
  return hit;
}

/// Nhận các ô từ máy chủ vào [mine]. Mốc lớn hơn thắng; bằng nhau thì theo máy chủ.
bool merge(Cells mine, Cells remote) {
  var won = false;
  for (final e in remote.entries) {
    final m = mine[e.key], r = e.value;
    if (m != null && (m.$1 > r.$1 || (m.$1 == r.$1 && sameValue(m.$2, r.$2)))) continue;
    mine[e.key] = r;
    won = true;
  }
  return won;
}

/// Đưa các ô vào trạng thái. Mục không đổi thì giữ nguyên đối tượng cũ để màn đang mở không bị hụt.
void applyCells(AppState s, Cells cells) {
  final groups = <String, Map<String, Object?>>{};
  for (final e in cells.entries) {
    if (e.value.$2 == null) continue;
    final i = e.key.indexOf('/');
    (groups[i < 0 ? e.key : e.key.substring(0, i)] ??= {})[i < 0 ? '' : e.key.substring(i + 1)] = e.value.$2;
  }
  Map<String, Object?> g(String k) => groups[k] ?? const {};
  List<T> list<T>(List<T> old, String key, String Function(T) id, Object? Function(T) flat, T Function(String, Map<String, Object?>) make) {
    final left = {...g(key)};
    T build(String k, Object? v) => make(k, (v! as Map).cast<String, Object?>());
    return [
      for (final x in old)
        if (left.remove(id(x)) case final Object v) sameValue(flat(x), v) ? x : build(id(x), v),
      for (final e in left.entries) build(e.key, e.value),
    ];
  }

  // Dựng xong hết rồi mới gán: một ô hỏng thì trạng thái cũ còn nguyên.
  final profile = Profile.fromJson({
    ...s.profile.toJson(),
    for (final e in g('profile').entries)
      if (!_local.contains(e.key)) e.key: e.value,
  });
  final habits = list(
    s.habits,
    'habits',
    (h) => h.id,
    _flatHabit,
    (id, v) => Habit.fromJson({...v, 'id': id, 'icon': iconCode((v['icon'] ?? 'check') as String)}),
  );
  final tasks = list(s.tasks, 'tasks', (t) => t.id, _flatTask, (id, v) => Task.fromJson({...v, 'id': id}));
  final events = list(s.events, 'events', (e) => e.id, _flatEvent, (id, v) => CalEvent.fromJson({...v, 'id': id}));
  final logs = list(s.focusLogs, 'focus', (f) => utc(f.start), _flatLog, (at, v) => FocusLog.fromJson({...v, 'start': at}))
    ..sort((a, b) => a.start.compareTo(b.start));
  final ticks = <String, Set<String>>{};
  for (final p in g('ticks').keys.toList()..sort()) {
    (ticks[p.substring(0, p.length - 11)] ??= {}).add(p.substring(p.length - 10)); // ticks/{id}/{yyyy-mm-dd}
  }
  final counts = g('counts').map((k, v) => MapEntry(k, (v! as Map).map((d, n) => MapEntry(d as String, (n as num).toInt()))));
  final wear = g('wear').map((k, v) => MapEntry(k, v! as String));
  s
    ..profile = profile
    ..habits = habits
    ..tasks = tasks
    ..events = events
    ..focusLogs = logs
    ..ticks = ticks
    ..counts = counts
    ..owned = {..._free, ...g('owned').keys}
    ..wear = wear
    ..scene = (g('scene')[''] ?? 'day') as String
    ..perfectPaid = g('perfect').keys.toSet()
    ..focusPaid = g('paid').keys.toSet()
    ..pearls = pearlTotal(cells);
  s.clipState.liked = g('liked').keys.toSet();
}

/// Tài liệu chứa ô này trên máy chủ. Chia theo năm để không tài liệu nào chạm trần 1 MiB.
String partOf(String path) {
  final i = path.indexOf('/');
  final k = i < 0 ? '' : path.substring(0, i);
  return switch (k) {
    'tasks' => 'tasks',
    'ticks' => 'y${path.substring(path.length - 10, path.length - 6)}',
    'focus' || 'perfect' || 'paid' => 'y${path.substring(i + 1, i + 5)}',
    _ => 'main',
  };
}

final _records = RegExp(r'^(habits|tasks|events|ticks|focus|pearls|owned)/');

/// Có gì đáng giữ không: đã làm bộ câu hỏi, hoặc có ít nhất một mục.
bool hasData(Cells c) => c.entries.any((e) => e.value.$2 != null && (_records.hasMatch(e.key) || (e.key == 'profile/onboarded' && e.value.$2 == true)));

final _own = RegExp(r'^(habits|tasks|events|focus)/');

/// Hai bên có mục trùng mã: máy này từng nhập file xuất từ máy kia, nên là bản chép chứ không phải dữ liệu riêng.
bool isCopy(Cells a, Cells b) => a.keys.any((p) => _own.hasMatch(p) && b.containsKey(p));

/// Gộp dữ liệu của khách (hoặc của tài khoản khác) với dữ liệu của tài khoản. Xong phải đưa j.cells vào trạng thái ngay.
void adoptGuest(Journal j, Cells remote) {
  // Bản chép thì chỉ tính phần ngọc trai hơn, không cộng hai lần.
  final total = max(0.0, _tenth(pearlTotal(j.cells) - (isCopy(j.cells, remote) ? pearlTotal(remote) : 0)));
  j.device = newId();
  j.cells = {
    for (final e in j.cells.entries)
      if (e.value.$2 != null && !e.key.startsWith('pearls/'))
        // Hồ sơ, đồ đang đeo: của tài khoản được ưu tiên.
        e.key: e.key == 'scene' || e.key.startsWith('profile/') || e.key.startsWith('wear/') ? (1, e.value.$2) : e.value,
    if (total > 0) 'pearls/${j.device}': (1, total),
  };
  merge(j.cells, remote);
  j
    ..owner = null
    ..synced = false
    ..dirty = true;
}
