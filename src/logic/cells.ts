// Đồng bộ tài khoản: trải trạng thái thành các ô nhỏ "đường dẫn -> [mốc sửa, giá trị]", rồi gộp theo từng ô.
// Phải khớp từng chữ với lib/logic/cells.dart của app; test/sync-cases.json là ca thử chung.
// Không có ở đây nghĩa là không rời máy: tâm trạng, trang bị chặn, quyền thông báo, sáng/tối, lịch sử xem clip.
import { type CalEvent, defaultProfile, type FocusLog, type Habit, makeEvent, makeHabit, newId, profileFrom, type Task } from '../data/models';
import type { AppState, Wear } from '../data/store';

export type Cell = [number, unknown]; // giá trị null = đã xoá
export type Cells = Record<string, Cell>;
/** Sổ ghi mốc của máy này, lưu cạnh dữ liệu. */
export interface Journal {
  device: string;
  owner: string | null; // uid của tài khoản mà dữ liệu trên máy thuộc về
  synced: boolean; // đã từng đồng bộ xong với tài khoản đó
  dirty: boolean; // có thay đổi chưa gửi lên
  cells: Cells;
}
export const newJournal = (): Journal => ({ device: newId(), owner: null, synced: false, dirty: false, cells: {} });

const local = new Set(['blocked', 'notifAllowed', 'themeMode', 'tourPending']);
const profileKeys = (Object.keys(defaultProfile) as (keyof typeof defaultProfile)[]).filter((k) => !local.has(k));
const free = ['day', 'gold']; // món ai cũng có
const deletable = /^(habits|ticks|counts|tasks|events|focus|owned|wear|perfect|paid|liked)\//; // loại lạ là của bản mới hơn: để yên
const tenth = (n: number) => Math.round(n * 10) / 10;

/** So giá trị, không kể thứ tự trường. */
export function same(a: unknown, b: unknown): boolean {
  if (a === b) return true;
  if (Array.isArray(a) || Array.isArray(b)) return Array.isArray(a) && Array.isArray(b) && a.length === b.length && a.every((x, i) => same(x, b[i]));
  if (!a || !b || typeof a !== 'object' || typeof b !== 'object') return false;
  const ka = Object.keys(a), kb = Object.keys(b);
  return ka.length === kb.length && ka.every((k) => k in b && same((a as Record<string, unknown>)[k], (b as Record<string, unknown>)[k]));
}

const utc = (t: string) => new Date(t).toISOString();
const flatHabit = ({ name, anchor, days, small, icon, autoFocus, startKey, archived, goal, unit }: Habit) => ({ name, anchor, days, small, icon, autoFocus, startKey, archived, goal, unit });
const flatTask = ({ title, dueKey, minutes, doneAt, goal = 1, unit = '', count = 0 }: Task) => ({
  title, dueKey, minutes: minutes ?? null, doneAt: doneAt ? utc(doneAt) : null, ...(goal > 1 ? { goal, unit, count } : {}),
});
const flatEvent = ({ title, kind, days, dateKey, start, end, place, fromKey, untilKey, skip, quiet, prep }: CalEvent) => ({
  title, kind, days, dateKey: dateKey ?? null, start, end, place, fromKey: fromKey ?? null, untilKey: untilKey ?? null, skip, quiet, prep,
});
const flatLog = ({ planned, done, label, pauses }: FocusLog) => ({ planned, done, label: label ?? '', pauses: pauses ?? 0 });

function flatten(s: AppState): Record<string, unknown> {
  const o: Record<string, unknown> = {};
  for (const k of profileKeys) o[`profile/${k}`] = s.profile[k];
  for (const h of s.habits) o[`habits/${h.id}`] = flatHabit(h);
  for (const [id, days] of Object.entries(s.ticks)) for (const d of days) o[`ticks/${id}/${d}`] = 1;
  for (const [id, c] of Object.entries(s.counts)) if (Object.keys(c).length) o[`counts/${id}`] = c;
  for (const t of s.tasks) o[`tasks/${t.id}`] = flatTask(t);
  for (const e of s.events) o[`events/${e.id}`] = flatEvent(e);
  for (const f of s.focusLogs) o[`focus/${utc(f.start)}`] = flatLog(f);
  for (const id of s.owned) if (!free.includes(id)) o[`owned/${id}`] = 1;
  for (const [slot, id] of Object.entries(s.wear)) if (id) o[`wear/${slot}`] = id;
  o.scene = s.scene;
  for (const d of s.perfectPaid) o[`perfect/${d}`] = 1;
  for (const d of s.focusPaid) o[`paid/${d}`] = 1;
  for (const id of s.clips.liked) o[`liked/${id}`] = 1;
  return o;
}
const isDefault = (p: string, v: unknown) => (p === 'scene' ? v === 'day' : p.startsWith('profile/') && same(v, defaultProfile[p.slice(8) as keyof typeof defaultProfile]));

/** Ngọc trai: mỗi máy giữ một ô riêng, tổng là cộng mọi máy. Nhờ vậy hai máy cùng kiếm thì cộng dồn. */
const pearlSum = (c: Cells) => Object.entries(c).reduce((a, [p, [, v]]) => (p.startsWith('pearls/') && typeof v === 'number' ? a + v : a), 0);
export const pearlTotal = (c: Cells) => Math.max(0, tenth(pearlSum(c)));

/** Chấm mốc cho những gì vừa đổi trên máy này. Trả về true nếu có thay đổi. */
export function touch(j: Journal, s: AppState, now: number): boolean {
  let hit = false;
  const put = (p: string, v: unknown) => {
    j.cells[p] = [Math.max(now, (j.cells[p]?.[0] ?? 0) + 1), structuredClone(v)];
    hit = true;
  };
  const flat = flatten(s);
  for (const [p, v] of Object.entries(flat)) {
    const c = j.cells[p];
    if (c ? !same(c[1], v) : !isDefault(p, v)) put(p, v);
  }
  for (const [p, c] of Object.entries(j.cells)) if (c[1] !== null && !(p in flat) && deletable.test(p)) put(p, null);
  if (tenth(s.pearls) !== pearlTotal(j.cells)) {
    const p = `pearls/${j.device}`;
    put(p, tenth(Number(j.cells[p]?.[1] ?? 0) + s.pearls - pearlSum(j.cells)));
  }
  if (hit) j.dirty = true;
  return hit;
}

/** Nhận các ô từ máy chủ vào `mine`. Mốc lớn hơn thắng; bằng nhau thì theo máy chủ. */
export function merge(mine: Cells, remote: Cells): boolean {
  let won = false;
  for (const [p, r] of Object.entries(remote)) {
    const m = mine[p];
    if (m && (m[0] > r[0] || (m[0] === r[0] && same(m[1], r[1])))) continue;
    mine[p] = r;
    won = true;
  }
  return won;
}

/** Đưa các ô vào trạng thái. Mục không đổi thì giữ nguyên đối tượng cũ để màn đang mở không bị hụt. */
export function applyCells(s: AppState, cells: Cells) {
  const groups: Record<string, Map<string, unknown>> = {};
  for (const [p, [, v]] of Object.entries(cells)) {
    if (v === null) continue;
    const i = p.indexOf('/');
    (groups[i < 0 ? p : p.slice(0, i)] ??= new Map()).set(i < 0 ? '' : p.slice(i + 1), v);
  }
  const g = (k: string) => groups[k] ?? new Map<string, unknown>();
  const ids = (k: string) => [...g(k).keys()];
  function list<T>(old: T[], key: string, id: (x: T) => string, flat: (x: T) => unknown, make: (id: string, v: never) => T): T[] {
    const left = new Map(g(key));
    const build = (k: string, v: unknown) => {
      if (!v || typeof v !== 'object') throw new Error(`Ô hỏng: ${key}/${k}`);
      return make(k, v as never);
    };
    const out: T[] = [];
    for (const x of old) {
      const v = left.get(id(x));
      if (v !== undefined) out.push(same(flat(x), v) ? x : build(id(x), v));
      left.delete(id(x));
    }
    for (const [k, v] of left) out.push(build(k, v));
    return out;
  }
  const ticks: Record<string, string[]> = {};
  for (const p of ids('ticks').sort()) (ticks[p.slice(0, -11)] ??= []).push(p.slice(-10)); // ticks/{id}/{yyyy-mm-dd}
  // Dựng xong hết rồi mới gán: một ô hỏng thì trạng thái cũ còn nguyên.
  Object.assign(s, {
    profile: profileFrom({ ...s.profile, ...Object.fromEntries([...g('profile')].filter(([k]) => !local.has(k))) }),
    habits: list(s.habits, 'habits', (h) => h.id, flatHabit, (id, v: Habit) => makeHabit({ ...v, id })),
    tasks: list(s.tasks, 'tasks', (t) => t.id, flatTask, (id, v: Task) => ({ ...v, id })),
    events: list(s.events, 'events', (e) => e.id, flatEvent, (id, v: CalEvent) => makeEvent({ ...v, id })),
    focusLogs: list(s.focusLogs, 'focus', (f) => utc(f.start), flatLog, (start, v: FocusLog) => ({ ...v, start })).sort((a, b) => +new Date(a.start) - +new Date(b.start)),
    ticks,
    counts: structuredClone(Object.fromEntries(g('counts'))) as AppState['counts'],
    owned: [...free, ...ids('owned')],
    wear: Object.fromEntries(g('wear')) as Wear,
    scene: (g('scene').get('') as string) ?? 'day',
    perfectPaid: ids('perfect').sort(),
    focusPaid: ids('paid').sort(),
    pearls: pearlTotal(cells),
  } satisfies Partial<AppState>);
  s.clips.liked = ids('liked');
}

/** Tài liệu chứa ô này trên máy chủ. Chia theo năm để không tài liệu nào chạm trần 1 MiB. */
export function partOf(path: string): string {
  const k = path.slice(0, path.indexOf('/'));
  if (k === 'tasks') return 'tasks';
  if (k === 'ticks') return `y${path.slice(-10, -6)}`;
  if (k === 'focus' || k === 'perfect' || k === 'paid') return `y${path.slice(k.length + 1, k.length + 5)}`;
  return 'main';
}

const records = /^(habits|tasks|events|ticks|focus|pearls|owned)\//;
/** Có gì đáng giữ không: đã làm bộ câu hỏi, hoặc có ít nhất một mục. */
export const hasData = (c: Cells) => Object.entries(c).some(([p, [, v]]) => v !== null && (records.test(p) || (p === 'profile/onboarded' && v === true)));

/** Hai bên có mục trùng mã: máy này từng nhập file xuất từ máy kia, nên là bản chép chứ không phải dữ liệu riêng. */
export const isCopy = (a: Cells, b: Cells) => Object.keys(a).some((p) => /^(habits|tasks|events|focus)\//.test(p) && p in b);

/** Gộp dữ liệu của khách (hoặc của tài khoản khác) với dữ liệu của tài khoản. Xong phải đưa j.cells vào trạng thái ngay. */
export function adoptGuest(j: Journal, remote: Cells) {
  // Bản chép thì chỉ tính phần ngọc trai hơn, không cộng hai lần.
  const total = Math.max(0, tenth(pearlTotal(j.cells) - (isCopy(j.cells, remote) ? pearlTotal(remote) : 0)));
  j.device = newId();
  for (const [p, c] of Object.entries(j.cells)) {
    if (c[1] === null || p.startsWith('pearls/')) delete j.cells[p];
    else if (p === 'scene' || /^(profile|wear)\//.test(p)) c[0] = 1; // hồ sơ, đồ đang đeo: của tài khoản được ưu tiên
  }
  if (total) j.cells[`pearls/${j.device}`] = [1, total];
  merge(j.cells, remote);
  j.owner = null;
  j.synced = false;
  j.dirty = true;
}
