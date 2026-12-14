// Lịch nhắc của Dizzy.
//
// - Giờ trống = khoảng giữa các lịch bận, dài ít nhất 20 phút, trước 22:00. Nhắc ở đầu khoảng trống.
// - Mức Nhẹ, Vừa, Gắt: cách nhau 60, 30, 15 phút; tối đa 3, 6, 10 lần mỗi ngày.
// - Tối đa 3 bước (nhắc nhẹ → động lực kèm 1 clip → dời hay làm bản nhỏ) rồi dừng.
// - Việc còn lại chiếm quá 80% giờ trống: gộp thành 1 lời nhắc.
// - 22:00 đến 07:00 im lặng. Không nhắc khi đang Focus hay trong lịch bận.
//
// Trang web chỉ nhắc được khi còn mở (kể cả chạy nền ở tab khác): không có máy chủ nào gửi thay.
import { hhmm, isQuiet, keyOf, minOf } from '../data/day';
import { levelGap, levelMax } from '../data/options';
import type { AppState, Sent } from '../data/store';
import { step1, step2, step3, summary } from './voice';

export type Payload = 'home' | 'clip' | 'small' | 'mood' | 'focus';
export interface Planned {
  id: string; // "task" cho lời nhắc theo bước; còn lại là lời nhắc một lần
  at: number; // phút trong ngày
  body: string;
  payload: Payload;
  step?: number;
  open?: number; // còn bao nhiêu việc
  later?: number; // bước 3: giờ đề nghị dời tới
}

const freshSent = (key: string): Sent => ({ key, count: 0, step: 0, lastAt: -9999, ids: [] });
export const sentToday = (s: AppState) => (s.sent?.key === s.todayK ? s.sent : freshSent(s.todayK));

/** Hàm thuần: các lời nhắc còn lại của hôm nay tính từ phút nowMin, để test và để màn Lịch hiển thị. */
export function planDay(s: AppState, { nowMin, sent = sentToday(s), inFocus = false }: { nowMin?: number; sent?: Sent; inFocus?: boolean } = {}): Planned[] {
  const real = s.now();
  // Từ 00:00 đến 02:59 vẫn là ngày hôm trước: coi như đã qua 24:00.
  const now = nowMin ?? minOf(real) + (keyOf(real) === s.todayK ? 0 : 1440);
  const p = s.profile;
  const tone = s.toneToday;
  const day = s.today;
  const out: Planned[] = [];
  const once = (x: Planned) => {
    if (x.at > now && !sent.ids.includes(x.id)) out.push(x);
  };

  // Hỏi tâm trạng lúc 07:00, hoặc ngay khi lịch bận lúc 07:00 kết thúc.
  if (p.moodAsk && !s.moods[s.yesterdayK]) {
    let m = 7 * 60;
    for (const e of s.eventsOn(day)) if (e.start <= m && e.end > m) m = e.end;
    once({ id: 'mood', at: m, body: `Chào buổi sáng${p.name && ` ${p.name}`} ☀️ Ngày hôm qua của bạn như thế nào?`, payload: 'mood' });
  }
  if (p.prepReminder)
    for (const e of s.eventsOn(day)) {
      const m = e.start - 15;
      if (e.prep && !isQuiet(m)) once({ id: `prep:${e.id}`, at: m, body: `15 phút nữa: ${e.title}${e.place && ` · ${e.place}`}`, payload: 'home' });
    }
  if (p.daySummary) once({ id: 'summary', at: 21 * 60, body: summary(tone, s.todayDone, s.todayTotal), payload: 'home' });

  const openHabits = s.todayHabits.filter((h) => !s.isTicked(h));
  const open = [...s.openTasks.map((t) => t.title), ...openHabits.map((h) => h.name)];
  const sorted = () => out.sort((a, b) => a.at - b.at);
  if (!p.freeSlotReminders || inFocus || !open.length) return sorted();

  if (sent.later) once({ id: 'later', at: sent.later, open: open.length, body: `Tới giờ bạn hẹn rồi: ${open[0]}. Làm 10 phút thôi cũng được nè.`, payload: 'small' });

  const gap = levelGap[s.levelToday];
  const maxN = levelMax[s.levelToday];
  const slots = s.freeSlots(day).filter((x) => x[1] > now + 5);
  const freeLeft = slots.reduce((a, [st, en]) => a + en - Math.max(st, now), 0);
  const need = s.openTasks.reduce((a, t) => a + (t.minutes ?? 30), 0) + openHabits.length * 20;
  if (freeLeft > 0 && need > freeLeft * 0.8 && open.length > 2) {
    const at = slots[0][0] < now ? now + 5 : slots[0][0];
    if (!sent.count)
      out.push({ id: 'task', step: 2, at, open: open.length, body: `Hôm nay còn ${open.length} việc mà không nhiều giờ. Chọn 1 việc quan trọng nhất nhé.`, payload: 'home' });
    return sorted();
  }

  let { count, step, lastAt } = sent;
  // Vừa hỏi tâm trạng thì chờ một nhịp rồi mới nhắc việc.
  lastAt = Math.max(lastAt, out.find((x) => x.id === 'mood')?.at ?? lastAt);
  for (const [start, end] of slots) {
    let m = Math.max(start < now ? now + 5 : start, lastAt + gap);
    while (m + 10 <= end && count < maxN && step < 3 && !isQuiet(m)) {
      const later = Math.floor((end + 30) / 30) * 30;
      const [body, payload]: [string, Payload] =
        step === 0 ? [step1(tone, open.length, open, hhmm(end)), 'home'] : step === 1 ? [step2(tone, p.pledge), 'clip'] : [step3(tone, open[0], isQuiet(later) ? 'mai' : hhmm(later)), 'small'];
      out.push({ id: 'task', step, at: m, open: open.length, body, payload, later: step === 2 && !isQuiet(later) ? later : undefined });
      count++;
      step++;
      lastAt = m;
      m += gap;
    }
  }
  return sorted();
}

/** Ghi lại lời nhắc vừa gửi. */
export function markSent(s: AppState, x: Planned) {
  const sent = sentToday(s);
  s.sent = x.id === 'task' ? { ...sent, count: sent.count + 1, step: (x.step ?? 0) + 1, lastAt: minOf(s.now()) } : { ...sent, ids: [...sent.ids, x.id] };
  s.changed();
}
