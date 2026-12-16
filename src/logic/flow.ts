// Điều phối: lớp phủ (clip, khoảng dừng), luồng vào học, và bộ máy chạy nền
// (nhịp 1 giây, canh rời tab, gửi lời nhắc).
import { useSyncExternalStore } from 'react';
import { hhmm, isQuiet, keyOf, minOf } from '../data/day';
import { pearlText, type Site } from '../data/options';
import { app, syncTabs } from '../data/store';
import { go, toast } from '../ui/common';
import { type Clip, feedback, pickClips } from './clips';
import { focus, FOCUS_KEY, mmss } from './focus';
import { markSent, type Planned, planDay, sentToday } from './reminders';
import { pauseLine } from './voice';

// ---------- Lớp phủ ----------

export interface ReelOverlay {
  type: 'reel';
  clips: Clip[];
  title: string;
  doneLabel: string;
  onDone: () => void;
}
export interface PauseOverlay {
  type: 'pause';
  site?: Site; // mở từ danh sách trong trang; không có = vừa rời tab rồi quay lại
  preview?: boolean;
}
export interface Setup {
  minutes?: number;
  label?: string;
  seen?: Clip[];
  seenAt?: number;
}
const st = { overlay: null as ReelOverlay | PauseOverlay | null, setup: null as Setup | null, nudge: null as Planned | null, v: 0 };
const subs = new Set<() => void>();
export const setFlow = (p: Partial<typeof st>) => {
  Object.assign(st, p);
  st.v++;
  subs.forEach((f) => f());
};
export const useFlow = () => {
  useSyncExternalStore(
    (f) => (subs.add(f), () => void subs.delete(f)),
    () => st.v,
  );
  return st;
};

/** Sau khi giữ nút 3 giây: 3 clips rồi chọn thời gian. */
export function startFlow() {
  if (focus.active) return go('/vao-hoc');
  if (focus.st.phase === 'done') focus.reset();
  showClips(3, 'trước giờ học', 'Vào học');
}
function showClips(n: number, title: string, doneLabel: string) {
  const clips = pickClips(app.clips, n, app.profile, { mood: app.moodToday, ctx: n === 1 ? 'notif' : 'focus', now: app.now() });
  app.changed();
  const onDone = () => {
    setFlow({ overlay: null, setup: { seen: clips, seenAt: Date.now() } });
    go('/vao-hoc');
  };
  if (clips.length) setFlow({ overlay: { type: 'reel', clips, title, doneLabel, onDone } });
  else onDone();
}

/** Giữa phiên: xem 1 clip rồi quay lại học. Phiên vẫn chạy. */
export function clipThenBack() {
  const clips = pickClips(app.clips, 1, app.profile, { mood: app.moodToday, ctx: 'notif', now: app.now() });
  const onDone = () => {
    clips.forEach((c) => feedback(app.clips, c, 'focus'));
    app.changed();
    setFlow({ overlay: null });
    go('/vao-hoc');
  };
  if (clips.length) setFlow({ overlay: { type: 'reel', clips, title: 'giữa phiên', doneLabel: 'Quay lại học', onDone } });
  else onDone();
}

/** Làm bản nhỏ 10 phút: vào thẳng màn chọn thời gian. */
function smallSession() {
  if (focus.active) return go('/vao-hoc');
  if (focus.st.phase === 'done') focus.reset();
  setFlow({ setup: { minutes: 10, label: app.openTasks[0]?.title ?? app.todayHabits.find((h) => !app.isTicked(h))?.name } });
  go('/vao-hoc');
}

export function handlePayload(x: Pick<Planned, 'payload'>) {
  setFlow({ nudge: null });
  if (x.payload === 'mood') go('/tam-trang');
  else if (x.payload === 'clip' && !focus.active) showClips(1, 'Dizzy gửi bạn', 'Vào học');
  else if (x.payload === 'small') smallSession();
  else go(x.payload === 'focus' || focus.active ? '/vao-hoc' : '/');
}
/** Dời lời nhắc tới giờ khác hôm nay; không còn giờ thì dời việc sang mai. */
export function postponeNudge(x: Planned) {
  setFlow({ nudge: null });
  const t = app.openTasks[0];
  if (x.later) {
    app.sent = { ...sentToday(app), later: x.later };
    app.changed();
    toast(`Ok, ${hhmm(x.later)} mình nhắc lại.`);
  } else if (t) toast(`Đã dời “${t.title}” sang mai.`, app.postponeTask(t));
}

// ---------- Thông báo trình duyệt ----------

export const notifState = (): NotificationPermission | 'none' => ('Notification' in window ? Notification.permission : 'none');
export async function askNotif() {
  return 'Notification' in window && (await Notification.requestPermission()) === 'granted';
}
export function notify(body: string, onClick?: () => void, tag = 'disgret') {
  if (!app.profile.notifAllowed || notifState() !== 'granted') return false;
  try {
    const n = new Notification('Dizzy', { body, tag, icon: `${import.meta.env.BASE_URL}icon.png` });
    n.onclick = () => {
      window.focus();
      n.close();
      onClick?.();
    };
    return true;
  } catch {
    return false; // Chrome trên Android không cho trang gửi trực tiếp
  }
}

// ---------- Bộ máy chạy nền ----------

const dayMinute = () => minOf(app.now()) + (keyOf(app.now()) === app.todayK ? 0 : 1440);
const busy = (m: number) => app.eventsOn(app.today).some((e) => e.quiet && e.start <= m && m < e.end);
const muted = () => focus.active && app.profile.focusDnd;

let plan: Planned[] = [];
let planned = '';
/** Tính lại khi dữ liệu đổi, nhưng giữ giờ đã hẹn: tick một việc không được đẩy lùi lời nhắc kế tiếp. */
function replan(now: number) {
  const key = `${app.version}|${app.todayK}|${muted()}`;
  if (key === planned) return;
  planned = key;
  const old = new Map(plan.map((x) => [x.id + (x.step ?? ''), x.at]));
  plan = planDay(app, { inFocus: muted() }).map((x) => {
    const at = old.get(x.id + (x.step ?? ''));
    return x.id === 'task' && at != null && at >= now && at < x.at && !busy(at) ? { ...x, at } : x;
  });
}
function checkReminders() {
  if (!app.profile.onboarded) return;
  const now = dayMinute();
  for (const x of plan.filter((p) => p.at <= now)) {
    plan = plan.filter((p) => p !== x);
    planned = '';
    const prep = x.id.startsWith('prep');
    // Trễ quá 5 phút (máy vừa ngủ dậy) thì bỏ, lịch mới sẽ tính lại từ giờ này.
    if (now - x.at > 5 || isQuiet(now) || (!prep && (busy(now) || muted()))) continue;
    markSent(app, x);
    if (document.hidden) notify(x.body, () => handlePayload(x), x.id);
    else setFlow({ nudge: x });
  }
  replan(now);
}

let leader = !navigator.locks;
let warned = false;
function tick() {
  if (leader) {
    focus.tick();
    checkReminders();
    const at = focus.st.leftAt;
    if (!at) warned = false;
    else if (!warned && focus.guarding && Date.now() - at > 10e3) {
      warned = true;
      notify(pauseLine(app.toneToday, focus.minutesLeft), () => go('/vao-hoc'), 'focus');
    }
  } else focus.refresh();
  document.title = focus.active ? `${focus.paused ? '⏸ ' : ''}${mmss(focus.left)} · ${focus.st.phase === 'rest' ? 'Nghỉ' : focus.st.label}` : 'DisGret';
  playSound();
}

let audio: HTMLAudioElement | null = null;
function playSound() {
  const want = leader && focus.st.phase === 'work' && !focus.paused && focus.st.sound !== 'none' ? focus.st.sound : '';
  if (audio && audio.dataset.id !== want) {
    audio.pause();
    audio = null;
  }
  if (want && !audio) {
    audio = new Audio(`${import.meta.env.BASE_URL}sounds/${want}.wav`);
    audio.dataset.id = want;
    audio.loop = true;
    audio.volume = 0.5;
  }
  if (!audio) return;
  // Đang xem clip thì nhường tiếng cho clip. Trình duyệt có thể chặn tới khi người dùng chạm vào trang.
  if (st.overlay?.type === 'reel') audio.pause();
  else if (audio.paused) audio.play().catch(() => {});
}

function maybeAskMood() {
  if (!app.shouldAskMood || focus.active || st.overlay || app.profile.tourPending) return;
  app.markMoodPromptShown();
  go('/tam-trang');
}

export function startEngine() {
  syncTabs();
  addEventListener('storage', (e) => e.key === FOCUS_KEY && focus.load(e.newValue));
  // Nhiều tab DisGret: chỉ một tab đếm giờ và gửi lời nhắc.
  navigator.locks?.request('disgret', () => {
    leader = true;
    return new Promise(() => {});
  });
  const toFocus = () => go('/vao-hoc');
  focus.onRest = () => notify(`Nghỉ ${focus.st.breakMin} phút nhé.${app.profile.focusWater ? ' Uống một ngụm nước đi nè.' : ''}`, toFocus, 'focus');
  focus.onAllowEnd = () => void (document.hidden && notify('Hết giờ rồi. Quay lại học nha, phiên vẫn đang chạy.', toFocus, 'focus'));
  focus.onFinish = () => {
    const { completed, minutes, pearls } = focus.st.last;
    if (completed) notify(`Xong phiên rồi! ${minutes} phút tập trung${pearls > 0 ? `, +${pearlText(pearls)} ngọc trai` : ''}.`, toFocus, 'focus');
    if (st.overlay?.type === 'pause') setFlow({ overlay: null });
  };
  // Nhịp chạy trong Worker vì trình duyệt làm chậm setInterval của tab nền.
  const w = new Worker(URL.createObjectURL(new Blob(['setInterval(() => postMessage(0), 1000)'], { type: 'text/javascript' })));
  w.onmessage = tick;
  tick();

  document.addEventListener('visibilitychange', () => {
    if (document.hidden) return focus.leave();
    const away = focus.comeBack();
    if (away >= 3000 && !st.overlay) setFlow({ overlay: { type: 'pause' } });
    app.notify(); // làm mới ngày (qua 03:00) và giờ rảnh
    maybeAskMood();
  });
  maybeAskMood();
}
