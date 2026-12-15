// Phiên Focus đang chạy. Một phiên có thể nhiều vòng, nghỉ giữa các vòng.
// Thời gian tính theo mốc giờ, không đếm nhịp, vì trình duyệt làm chậm tab chạy nền.
// Phiên được lưu lại nên tải lại trang không mất.
import { useSyncExternalStore } from 'react';
import { type AppState, app } from '../data/store';

export type Phase = 'idle' | 'work' | 'rest' | 'done';
const KEY = 'disgret.focus';
/** Không có nhịp nào lâu hơn mức này = máy ngủ hoặc trang đã đóng: phiên tự tạm dừng từ lúc đó. */
const GAP = 3 * 60e3;

const blank = {
  phase: 'idle' as Phase,
  label: '',
  minutes: 25,
  rounds: 1,
  breakMin: 5,
  round: 1,
  sound: 'sea',
  ends: 0, // mốc kết thúc của vòng hoặc giờ nghỉ hiện tại
  pausedLeft: null as number | null,
  startedAt: 0,
  studied: 0, // ms của các vòng đã xong
  pauses: 0,
  allowUntil: 0, // được rời trang tới lúc này
  lastSeen: 0,
  leftAt: 0, // lúc rời tab giữa vòng học, 0 = đang ở đây
  last: { completed: false, minutes: 0, ticked: [] as string[], pearls: 0, dayMinutes: 0 },
};
type State = typeof blank;

export class FocusSession {
  st: State = structuredClone(blank);
  onRest?: () => void;
  onAllowEnd?: () => void;
  onFinish?: () => void;
  constructor(
    private app: AppState,
    private clock: () => number = Date.now,
    private persist = true,
  ) {}

  private version = 0;
  private subs = new Set<() => void>();
  subscribe = (f: () => void) => {
    this.subs.add(f);
    return () => void this.subs.delete(f);
  };
  getVersion = () => this.version;
  /** Vẽ lại đồng hồ mà không đổi trạng thái. */
  refresh() {
    if (this.active) this.notify();
  }
  private notify() {
    this.version++;
    this.subs.forEach((f) => f());
  }
  private emit() {
    if (this.persist) localStorage.setItem(KEY, JSON.stringify(this.st));
    this.notify();
  }
  load(raw = localStorage.getItem(KEY)) {
    try {
      this.st = { ...structuredClone(blank), ...(JSON.parse(raw ?? '{}') as Partial<State>) };
    } catch {
      this.st = structuredClone(blank);
    }
    this.notify();
  }

  get active() {
    return this.st.phase === 'work' || this.st.phase === 'rest';
  }
  get paused() {
    return this.st.pausedLeft != null;
  }
  /** ms còn lại của vòng học hoặc giờ nghỉ. */
  get left() {
    return this.st.pausedLeft ?? Math.max(0, this.st.ends - this.clock());
  }
  get phaseMs() {
    return (this.st.phase === 'rest' ? this.st.breakMin : this.st.minutes) * 60e3;
  }
  get studiedMin() {
    return Math.round((this.st.studied + (this.st.phase === 'work' ? this.phaseMs - this.left : 0)) / 60e3);
  }
  get minutesLeft() {
    return Math.max(1, Math.ceil(this.left / 60e3));
  }
  get minutesLeftInSession() {
    const s = this.st;
    const restAhead = Math.max(0, s.rounds - s.round - (s.phase === 'rest' ? 1 : 0)) * s.breakMin;
    return this.minutesLeft + (s.rounds - s.round) * s.minutes + restAhead;
  }

  start(o: { label: string; minutes: number; rounds: number; breakMin: number; sound: string }) {
    const now = this.clock();
    this.st = { ...structuredClone(blank), ...o, phase: 'work', startedAt: now, lastSeen: now, ends: now + o.minutes * 60e3 };
    this.emit();
  }

  tick() {
    if (!this.active) return;
    const now = this.clock();
    const s = this.st;
    if (s.allowUntil && now >= s.allowUntil) {
      s.allowUntil = 0;
      if (s.leftAt) s.leftAt = now; // chưa quay lại: tính là vừa rời tab từ lúc này
      this.onAllowEnd?.();
    }
    if (!this.paused) {
      if (now - s.lastSeen > GAP && s.ends > s.lastSeen) s.pausedLeft = s.ends - s.lastSeen;
      else if (now >= s.ends) {
        this.nextPhase();
        if (!this.active) return;
      }
    }
    s.lastSeen = now;
    this.emit();
  }

  private nextPhase() {
    const s = this.st;
    if (s.phase === 'work') {
      s.studied += s.minutes * 60e3;
      if (s.round >= s.rounds) return this.finish(true);
      s.phase = 'rest';
      s.leftAt = 0;
      s.ends = this.clock() + s.breakMin * 60e3;
      this.onRest?.();
    } else {
      s.round++;
      s.phase = 'work';
      s.ends = this.clock() + s.minutes * 60e3;
    }
  }

  togglePause() {
    const s = this.st;
    if (s.pausedLeft != null) {
      s.ends = this.clock() + s.pausedLeft;
      s.lastSeen = this.clock();
      s.pausedLeft = null;
    } else {
      s.pausedLeft = this.left;
      s.leftAt = 0;
    }
    this.emit();
  }

  countPause() {
    this.st.pauses++;
    this.emit();
  }
  /** Cho rời trang m phút rồi quay lại; phiên vẫn chạy. */
  allowFor(m: number) {
    this.st.pauses++;
    this.st.allowUntil = this.clock() + m * 60e3;
    this.emit();
  }

  /** Đang canh việc rời tab: giữa vòng học, không tạm dừng, không trong giờ được phép. */
  get guarding() {
    return this.st.phase === 'work' && !this.paused && !this.st.allowUntil && this.app.profile.focusPause;
  }
  leave() {
    if (this.st.phase !== 'work' || this.paused || !this.app.profile.focusPause) return;
    this.st.leftAt = this.clock();
    this.emit();
  }
  /** Quay lại tab: trả về số ms đã rời nếu cần khoảng dừng, 0 nếu không. */
  comeBack() {
    const at = this.st.leftAt;
    if (!at) return 0;
    this.st.leftAt = 0;
    this.emit();
    return this.guarding ? this.clock() - at : 0;
  }

  finish(completed: boolean) {
    const s = this.st;
    // Mở hai tab: tab kia đã ghi kết quả rồi thì thôi.
    if (this.persist) {
      const raw = localStorage.getItem(KEY);
      const other = JSON.parse(raw ?? '{}') as Partial<State>;
      if (other.phase === 'done' && other.startedAt === s.startedAt) return this.load(raw);
    }
    // Xong hết: các vòng đã cộng đủ vào studied. Dừng sớm: cộng thêm phần vòng đang học.
    const minutes = completed ? Math.round(s.studied / 60e3) : this.studiedMin;
    s.phase = 'done';
    s.leftAt = 0;
    s.pausedLeft = null;
    const r = this.app.finishFocus(
      { start: new Date(s.startedAt).toISOString(), planned: s.minutes * s.rounds, done: minutes, label: s.label, pauses: s.pauses },
      completed,
    );
    s.last = { completed, minutes, ticked: r.ticked.map((h) => h.name), pearls: r.pearls, dayMinutes: r.dayMinutes };
    this.emit();
    this.onFinish?.();
  }

  reset() {
    this.st = structuredClone(blank);
    this.emit();
  }
}

export const focus = new FocusSession(app);
export const FOCUS_KEY = KEY;

export function useFocus() {
  useSyncExternalStore(focus.subscribe, focus.getVersion);
  return focus;
}

export const mmss = (ms: number) => {
  const s = Math.ceil(ms / 1000);
  return `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
};
