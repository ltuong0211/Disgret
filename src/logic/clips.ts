// Thư viện clip và thuật toán gợi ý (chuyển nguyên từ bản mobile).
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
import raw from '../data/clips.json';
import type { Profile } from '../data/models';
import { formats, labelOf, motives, themes } from '../data/options';

export interface Clip {
  id: string;
  file: string;
  title: string;
  author: string;
  theme: string;
  sport: string | null;
  motive: string[];
  format: string;
  energy: string;
  need: string;
  lang: string;
  sec: number;
  moment: string[];
  flags: string[];
}
// Video nằm trên kho mạng, không nằm trong app. Danh mục đóng gói sẵn dùng cho tới khi nhận được danh mục mới (catalog.ts).
export let library = raw.clips as unknown as Clip[];
let base = 'https://disgret-video.web.app/';
let byId = new Map(library.map((c) => [c.id, c]));
export function useCatalog(c: { base: string; clips: Clip[] }) {
  library = c.clips;
  base = c.base;
  byId = new Map(library.map((x) => [x.id, x]));
}
export const clipUrl = (c: Clip) => base + c.file;
export const clipMeta = (c: Clip) => `${labelOf(themes, c.theme)} · ${labelOf(formats, c.format)} · ${c.sec} giây`;

/** Vì sao Dizzy chọn clip này, nói bằng lựa chọn của người dùng. */
export function clipWhy(c: Clip, p: Profile) {
  const m = c.motive.find((x) => p.motives.includes(x));
  if (m) return `Vì bạn chọn: ${labelOf(motives, m)}`;
  if (p.themes.includes(c.theme)) return `Vì bạn thích: ${labelOf(themes, c.theme)}`;
  if (p.formats.includes(c.format)) return `Vì bạn thích: ${labelOf(formats, c.format)}`;
  return 'Dizzy thử một clip mới cho bạn';
}

/** Trạng thái gợi ý được lưu lại: túi, lịch sử xem, trọng số học được, clip thả tim. */
export interface ClipState {
  bag: string[];
  history: [number, string][];
  affinity: Record<string, number>;
  liked: string[];
  pinnedDay: Record<string, string>;
}
export const clipStateFrom = (j: Partial<ClipState> = {}): ClipState => ({
  bag: j.bag ?? [], history: j.history ?? [], affinity: j.affinity ?? {}, liked: j.liked ?? [], pinnedDay: j.pinnedDay ?? {},
});

export type ClipCtx = 'focus' | 'notif';
export type Signal = 'done' | 'heart' | 'unheart' | 'focus' | 'skip';
const delta: Record<Signal, number> = { done: 0.2, heart: 0.6, unheart: -0.6, focus: 0.4, skip: -0.3 };
const langSets: Record<string, string[]> = { vi: ['vi', 'vi_sub'], vi_en: ['vi', 'vi_sub', 'en'], any: ['vi', 'vi_sub', 'en', 'other'] };
const topK = 24, tau = 2, recentN = 40, recentMs = 72 * 3600e3, refill = 0.25;

function energyFit(c: Clip, p: Profile, mood: number | null) {
  if (mood != null && mood <= 2) return c.energy === 'intense' ? -2 : 1;
  if (p.energy === 'mood') return mood != null && mood >= 4 && c.energy !== 'calm' ? 1 : 0;
  if (c.energy === p.energy) return 1;
  return c.energy !== 'warm' && p.energy !== 'warm' ? -1 : 0;
}

function allowed(c: Clip, p: Profile, mood: number | null, ctx: ClipCtx, maxLen = p.maxLen) {
  if (!(langSets[p.lang] ?? langSets.any).includes(c.lang)) return false;
  if (c.flags.some((f) => p.never.includes(f))) return false;
  if (mood != null && mood <= 2 && c.flags.some((f) => f === 'heavy_sad' || f === 'loud')) return false;
  return c.sec <= (ctx === 'focus' ? maxLen : 45);
}

export function score(c: Clip, p: Profile, mood: number | null, ctx: ClipCtx, st: ClipState) {
  let s = 3 * Math.min(2, c.motive.filter((m) => p.motives.includes(m)).length);
  if (p.themes.includes(c.theme)) s += c.theme === 'sport' && p.sports.length && !p.sports.includes(c.sport ?? '') ? 1 : 2;
  if (p.formats.includes(c.format)) s += 2;
  s += 2 * energyFit(c, p, mood);
  const need = mood != null && mood <= 2 ? 'comfort' : mood != null && mood >= 4 ? 'push' : p.need;
  if (c.need === need || c.need === 'both') s += 1;
  if (c.moment.includes(ctx === 'focus' ? 'start' : 'distracted')) s += 1;
  for (const k of keysOf(c)) s += st.affinity[k] ?? 0;
  return s;
}
const keysOf = (c: Clip) => [`theme:${c.theme}`, `format:${c.format}`, `energy:${c.energy}`, ...(c.author !== '—' ? [`author:${c.author}`] : [])];

interface PickOpts {
  mood?: number | null;
  ctx?: ClipCtx;
  now?: Date;
  rng?: () => number;
}

/** Bốc n clip mới và ghi vào lịch sử xem. */
export function pickClips(st: ClipState, n: number, p: Profile, { mood = null, ctx = 'focus', now = new Date(), rng = Math.random }: PickOpts = {}): Clip[] {
  let pool = library.filter((c) => allowed(c, p, mood, ctx));
  // Quá ít clip với bộ lọc độ dài: nới độ dài trước, không bao giờ nới "Không muốn thấy".
  if (pool.length < 12 && ctx === 'focus') pool = library.filter((c) => allowed(c, p, mood, ctx, 999));
  if (!pool.length) return [];
  const ids = new Set(pool.map((c) => c.id));
  let bag = new Set(st.bag.filter((id) => ids.has(id)));
  if (bag.size < Math.max(n, refill * ids.size)) bag = new Set(ids);

  const t = now.getTime();
  const rn = Math.min(recentN, Math.floor(ids.size * 0.6));
  const recent = new Set([...(rn ? st.history.slice(-rn) : []), ...st.history.filter((h) => t - h[0] < recentMs)].map((h) => h[1]));
  let cand = [...bag].filter((id) => !recent.has(id)).map((id) => byId.get(id)!);
  if (cand.length < n) cand = [...bag].map((id) => byId.get(id)!);

  const sc = new Map(cand.map((c) => [c.id, score(c, p, mood, ctx, st)]));
  const top = [...cand].sort((a, b) => sc.get(b.id)! - sc.get(a.id)!).slice(0, topK);
  const out: Clip[] = [];
  const take = (c: Clip) => {
    out.push(c);
    const i = top.indexOf(c);
    if (i >= 0) top.splice(i, 1);
  };
  const day = now.toDateString();
  if (ctx === 'focus') {
    const liked = cand.filter((c) => st.liked.includes(c.id) && st.pinnedDay[c.id] !== day);
    if (liked.length) {
      const c = liked[Math.floor(rng() * liked.length)];
      st.pinnedDay[c.id] = day;
      take(c);
    }
  }
  while (top.length && out.length < n) {
    const ws = top.map((c) => Math.exp(sc.get(c.id)! / tau) * (out.some((o) => o.theme === c.theme || (o.author !== '—' && o.author === c.author)) ? 0.25 : 1));
    let r = rng() * ws.reduce((a, b) => a + b, 0);
    let i = 0;
    while (i < ws.length - 1 && (r -= ws[i]) > 0) i++;
    take(top[i]);
  }
  for (const c of out) {
    bag.delete(c.id);
    st.history.push([t, c.id]);
  }
  st.bag = [...bag];
  st.history = st.history.slice(-600);
  return out;
}

/** Hành vi khi xem chỉnh trọng số theme, format, energy và tác giả, mỗi trọng số kẹp trong [−2, 2]. */
export function feedback(st: ClipState, c: Clip, s: Signal) {
  for (const k of keysOf(c)) st.affinity[k] = Math.max(-2, Math.min(2, (st.affinity[k] ?? 0) + delta[s]));
  if (s === 'heart' && !st.liked.includes(c.id)) st.liked.push(c.id);
  if (s === 'unheart') st.liked = st.liked.filter((id) => id !== c.id);
}
