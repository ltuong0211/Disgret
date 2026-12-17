// Trạng thái toàn app. Lưu một chuỗi JSON trong localStorage của trình duyệt, ghi lại sau mỗi thay đổi.
import { useSyncExternalStore } from 'react';
import { applyCells, type Cells, type Journal, newJournal, touch } from '../logic/cells';
import { type ClipState, clipStateFrom } from '../logic/clips';
import { addDays, dayOf, keyOf, minOf, quietEnd, quietStart, wd } from './day';
import { type CalEvent, type FocusLog, type Habit, type Mood, type Task, defaultProfile, makeEvent, makeHabit, type Profile, profileFrom } from './models';
import { habitPresets, pearlRule } from './options';

export interface ShopItem {
  id: string;
  name: string;
  price: number;
  slot?: 'hat' | 'eyes' | 'neck' | 'lure'; // không có = cảnh quan
  sub?: string;
}
const acc = (id: string, name: string, price: number, slot: ShopItem['slot']): ShopItem => ({ id, name, price, slot });
const scn = (id: string, name: string, price: number, sub: string): ShopItem => ({ id, name, price, sub });
export const slotNames = { hat: 'Mũ', eyes: 'Kính', neck: 'Cổ', lure: 'Đèn' };
export const shopItems: ShopItem[] = [
  acc('bow', 'Nơ hồng', 15, 'hat'), acc('sailor', 'Nón thuỷ thủ', 20, 'hat'), acc('beanie', 'Mũ len', 25, 'hat'), acc('nonla', 'Nón lá', 30, 'hat'),
  acc('phones', 'Tai nghe', 35, 'hat'), acc('crown', 'Vương miện san hô', 40, 'hat'), acc('grad', 'Mũ tốt nghiệp', 50, 'hat'),
  acc('goggles', 'Kính bơi', 20, 'eyes'), acc('round', 'Kính tròn học bá', 20, 'eyes'), acc('shades', 'Kính râm', 30, 'eyes'),
  acc('bowtie', 'Nơ cổ', 15, 'neck'), acc('scarf', 'Khăn len', 25, 'neck'), acc('pearl', 'Chuỗi ngọc trai', 45, 'neck'),
  acc('gold', 'Đèn vàng', 0, 'lure'), acc('coral', 'Đèn san hô', 25, 'lure'), acc('jade', 'Đèn ngọc bích', 25, 'lure'), acc('violet', 'Đèn tím', 25, 'lure'),
  scn('day', 'Biển ban ngày', 0, 'Mặc định'), scn('night', 'Biển đêm', 30, 'Trăng, sao, ngọc trai sáng'), scn('rain', 'Mưa rào', 30, 'Mây xám, mưa lất phất'),
  scn('sunset', 'Hoàng hôn', 35, 'Mặt trời soi bóng trên sóng'), scn('forest', 'Rừng sương', 40, 'Nền dịu cho khoảng dừng'),
  scn('reef', 'Rạn san hô', 45, 'Tia nắng, san hô, bong bóng'), scn('tet', 'Xuân về', 50, 'Cành mai vàng, đèn lồng đỏ'),
  scn('aurora', 'Cực quang', 60, 'Dải sáng xanh tím trên núi băng'),
];
export const scenes = shopItems.filter((i) => !i.slot);
export type Wear = Partial<Record<'hat' | 'eyes' | 'neck' | 'lure', string>>;

/** Lời nhắc đã gửi trong ngày, để tải lại trang không nhắc lại từ đầu. */
export interface Sent {
  key: string;
  count: number;
  step: number;
  lastAt: number; // phút trong ngày
  ids: string[]; // lời nhắc một lần: tổng kết, chuẩn bị lịch, hỏi tâm trạng
  later?: number; // người dùng bấm "Dời": nhắc lại một lần vào phút này
}

const KEY = 'disgret';
type Json = Record<string, unknown>;
const obj = (v: unknown) => (v && typeof v === 'object' && !Array.isArray(v) ? v : {}) as Json;
const arr = <T,>(v: unknown) => (Array.isArray(v) ? v : []) as T[];

export class AppState {
  constructor(
    readonly now: () => Date = () => new Date(),
    private persist = true,
  ) {}

  profile: Profile = structuredClone(defaultProfile);
  habits: Habit[] = [];
  ticks: Record<string, string[]> = {}; // habitId -> dayKeys đã xong
  counts: Record<string, Record<string, number>> = {}; // habitId -> dayKey -> số lần đã làm (thói quen đếm, chưa đủ)
  tasks: Task[] = [];
  events: CalEvent[] = [];
  moods: Record<string, Mood> = {}; // dayKey của ngày được chấm (hôm qua)
  focusLogs: FocusLog[] = [];
  pauseLog: string[] = [];
  pearls = 0;
  owned: string[] = ['day', 'gold'];
  wear: Wear = {};
  scene = 'day';
  perfectPaid: string[] = [];
  focusPaid: string[] = []; // dayKeys đã thưởng đủ phút Focus
  moodPromptShownKey: string | null = null;
  clips: ClipState = clipStateFrom();
  sent: Sent | null = null;
  /** Sổ ghi mốc để đồng bộ tài khoản, lưu chung một lần ghi với dữ liệu nên không bao giờ lệch nhau. */
  journal: Journal = newJournal();
  /** Gọi sau mỗi lần sửa có gì đó cần đồng bộ (không gọi khi nhận dữ liệu từ tài khoản). */
  afterChange?: () => void;

  // ---------- Lưu, tải, báo thay đổi ----------

  version = 0;
  saveFailed = false;
  private subs = new Set<() => void>();
  subscribe = (f: () => void) => {
    this.subs.add(f);
    return () => void this.subs.delete(f);
  };
  getVersion = () => this.version;
  notify() {
    this.version++;
    this.subs.forEach((f) => f());
  }

  load() {
    const raw = localStorage.getItem(KEY);
    if (!raw) return;
    try {
      this.restore(raw);
    } catch {
      localStorage.setItem(`${KEY}.broken`, raw); // hỏng: giữ bản sao rồi bắt đầu lại
    }
  }
  restore(raw: string) {
    const j = JSON.parse(raw);
    this.fromJson(j);
    this.journal = { ...newJournal(), ...j.sync };
  }

  changed() {
    const hit = touch(this.journal, this, this.now().getTime());
    this.save();
    this.notify();
    if (hit) this.afterChange?.();
  }

  /** Nhận dữ liệu đã gộp từ tài khoản. Có ô hỏng thì ném lỗi và không đổi gì trên máy. */
  receive(cells: Cells) {
    applyCells(this, cells);
    this.journal.cells = cells;
    this.save();
    this.notify();
  }

  /** Xoá dữ liệu khỏi máy này mà không xoá trên tài khoản. Giữ cài đặt riêng của máy. */
  forget() {
    const { blocked, notifAllowed, themeMode } = this.profile;
    this.fromJson({ profile: { blocked, notifAllowed, themeMode } });
    this.journal = newJournal();
    this.save();
    this.notify();
  }

  save() {
    if (this.persist) {
      try {
        localStorage.setItem(KEY, JSON.stringify({ ...this.toJson(), sync: this.journal }));
        this.saveFailed = false;
      } catch {
        this.saveFailed = true;
      }
    }
  }

  toJson() {
    const { profile, habits, ticks, counts, tasks, events, moods, focusLogs, pauseLog, pearls, owned, wear, scene, perfectPaid, focusPaid, moodPromptShownKey, clips, sent } = this;
    return { version: 1, profile, habits, ticks, counts, tasks, events, moods, focusLogs, pauseLog, pearls, owned, wear, scene, perfectPaid, focusPaid, moodPromptShownKey, clips, sent };
  }

  /** Nhận cả file .json xuất từ bản mobile. Ném lỗi nếu không phải dữ liệu DisGret. */
  fromJson(j: Json) {
    if (!j || typeof j !== 'object' || !j.profile || typeof j.profile !== 'object') throw new Error('Không phải dữ liệu DisGret');
    // Bản mobile lưu biểu tượng bằng mã số: tra lại theo tên gợi ý.
    const icon = (h: Habit) => (/^\d+$/.test(h.icon ?? '') ? (habitPresets.find((p) => p.name === h.name || (h.name === 'Uống 2L nước' && p.icon === 'water'))?.icon ?? 'check') : h.icon || 'check');
    // Dữ liệu cũ chưa có bộ đếm: thói quen uống nước mẫu chuyển thành 8 ly.
    const water = (h: Habit) => (h.goal === undefined && h.name === 'Uống 2L nước' ? { goal: 8, unit: 'ly' } : {});
    const habits = arr<Habit>(j.habits).map((h) => makeHabit({ ...h, ...water(h), icon: icon(h) }));
    const events = arr<CalEvent>(j.events).map(makeEvent);
    this.profile = profileFrom(j.profile as Json);
    this.habits = habits;
    this.ticks = obj(j.ticks) as Record<string, string[]>;
    this.counts = obj(j.counts) as Record<string, Record<string, number>>;
    this.tasks = arr<Task>(j.tasks);
    this.events = events;
    this.moods = obj(j.moods) as unknown as Record<string, Mood>;
    this.focusLogs = arr(j.focusLogs);
    this.pauseLog = arr(j.pauseLog);
    this.pearls = Number(j.pearls) || 0;
    this.owned = [...new Set([...arr<string>(j.owned), 'day', 'gold'])];
    this.wear = obj(j.wear) as Wear;
    this.scene = scenes.some((s) => s.id === j.scene) ? (j.scene as string) : 'day';
    this.perfectPaid = arr(j.perfectPaid);
    this.focusPaid = arr(j.focusPaid);
    this.moodPromptShownKey = (j.moodPromptShownKey as string) ?? null;
    this.clips = clipStateFrom(obj(j.clips));
    this.sent = (j.sent as Sent) ?? null;
  }

  wipe() {
    this.fromJson({ profile: {} });
    this.changed();
  }

  // ---------- Ngày, tâm trạng ----------

  get today() {
    return dayOf(this.now());
  }
  get todayK() {
    return keyOf(this.today);
  }
  get yesterdayK() {
    return keyOf(addDays(this.today, -1));
  }

  /** Điểm tâm trạng dùng cho hôm nay = điểm chấm cho ngày hôm qua (sáng hôm sau tính lại). */
  get moodToday(): number | null {
    return this.moods[this.yesterdayK]?.score ?? null;
  }
  get toneToday() {
    return (this.moodToday ?? 3) <= 2 ? 'gentle' : this.profile.tone;
  }
  get levelToday() {
    if ((this.moodToday ?? 3) > 2) return this.profile.level;
    return this.profile.level === 'hard' ? 'mid' : 'light';
  }

  /** Màn hỏi tâm trạng tự hiện ở lần mở đầu tiên trước 12:00, nếu chưa chấm. */
  get shouldAskMood() {
    const h = this.now().getHours();
    return this.profile.onboarded && this.profile.moodAsk && !this.moods[this.yesterdayK] && this.moodPromptShownKey !== this.todayK && h >= 7 && h < 12;
  }
  markMoodPromptShown() {
    this.moodPromptShownKey = this.todayK;
    this.changed();
  }
  setMood(dayKey: string, m: Mood) {
    this.moods[dayKey] = m;
    this.changed();
  }
  /** 3 sáng liền chấm Rất tệ hoặc Tệ. */
  get lowStreak3() {
    return [1, 2, 3].every((i) => (this.moods[keyOf(addDays(this.today, -i))]?.score ?? 5) <= 2);
  }

  // ---------- Thói quen ----------

  get activeHabits() {
    return this.habits.filter((h) => !h.archived);
  }
  habitDue(h: Habit, d: Date) {
    return !h.archived && h.days.includes(wd(d)) && keyOf(d) >= h.startKey;
  }
  get todayHabits() {
    return this.habits.filter((h) => this.habitDue(h, this.today));
  }
  isTicked(h: Habit, dayKey = this.todayK) {
    return this.ticks[h.id]?.includes(dayKey) ?? false;
  }
  /** Số lần đã làm trong ngày. Đã xong thì bằng đúng goal. */
  countOf(h: Habit, dayKey = this.todayK) {
    return this.isTicked(h, dayKey) ? h.goal : Math.min(h.goal, this.counts[h.id]?.[dayKey] ?? 0);
  }
  /** Chỉ tick được hôm nay. Ngày khoá lúc 03:00 sáng hôm sau.
   *  Thói quen đếm: mỗi lần bấm +1, đủ thì tính là xong; bấm khi đã đủ thì làm lại từ 0. */
  toggleHabit(h: Habit) {
    if (h.goal > 1) return this.setCount(h, this.isTicked(h) ? 0 : this.countOf(h) + 1);
    this.setCount(h, this.isTicked(h) ? 0 : 1);
  }
  /** Bớt 1 lần khi lỡ bấm nhầm. */
  undoCount(h: Habit) {
    this.setCount(h, this.countOf(h) - 1);
  }
  private setCount(h: Habit, n: number) {
    const k = this.todayK;
    n = Math.max(0, Math.min(h.goal, n));
    const was = this.isTicked(h);
    // Chỉ giữ số đếm của hôm nay, ngày cũ đã khoá.
    if (h.goal > 1) this.counts[h.id] = n && n < h.goal ? { [k]: n } : {};
    if (n >= h.goal && !was) {
      (this.ticks[h.id] ??= []).push(k);
      this.addPearls(pearlRule.tick);
      this.checkPerfect();
    } else if (n < h.goal && was) {
      this.ticks[h.id] = this.ticks[h.id].filter((x) => x !== k);
      this.addPearls(-pearlRule.tick);
    }
    this.changed();
  }
  saveHabit(h: Habit) {
    const i = this.habits.findIndex((x) => x.id === h.id);
    if (i < 0) this.habits.push(h);
    else this.habits[i] = h;
    this.changed();
  }

  // ---------- Việc lẻ ----------

  get todayTasks() {
    const k = this.todayK;
    return this.tasks
      .filter((t) => (t.doneAt ? keyOf(dayOf(new Date(t.doneAt))) === k : t.dueKey <= k))
      .sort((a, b) => Number(!!a.doneAt) - Number(!!b.doneAt) || a.dueKey.localeCompare(b.dueKey));
  }
  get openTasks() {
    return this.todayTasks.filter((t) => !t.doneAt);
  }
  addTask(t: Task) {
    this.tasks.push(t);
    this.changed();
  }
  /** Số lần đã làm của việc đếm. Đã xong thì bằng đúng goal. */
  taskCount(t: Task) {
    const goal = t.goal ?? 1;
    return t.doneAt ? goal : Math.min(goal, t.count ?? 0);
  }
  /** Việc đếm: mỗi lần bấm +1, đủ thì xong; bấm khi đã đủ thì làm lại từ 0. */
  toggleTask(t: Task) {
    this.setTaskCount(t, t.doneAt ? 0 : this.taskCount(t) + 1);
  }
  /** Bớt 1 lần khi lỡ bấm nhầm. */
  undoTask(t: Task) {
    this.setTaskCount(t, this.taskCount(t) - 1);
  }
  private setTaskCount(t: Task, n: number) {
    const goal = t.goal ?? 1;
    n = Math.max(0, Math.min(goal, n));
    if (goal > 1) t.count = n;
    if (n >= goal && !t.doneAt) {
      t.doneAt = this.now().toISOString();
      this.addPearls(pearlRule.tick);
      this.checkPerfect();
    } else if (n < goal && t.doneAt) {
      t.doneAt = null;
      this.addPearls(-pearlRule.tick);
    }
    this.changed();
  }
  /** Xoá, trả về hàm hoàn tác. */
  removeTask(t: Task) {
    const i = this.tasks.findIndex((x) => x.id === t.id);
    this.tasks.splice(i, 1);
    this.changed();
    return () => {
      this.tasks.splice(i, 0, t);
      this.changed();
    };
  }
  /** Dời sang mai, trả về hàm hoàn tác. */
  postponeTask(t: Task) {
    const old = t.dueKey;
    t.dueKey = keyOf(addDays(this.today, 1));
    this.changed();
    return () => {
      t.dueKey = old;
      this.changed();
    };
  }

  // ---------- Tổng hôm nay ----------

  get todayTotal() {
    return this.todayHabits.length + this.todayTasks.length;
  }
  get todayDone() {
    return this.todayHabits.filter((h) => this.isTicked(h)).length + this.todayTasks.filter((t) => t.doneAt).length;
  }
  get todayLeft() {
    return this.todayTotal - this.todayDone;
  }
  private checkPerfect() {
    const k = this.todayK;
    if (this.todayTotal > 0 && this.todayLeft === 0 && !this.perfectPaid.includes(k)) {
      this.perfectPaid.push(k);
      this.addPearls(pearlRule.perfect);
    }
  }
  /** Làm tròn một chữ số lẻ để cộng 0,2 nhiều lần không bị lệch. */
  private addPearls(n: number) {
    this.pearls = Math.max(0, Math.round((this.pearls + n) * 10) / 10);
  }

  // ---------- Focus ----------

  /** Tổng phút Focus trong một ngày. Phiên thuộc về ngày nó bắt đầu. */
  focusMinutesOn(dayKey = this.todayK) {
    return this.focusLogs.filter((l) => keyOf(dayOf(new Date(l.start))) === dayKey).reduce((a, l) => a + l.done, 0);
  }
  /** Ghi phiên. Ngày đủ 60 phút Focus được thưởng một lần; xong trọn phiên thì tự tick thói quen gắn với Focus. */
  finishFocus(log: FocusLog, completed: boolean): { ticked: Habit[]; pearls: number; dayMinutes: number } {
    const before = this.pearls;
    this.focusLogs.push(log);
    const day = keyOf(dayOf(new Date(log.start)));
    const dayMinutes = this.focusMinutesOn(day);
    if (dayMinutes >= pearlRule.focusGoal && !this.focusPaid.includes(day)) {
      this.focusPaid.push(day);
      this.addPearls(pearlRule.focusDay);
    }
    const ticked: Habit[] = [];
    if (completed) {
      for (const h of this.todayHabits.filter((x) => x.autoFocus && !this.isTicked(x))) {
        (this.ticks[h.id] ??= []).push(this.todayK);
        this.addPearls(pearlRule.tick);
        ticked.push(h);
      }
      this.checkPerfect();
    }
    this.changed();
    return { ticked, pearls: Math.round((this.pearls - before) * 10) / 10, dayMinutes };
  }
  logPause() {
    this.pauseLog.push(this.now().toISOString());
    this.changed();
  }

  // ---------- Lịch ----------

  eventsOn(d: Date) {
    const k = keyOf(d);
    return this.events
      .filter((e) => {
        if (e.skip.includes(k)) return false;
        if (!e.days.length) return e.dateKey === k;
        return e.days.includes(wd(d)) && (!e.fromKey || k >= e.fromKey) && (!e.untilKey || k <= e.untilKey);
      })
      .sort((a, b) => a.start - b.start);
  }
  /** Giờ trống: khoảng giữa các lịch bận, dài ít nhất 20 phút, trong 07:00–22:00. */
  freeSlots(d: Date): [number, number][] {
    const out: [number, number][] = [];
    let cur = quietEnd;
    for (const e of this.eventsOn(d).filter((x) => x.quiet)) {
      const s = Math.min(e.start, quietStart);
      if (s - cur >= 20) out.push([cur, s]);
      cur = Math.max(cur, e.end);
    }
    if (quietStart - cur >= 20) out.push([cur, quietStart]);
    return out;
  }
  /** Khoảng trống gần nhất còn lại hôm nay, null nếu không còn. */
  nextFreeSlot(): [number, number] | null {
    if (keyOf(this.now()) !== this.todayK) return null; // sau nửa đêm, trước 03:00
    const m = minOf(this.now());
    for (const [a, b] of this.freeSlots(this.today)) {
      const start = a < m ? m + 5 : a;
      if (b - start >= 20) return [start, b];
    }
    return null;
  }

  // ---------- Cửa hàng ----------

  isWorn(it: ShopItem) {
    return it.slot ? (this.wear[it.slot] ?? (it.slot === 'lure' ? 'gold' : undefined)) === it.id : this.scene === it.id;
  }
  buy(it: ShopItem) {
    if (this.owned.includes(it.id)) return true;
    if (this.pearls < it.price) return false;
    this.addPearls(-it.price);
    this.owned.push(it.id);
    this.changed();
    return true;
  }
  /** Đeo hoặc tháo (cảnh thì dùng). Đèn không tháo được, chỉ đổi màu. */
  use(it: ShopItem) {
    if (!this.owned.includes(it.id)) return;
    if (!it.slot) this.scene = it.id;
    else if (!this.isWorn(it)) this.wear[it.slot] = it.id;
    else if (it.slot !== 'lure') delete this.wear[it.slot];
    this.changed();
  }
}

export const app = new AppState();

/** Dùng trong component: trả về app và vẽ lại khi dữ liệu đổi. */
export function useApp() {
  useSyncExternalStore(app.subscribe, app.getVersion);
  return app;
}

/** Mở ở nhiều tab: tab khác ghi thì tab này đọc lại. */
export function syncTabs() {
  addEventListener('storage', (e) => {
    if (e.key !== KEY || !e.newValue) return;
    try {
      app.restore(e.newValue);
      app.notify();
    } catch {
      /* bỏ qua bản ghi lạ */
    }
  });
}
