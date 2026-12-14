// Số liệu cho Phân tích: chỉ tính ngày đã qua (và hôm nay), chỉ các thói quen đến hạn ngày đó.
import { addDays, dayDiff, dayOf, keyOf, parseKey, wd, weekdayLong } from '../data/day';
import type { Habit } from '../data/models';
import type { AppState } from '../data/store';

export interface DayStat {
  day: Date;
  due: number;
  done: number;
}
export interface HabitStat {
  habit: Habit;
  due: number;
  done: number;
  missedWeekend: number;
  rate: number;
}
export interface RangeStat {
  days: DayStat[];
  habits: HabitStat[];
  focusMinutes: number;
  due: number;
  done: number;
  rate: number;
  perfect: number;
  longestStreak: number;
}

export const rateOf = (ds: { due: number; done: number }[]) => {
  const due = ds.reduce((a, d) => a + d.due, 0);
  const done = ds.reduce((a, d) => a + d.done, 0);
  return { due, done, rate: due ? done / due : 0 };
};

export function statRange(s: AppState, from: Date, to: Date): RangeStat {
  const last = to > s.today ? s.today : to;
  const days: DayStat[] = [];
  const hs = new Map<string, HabitStat>();
  for (let d = from; d <= last; d = addDays(d, 1)) {
    const k = keyOf(d);
    let due = 0;
    let done = 0;
    for (const h of s.habits) {
      if (!h.days.includes(wd(d)) || k < h.startKey) continue;
      if (h.archived && !s.ticks[h.id]?.length) continue;
      const e = hs.get(h.id) ?? { habit: h, due: 0, done: 0, missedWeekend: 0, rate: 0 };
      hs.set(h.id, e);
      due++;
      e.due++;
      if (s.isTicked(h, k)) {
        done++;
        e.done++;
      } else if (wd(d) >= 6) e.missedWeekend++;
      e.rate = e.done / e.due;
    }
    days.push({ day: d, due, done });
  }
  let best = 0;
  let cur = 0;
  for (const d of days) {
    if (!d.due) continue;
    cur = d.done ? cur + 1 : 0;
    best = Math.max(best, cur);
  }
  const focusMinutes = s.focusLogs
    .filter((l) => {
      const d = dayOf(new Date(l.start));
      return d >= from && d <= last;
    })
    .reduce((a, l) => a + l.done, 0);
  return {
    days,
    habits: [...hs.values()].sort((a, b) => b.rate - a.rate),
    focusMinutes,
    ...rateOf(days),
    perfect: days.filter((d) => d.due && d.due === d.done).length,
    longestStreak: best,
  };
}

/** Chuỗi ngày liên tiếp tới hôm nay (hôm nay chưa tick thì tính tới hôm qua). */
export function currentStreak(s: AppState) {
  const ds = statRange(s, addDays(s.today, -366), s.today).days.filter((d) => d.due).reverse();
  if (ds.length && !ds[0].done && keyOf(ds[0].day) === s.todayK) ds.shift();
  const i = ds.findIndex((d) => !d.done);
  return i < 0 ? ds.length : i;
}

/** Số ngày đã có dữ liệu (từ thói quen đầu tiên). Dizzy chỉ nhận xét khi đủ 14 ngày. */
export function daysTracked(s: AppState) {
  if (!s.habits.length) return 0;
  return dayDiff(s.today, parseKey(s.habits.map((h) => h.startKey).sort()[0])) + 1;
}

export const pct = (r: number) => `${Math.round(r * 100)}%`;
export const hours = (min: number) => (min / 60).toFixed(1).replace('.0', '').replace('.', ',');

/** Nhận xét ngắn, chỉ dựa trên số liệu thật. */
export function comments(r: RangeStat, todayK = ''): string[] {
  const out: string[] = [];
  // Hôm nay chưa xong thì chưa tính là hụt.
  const past = r.days.filter((d) => keyOf(d.day) !== todayK || d.done === d.due);
  const byWd = [1, 2, 3, 4, 5, 6, 7].map((w) => ({ w, ...rateOf(past.filter((d) => wd(d.day) === w)) })).filter((x) => x.due);
  if (byWd.length >= 4) {
    byWd.sort((a, b) => b.rate - a.rate);
    const best = byWd[0];
    const worst = byWd[byWd.length - 1];
    if (best.rate - worst.rate >= 0.2) {
      out.push(`Bạn làm tốt nhất vào ${weekdayLong[best.w - 1]} (${pct(best.rate)}).`);
      out.push(`Hay hụt vào ${weekdayLong[worst.w - 1]} (chỉ ${pct(worst.rate)}).`);
    } else out.push(`Các ngày trong tuần khá đều nhau, quanh ${pct(r.rate)}. Giữ nhịp này nhé.`);
  }
  const top = r.habits[0];
  const low = r.habits[r.habits.length - 1];
  if (top && top.rate >= 0.7) out.push(`${top.habit.name} đạt ${pct(top.rate)} (${top.done}/${top.due} ngày). Thói quen vững nhất của bạn.`);
  if (low && low !== top && low.rate < 0.6) out.push(`${low.habit.name} mới đạt ${pct(low.rate)} (${low.done}/${low.due} ngày).`);
  return out;
}

/** Gợi ý cho thói quen yếu nhất: bỏ cuối tuần nếu hụt chủ yếu vào cuối tuần, hoặc dùng bản nhỏ. */
export function suggestion(r: RangeStat): { habit: Habit; text: string; weekdaysOnly: boolean } | null {
  const low = r.habits[r.habits.length - 1];
  if (r.habits.length < 2 || low.rate >= 0.6 || low.habit.archived) return null;
  const missed = low.due - low.done;
  const h = low.habit;
  if (missed && low.missedWeekend / missed >= 0.6 && h.days.length === 7)
    return { habit: h, weekdaysOnly: true, text: `chỉ đặt ${h.name} vào ngày thường để giữ chuỗi, đỡ nản.` };
  if (h.small) return { habit: h, weekdaysOnly: false, text: `hôm bận, làm bản nhỏ “${h.small}” cho ${h.name} cũng được tick.` };
  return { habit: h, weekdaysOnly: false, text: `thêm bản nhỏ cho ${h.name} (ví dụ 10 phút) để ngày bận vẫn giữ được.` };
}
