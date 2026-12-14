// Đọc file lịch .ics (xuất từ Google Calendar hoặc cổng thông tin trường) thành các buổi lặp hằng tuần.
import { keyOf, minOf, wd } from '../data/day';
import { type CalEvent, makeEvent } from '../data/models';

const byDay: Record<string, number> = { MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6, SU: 7 };

function dt(v?: string): Date | null {
  const m = v?.match(/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)\d\d(Z)?)?/);
  if (!m) return null;
  const [y, mo, d, h, mi] = [m[1], m[2], m[3], m[4] ?? 0, m[5] ?? 0].map(Number);
  return m[6] ? new Date(Date.UTC(y, mo - 1, d, h, mi)) : new Date(y, mo - 1, d, h, mi);
}
const text = (s = '') => s.replace(/\\n/gi, ' ').replace(/\\([,;\\])/g, '$1').trim();

export function parseIcs(raw: string): CalEvent[] {
  const lines = raw.replace(/\r\n?/g, '\n').replace(/\n[ \t]/g, '').split('\n');
  const out: CalEvent[] = [];
  let cur: Record<string, string> | null = null;
  for (const l of lines) {
    if (l === 'BEGIN:VEVENT') cur = {};
    else if (l === 'END:VEVENT' && cur) {
      const e = toEvent(cur);
      if (e) out.push(e);
      cur = null;
    } else if (cur) {
      const i = l.indexOf(':');
      if (i > 0) cur[l.slice(0, i).split(';')[0]] ??= l.slice(i + 1);
    }
  }
  return out;
}

function toEvent(m: Record<string, string>): CalEvent | null {
  const s = dt(m.DTSTART);
  // Sự kiện cả ngày (chỉ có ngày, không có giờ) không phải giờ bận: bỏ qua.
  if (!s || !m.DTSTART.includes('T')) return null;
  const e = dt(m.DTEND) ?? new Date(s.getTime() + 3600e3);
  const rule = Object.fromEntries((m.RRULE ?? '').split(';').filter((p) => p.includes('=')).map((p) => p.split('='))) as Record<string, string>;
  const weekly = rule.FREQ === 'WEEKLY';
  const until = dt(rule.UNTIL);
  const start = minOf(s);
  let end = minOf(e);
  if (end <= start) end = 1440; // qua nửa đêm: tính tới 24:00
  return makeEvent({
    title: text(m.SUMMARY) || 'Lịch',
    days: weekly ? (rule.BYDAY?.split(',').map((d) => byDay[d.replace(/[-\d]/g, '')]).filter(Boolean) ?? [wd(s)]) : [],
    dateKey: weekly ? null : keyOf(s),
    start,
    end,
    place: text(m.LOCATION),
    fromKey: weekly ? keyOf(s) : null,
    untilKey: until && weekly ? keyOf(until) : null,
  });
}
