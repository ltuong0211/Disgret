// Dữ liệu của app. Mọi thứ lưu trong trình duyệt trên máy này (đăng nhập thì có thêm bản trên tài khoản, xem logic/cells.ts).
// Tên trường giữ giống bản mobile để file .json xuất từ điện thoại nhập được vào đây.
export const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 7);

export const defaultProfile = {
  name: '',
  source: '',
  moment: 'start',
  motives: [] as string[],
  themes: [] as string[],
  sports: [] as string[],
  formats: [] as string[], // rỗng = Gì cũng được
  lang: 'vi_en',
  maxLen: 60,
  energy: 'mood',
  never: [] as string[],
  tone: 'gentle',
  level: 'mid',
  scrollBand: 2,
  feels: [] as string[],
  need: 'comfort',
  blocked: ['youtube', 'tiktok', 'facebook', 'instagram', 'threads', 'lienquan'], // không hỏi lúc mở đầu, đổi trong Cài đặt
  pledge: '',
  reward: '',
  onboarded: false,
  tourPending: false,
  themeMode: 'system',
  notifAllowed: false,
  freeSlotReminders: true,
  prepReminder: true,
  moodAsk: true,
  daySummary: true,
  focusMinutes: 25,
  breakMinutes: 5,
  rounds: 1,
  sound: 'sea',
  focusPause: true,
  focusDnd: true,
  focusWater: false,
  pauseSeconds: 10,
  pauseScene: 'day',
  allowMinutes: 5, // -1 = tới hết phiên
};
export type Profile = typeof defaultProfile;

/** Chỉ nhận trường đúng kiểu; thiếu hoặc sai thì dùng mặc định. */
export function profileFrom(j: Record<string, unknown> = {}): Profile {
  const out = structuredClone(defaultProfile) as Record<string, unknown>;
  for (const k of Object.keys(out)) {
    const v = j[k];
    if (Array.isArray(out[k]) ? Array.isArray(v) : typeof v === typeof out[k]) out[k] = structuredClone(v);
  }
  return out as Profile;
}

export interface Habit {
  id: string;
  name: string;
  anchor: string;
  days: number[]; // 1 = Thứ Hai … 7 = Chủ nhật
  small: string;
  icon: string;
  autoFocus: boolean;
  startKey: string;
  archived: boolean;
  /** Số lần cần làm mỗi ngày. 1 = tick một lần; 8 = bấm 8 lần (ví dụ 8 ly nước). */
  goal: number;
  /** Đơn vị của mỗi lần: ly, trang, lần… */
  unit: string;
}
export const makeHabit = (h: Partial<Habit> & { name: string; startKey: string }): Habit => {
  const x: Habit = { id: newId(), anchor: '', days: [1, 2, 3, 4, 5, 6, 7], small: '', icon: 'check', autoFocus: false, archived: false, goal: 1, unit: '', ...h };
  x.goal = Math.max(1, Math.min(99, Math.round(Number(x.goal) || 1)));
  x.unit = x.goal > 1 ? (x.unit || 'lần') : '';
  return x;
};

export interface Task {
  id: string;
  title: string;
  dueKey: string;
  minutes: number | null;
  doneAt: string | null;
  /** Việc đếm: cần bấm goal lần mới xong. Không có hoặc 1 = tick một lần. */
  goal?: number;
  unit?: string;
  count?: number; // số lần đã làm, giữ qua ngày vì việc lẻ chỉ làm một lần
}

/** Một buổi lặp lại hằng tuần (thời khoá biểu) hoặc một lịch một lần. */
export interface CalEvent {
  id: string;
  title: string;
  kind: string; // study, teach, sport, task
  days: number[]; // rỗng = một lần vào dateKey
  dateKey: string | null;
  start: number; // phút trong ngày
  end: number;
  place: string;
  fromKey: string | null;
  untilKey: string | null;
  skip: string[];
  quiet: boolean;
  prep: boolean;
}
export const makeEvent = (e: Partial<CalEvent> & { title: string; start: number; end: number }): CalEvent => ({
  id: newId(), kind: 'study', days: [], dateKey: null, place: '', fromKey: null, untilKey: null, skip: [], quiet: true, prep: true, ...e,
});

export interface Mood {
  score: number; // 1..5
  reasons: string[];
  text: string;
}

export interface FocusLog {
  start: string;
  planned: number;
  done: number; // phút đã học
  label: string;
  pauses: number;
}
