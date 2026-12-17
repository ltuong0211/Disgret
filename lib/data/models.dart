// Dữ liệu của app. Mọi thứ lưu trong một file JSON trên máy (đăng nhập thì có thêm bản trên tài khoản, xem logic/cells.dart).
import 'dart:math';

String newId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1 << 20).toRadixString(36)}';

int _goal(Object? v) => v is num ? v.round().clamp(1, 99) : 1;
/// Giờ có thể đến từ web (UTC, có Z) hoặc từ máy này: luôn đổi về giờ máy để tính đúng ngày.
DateTime _time(Object? v) => DateTime.parse(v as String).toLocal();
List<String> _strs(Object? v) => (v as List?)?.map((e) => e.toString()).toList() ?? [];

class Profile {
  String name = '';
  String source = '';
  String moment = 'start';
  List<String> motives = [];
  List<String> themes = [];
  List<String> sports = [];
  List<String> formats = []; // rỗng = Gì cũng được
  String lang = 'vi_en';
  int maxLen = 60;
  String energy = 'mood';
  List<String> never = [];
  String tone = 'gentle';
  String level = 'mid';
  int scrollBand = 2;
  List<String> feels = [];
  String need = 'comfort';
  /// Mặc định: mạng xã hội và game. Không hỏi lúc mở đầu, đổi trong Cài đặt.
  List<String> blocked = ['youtube', 'tiktok', 'facebook', 'instagram', 'threads', 'lienquan'];
  String pledge = '';
  String reward = '';
  bool onboarded = false;
  bool tourPending = false;
  String themeMode = 'system';
  bool notifAllowed = false;
  // Nhắc nhở
  bool freeSlotReminders = true;
  bool prepReminder = true;
  bool moodAsk = true;
  bool daySummary = true;
  // Focus mặc định
  int focusMinutes = 25;
  int breakMinutes = 5;
  int rounds = 1;
  String sound = 'sea';
  bool focusPause = true;
  bool focusDnd = true;
  bool focusWater = false;
  // Khoảng dừng
  int pauseSeconds = 10;
  String pauseScene = 'day';
  int allowMinutes = 5; // -1 = tới hết phiên

  Map<String, Object?> toJson() => {
    'name': name,
    'source': source,
    'moment': moment,
    'motives': motives,
    'themes': themes,
    'sports': sports,
    'formats': formats,
    'lang': lang,
    'maxLen': maxLen,
    'energy': energy,
    'never': never,
    'tone': tone,
    'level': level,
    'scrollBand': scrollBand,
    'feels': feels,
    'need': need,
    'blocked': blocked,
    'pledge': pledge,
    'reward': reward,
    'onboarded': onboarded,
    'tourPending': tourPending,
    'themeMode': themeMode,
    'notifAllowed': notifAllowed,
    'freeSlotReminders': freeSlotReminders,
    'prepReminder': prepReminder,
    'moodAsk': moodAsk,
    'daySummary': daySummary,
    'focusMinutes': focusMinutes,
    'breakMinutes': breakMinutes,
    'rounds': rounds,
    'sound': sound,
    'focusPause': focusPause,
    'focusDnd': focusDnd,
    'focusWater': focusWater,
    'pauseSeconds': pauseSeconds,
    'pauseScene': pauseScene,
    'allowMinutes': allowMinutes,
  };

  static Profile fromJson(Map<String, Object?> j) {
    final p = Profile();
    T g<T>(String k, T d) => j[k] is T ? j[k] as T : d;
    p
      ..name = g('name', '')
      ..source = g('source', '')
      ..moment = g('moment', 'start')
      ..motives = _strs(j['motives'])
      ..themes = _strs(j['themes'])
      ..sports = _strs(j['sports'])
      ..formats = _strs(j['formats'])
      ..lang = g('lang', 'vi_en')
      ..maxLen = g('maxLen', 60)
      ..energy = g('energy', 'mood')
      ..never = _strs(j['never'])
      ..tone = g('tone', 'gentle')
      ..level = g('level', 'mid')
      ..scrollBand = g('scrollBand', 2)
      ..feels = _strs(j['feels'])
      ..need = g('need', 'comfort')
      ..blocked = j['blocked'] == null ? p.blocked : _strs(j['blocked'])
      ..pledge = g('pledge', '')
      ..reward = g('reward', '')
      ..onboarded = g('onboarded', false)
      ..tourPending = g('tourPending', false)
      ..themeMode = g('themeMode', 'system')
      ..notifAllowed = g('notifAllowed', false)
      ..freeSlotReminders = g('freeSlotReminders', true)
      ..prepReminder = g('prepReminder', true)
      ..moodAsk = g('moodAsk', true)
      ..daySummary = g('daySummary', true)
      ..focusMinutes = g('focusMinutes', 25)
      ..breakMinutes = g('breakMinutes', 5)
      ..rounds = g('rounds', 1)
      ..sound = g('sound', 'sea')
      ..focusPause = g('focusPause', true)
      ..focusDnd = g('focusDnd', true)
      ..focusWater = g('focusWater', false)
      ..pauseSeconds = g('pauseSeconds', 10)
      ..pauseScene = g('pauseScene', 'day')
      ..allowMinutes = g('allowMinutes', 5);
    return p;
  }
}

class Habit {
  Habit({
    required this.id,
    required this.name,
    this.anchor = '',
    this.days = const [1, 2, 3, 4, 5, 6, 7],
    this.small = '',
    this.icon = 'check',
    this.autoFocus = false,
    required this.startKey,
    this.archived = false,
    this.goal = 1,
    this.unit = '',
  });
  final String id;
  String name;
  String anchor;
  List<int> days; // 1 = Thứ Hai … 7 = Chủ nhật
  String small;
  String icon;
  bool autoFocus;
  String startKey;
  bool archived;

  /// Số lần cần làm mỗi ngày. 1 = tick một lần; 8 = bấm 8 lần (ví dụ 8 ly nước).
  int goal;

  /// Đơn vị của mỗi lần: ly, trang, lần…
  String unit;

  bool onWeekday(int wd) => days.contains(wd);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'anchor': anchor,
    'days': days,
    'small': small,
    'icon': icon,
    'autoFocus': autoFocus,
    'startKey': startKey,
    'archived': archived,
    'goal': goal,
    'unit': unit,
  };
  static Habit fromJson(Map<String, Object?> j) => Habit(
    id: j['id'] as String,
    name: j['name'] as String,
    anchor: (j['anchor'] ?? '') as String,
    days: (j['days'] as List?)?.cast<int>() ?? const [1, 2, 3, 4, 5, 6, 7],
    small: (j['small'] ?? '') as String,
    icon: (j['icon'] ?? 'check') as String,
    autoFocus: (j['autoFocus'] ?? false) as bool,
    startKey: j['startKey'] as String,
    archived: (j['archived'] ?? false) as bool,
    // Dữ liệu cũ chưa có bộ đếm: thói quen uống nước mẫu chuyển thành 8 ly.
    goal: _goal(j['goal'] ?? (j['name'] == 'Uống 2L nước' ? 8 : 1)),
    unit: (j['unit'] ?? (j['goal'] == null && j['name'] == 'Uống 2L nước' ? 'ly' : '')) as String,
  );
}

class Task {
  Task({required this.id, required this.title, required this.dueKey, this.minutes, this.doneAt, this.goal = 1, this.unit = '', this.count = 0});
  final String id;
  String title;
  String dueKey;
  int? minutes;
  DateTime? doneAt;

  /// Việc đếm: cần bấm [goal] lần mới xong. 1 = tick một lần.
  int goal;
  String unit;

  /// Số lần đã làm, giữ qua ngày vì việc lẻ chỉ làm một lần.
  int count;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'dueKey': dueKey,
    'minutes': minutes,
    'doneAt': doneAt?.toIso8601String(),
    if (goal > 1) ...{'goal': goal, 'unit': unit, 'count': count},
  };
  static Task fromJson(Map<String, Object?> j) => Task(
    id: j['id'] as String,
    title: j['title'] as String,
    dueKey: j['dueKey'] as String,
    minutes: j['minutes'] as int?,
    doneAt: j['doneAt'] == null ? null : _time(j['doneAt']),
    goal: _goal(j['goal']),
    unit: (j['unit'] ?? '') as String,
    count: (j['count'] as num? ?? 0).toInt(),
  );
}

/// Một buổi lặp lại hằng tuần (thời khoá biểu) hoặc một lịch một lần.
class CalEvent {
  CalEvent({
    required this.id,
    required this.title,
    this.kind = 'study',
    this.days = const [],
    this.dateKey,
    required this.start,
    required this.end,
    this.place = '',
    this.fromKey,
    this.untilKey,
    this.skip = const [],
    this.quiet = true,
    this.prep = true,
  });
  final String id;
  String title;
  String kind; // study, teach, sport, task
  List<int> days; // lặp hằng tuần; rỗng = một lần vào [dateKey]
  String? dateKey;
  int start; // phút trong ngày
  int end;
  String place;
  String? fromKey;
  String? untilKey;
  List<String> skip;
  bool quiet;
  bool prep;

  bool occursOn(DateTime d, String key) {
    if (skip.contains(key)) return false;
    if (days.isEmpty) return dateKey == key;
    if (fromKey != null && key.compareTo(fromKey!) < 0) return false;
    if (untilKey != null && key.compareTo(untilKey!) > 0) return false;
    return days.contains(d.weekday);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'kind': kind,
    'days': days,
    'dateKey': dateKey,
    'start': start,
    'end': end,
    'place': place,
    'fromKey': fromKey,
    'untilKey': untilKey,
    'skip': skip,
    'quiet': quiet,
    'prep': prep,
  };
  static CalEvent fromJson(Map<String, Object?> j) => CalEvent(
    id: j['id'] as String,
    title: j['title'] as String,
    kind: (j['kind'] ?? 'study') as String,
    days: (j['days'] as List?)?.cast<int>() ?? const [],
    dateKey: j['dateKey'] as String?,
    start: j['start'] as int,
    end: j['end'] as int,
    place: (j['place'] ?? '') as String,
    fromKey: j['fromKey'] as String?,
    untilKey: j['untilKey'] as String?,
    skip: _strs(j['skip']),
    quiet: (j['quiet'] ?? true) as bool,
    prep: (j['prep'] ?? true) as bool,
  );
}

class Mood {
  Mood({required this.score, this.reasons = const [], this.text = ''});
  int score; // 1..5
  List<String> reasons;
  String text;
  Map<String, Object?> toJson() => {'score': score, 'reasons': reasons, 'text': text};
  static Mood fromJson(Map<String, Object?> j) => Mood(score: j['score'] as int, reasons: _strs(j['reasons']), text: (j['text'] ?? '') as String);
}

class FocusLog {
  FocusLog({required this.start, required this.planned, required this.done, this.label = '', this.pauses = 0});
  final DateTime start;
  final int planned;
  final int done; // phút đã học
  final String label;
  final int pauses;
  Map<String, Object?> toJson() => {'start': start.toIso8601String(), 'planned': planned, 'done': done, 'label': label, 'pauses': pauses};
  static FocusLog fromJson(Map<String, Object?> j) => FocusLog(
    start: _time(j['start']),
    planned: j['planned'] as int,
    done: j['done'] as int,
    label: (j['label'] ?? '') as String,
    pauses: (j['pauses'] ?? 0) as int,
  );
}
