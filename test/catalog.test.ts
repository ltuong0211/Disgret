import { expect, test } from 'vitest';
import bundled from '../src/data/clips.json';
import { catalogFor, checkClips } from '../kho-video/catalog.ts';
import { parseCatalog } from '../src/logic/catalog';

const base = 'https://example.web.app/';
const clip = (o = {}) => ({
  id: 'k001', file: 'clips/k001.ab12cd34.mp4', title: 'Một clip', author: '—', theme: 'study', sport: null, motive: ['career'],
  format: 'speech', energy: 'warm', need: 'push', lang: 'vi', sec: 20, moment: ['start'], flags: [], ...o,
});
/** Realtime Database bỏ hẳn các ô null và danh sách rỗng khi lưu. */
const stored = (v: unknown): unknown => {
  if (Array.isArray(v)) return v.length ? v.map(stored) : undefined;
  if (v && typeof v === 'object') return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, stored(x)] as const).filter(([, x]) => x != null));
  return v ?? undefined;
};

test('danh sách đọc lại từ database giống hệt danh sách đã gửi lên', () => {
  const clips = [clip(), clip({ id: 'k002', sport: 'gym', flags: ['loud'], motive: [] })];
  expect(parseCatalog(stored(catalogFor(clips, base)))?.clips).toEqual(clips);
});
test('clip thiếu thông tin hoặc sai kiểu bị bỏ qua, clip tốt vẫn dùng được', () => {
  const raw = stored(catalogFor([clip()], base)) as { clips: Record<string, unknown> };
  raw.clips.k002 = { id: 'k002', title: 'Thiếu file' };
  raw.clips.k003 = { ...clip({ id: 'k003', energy: 'lạ' }) };
  raw.clips.k004 = 'hỏng';
  expect(parseCatalog(raw)?.clips.map((c) => c.id)).toEqual(['k001']);
});
test('danh sách không dùng được thì trả về null để app giữ danh sách cũ', () => {
  for (const raw of [null, 'x', {}, { version: 'a', base, clips: {} }, { ...catalogFor([clip()], base), base: 'http://khong-an-toan/' }]) expect(parseCatalog(raw)).toBeNull();
});
test('đổi thông tin một clip thì phiên bản đổi, không đổi gì thì giữ nguyên', () => {
  const v = (o = {}) => catalogFor([clip(o)], base).version;
  expect(v()).toBe(v());
  expect(v({ title: 'Tên khác' })).not.toBe(v());
});
test('kiểm tra báo đúng clip bị trùng mã, thiếu nhãn hoặc sai giá trị', () => {
  expect(checkClips([clip()])).toEqual([]);
  expect(checkClips([clip(), clip()]).join()).toContain('k001');
  expect(checkClips([clip({ id: 'k009', title: '' })]).join()).toMatch(/k009.*title/);
  expect(checkClips([clip({ id: 'k010', energy: 'mạnh' })]).join()).toMatch(/k010.*energy/);
});
test('188 clip đang có đều hợp lệ', () => {
  expect(checkClips(bundled.clips)).toEqual([]);
});
