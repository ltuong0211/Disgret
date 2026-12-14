// Ngày của app khoá lúc 03:00: từ 00:00 đến 02:59 vẫn tính là ngày hôm trước.
const p2 = (n: number) => String(n).padStart(2, '0');

export const dayOf = (t: Date) => {
  const s = new Date(t.getTime() - 3 * 3600e3);
  return new Date(s.getFullYear(), s.getMonth(), s.getDate());
};
export const keyOf = (d: Date) => `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())}`;
export const parseKey = (k: string) => {
  const [y, m, d] = k.split('-').map(Number);
  return new Date(y, m - 1, d);
};
export const addDays = (d: Date, n: number) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
/** 1 = Thứ Hai … 7 = Chủ nhật */
export const wd = (d: Date) => ((d.getDay() + 6) % 7) + 1;
export const monday = (d: Date) => addDays(d, 1 - wd(d));
export const dayDiff = (a: Date, b: Date) => Math.round((a.getTime() - b.getTime()) / 864e5);

export const weekdayShort = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
export const weekdayLong = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật'];
export const longDate = (d: Date) => `${weekdayLong[wd(d) - 1]}, ${d.getDate()} tháng ${d.getMonth() + 1}`;
export const shortDate = (d: Date) => `${weekdayLong[wd(d) - 1]} ${d.getDate()}/${d.getMonth() + 1}`;

export const hhmm = (minutes: number) => {
  const m = minutes % 1440;
  return `${p2(Math.floor(m / 60))}:${p2(m % 60)}`;
};
export const minOf = (t: Date) => t.getHours() * 60 + t.getMinutes();
export const clock = (t: Date) => hhmm(minOf(t));
export const toMin = (s: string) => {
  const [h, m] = s.split(':').map(Number);
  return h * 60 + m;
};

/** 22:00 → 07:00 Dizzy im lặng, không ngoại lệ. */
export const quietStart = 22 * 60;
export const quietEnd = 7 * 60;
export const isQuiet = (m: number) => m >= quietStart || m < quietEnd;

export const greeting = (t: Date) => {
  const h = t.getHours();
  return h < 11 ? 'Chào buổi sáng' : h < 13 ? 'Chào buổi trưa' : h < 18 ? 'Chào buổi chiều' : 'Chào buổi tối';
};
