// Đọc file lịch .ics (xuất từ Google Calendar hoặc cổng thông tin trường) thành các buổi lặp hằng tuần.
import '../data/day.dart';
import '../data/models.dart';

List<CalEvent> parseIcs(String text) {
  final lines = <String>[];
  for (final raw in text.replaceAll('\r\n', '\n').split('\n')) {
    if ((raw.startsWith(' ') || raw.startsWith('\t')) && lines.isNotEmpty) {
      lines[lines.length - 1] += raw.substring(1);
    } else {
      lines.add(raw);
    }
  }
  final out = <CalEvent>[];
  Map<String, String>? cur;
  for (final l in lines) {
    if (l == 'BEGIN:VEVENT') {
      cur = {};
    } else if (l == 'END:VEVENT' && cur != null) {
      final e = _toEvent(cur);
      if (e != null) out.add(e);
      cur = null;
    } else if (cur != null) {
      final i = l.indexOf(':');
      if (i > 0) cur[l.substring(0, i).split(';').first] = l.substring(i + 1);
    }
  }
  return out;
}

DateTime? _dt(String? v) {
  if (v == null || v.length < 8) return null;
  final y = int.parse(v.substring(0, 4)), mo = int.parse(v.substring(4, 6)), d = int.parse(v.substring(6, 8));
  if (v.length >= 15) {
    final h = int.parse(v.substring(9, 11)), mi = int.parse(v.substring(11, 13));
    final t = DateTime.utc(y, mo, d, h, mi);
    return v.endsWith('Z') ? t.toLocal() : DateTime(y, mo, d, h, mi);
  }
  return DateTime(y, mo, d);
}

const _byDay = {'MO': 1, 'TU': 2, 'WE': 3, 'TH': 4, 'FR': 5, 'SA': 6, 'SU': 7};

CalEvent? _toEvent(Map<String, String> m) {
  final s = _dt(m['DTSTART']), e = _dt(m['DTEND']);
  if (s == null) return null;
  final end = e ?? s.add(const Duration(hours: 1));
  final rule = m['RRULE'] ?? '';
  final parts = {
    for (final p in rule.split(';'))
      if (p.contains('=')) p.split('=')[0]: p.split('=')[1],
  };
  final weekly = parts['FREQ'] == 'WEEKLY';
  final days = weekly ? (parts['BYDAY']?.split(',').map((d) => _byDay[d.replaceAll(RegExp(r'[-0-9]'), '')]).whereType<int>().toList() ?? [s.weekday]) : <int>[];
  final until = _dt(parts['UNTIL']);
  final title = (m['SUMMARY'] ?? 'Lịch').replaceAll(r'\,', ',').replaceAll(r'\n', ' ');
  return CalEvent(
    id: newId(),
    title: title,
    kind: 'study',
    days: days,
    dateKey: weekly ? null : keyOf(s),
    start: s.hour * 60 + s.minute,
    end: end.hour * 60 + end.minute == 0 ? 24 * 60 : end.hour * 60 + end.minute,
    place: (m['LOCATION'] ?? '').replaceAll(r'\,', ','),
    fromKey: weekly ? keyOf(s) : null,
    untilKey: until == null ? null : keyOf(until),
  );
}
