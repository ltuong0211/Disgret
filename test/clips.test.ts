import { existsSync } from 'node:fs';
import { expect, test } from 'vitest';
import { profileFrom } from '../src/data/models';
import { clipStateFrom, feedback, library, pickClips, score } from '../src/logic/clips';

const student = (o = {}) =>
  profileFrom({ motives: ['family', 'money_tuition'], themes: ['study', 'family', 'discipline'], formats: ['speech', 'edit'], lang: 'any', maxLen: 999, ...o });
const rng = (seed: number) => () => (seed = (seed * 1664525 + 1013904223) % 4294967296) / 4294967296;
const hour = (h: number) => new Date(2026, 11, 1, 0, h * 60);

test('188 clip, mọi file video tồn tại', () => {
  expect(library).toHaveLength(188);
  for (const c of library) expect(existsSync(`public/clips/${c.id}.mp4`), c.id).toBe(true);
});
test('xem 40 lần liền không lặp clip nào', () => {
  const st = clipStateFrom();
  const r = rng(1);
  const ids = Array.from({ length: 40 }, (_, i) => pickClips(st, 1, student(), { mood: 3, now: hour(i / 2), rng: r })[0].id);
  expect(new Set(ids).size).toBe(40);
});
test('3 clips trước Focus luôn khác nhau', () => {
  const st = clipStateFrom();
  const r = rng(2);
  for (let i = 0; i < 20; i++) expect(new Set(pickClips(st, 3, student(), { now: hour(i), rng: r }).map((c) => c.id)).size).toBe(3);
});
test('tâm trạng thấp: bỏ cảnh buồn và la hét', () => {
  const st = clipStateFrom();
  const r = rng(3);
  for (let i = 0; i < 60; i++) {
    const [c] = pickClips(st, 1, student(), { mood: 1, now: hour(i), rng: r });
    expect(c.flags).not.toContain('heavy_sad');
    expect(c.flags).not.toContain('loud');
  }
});
test('lọc ngôn ngữ, độ dài, mục không muốn thấy; lời nhắc ≤45 giây', () => {
  const st = clipStateFrom();
  const r = rng(4);
  for (let i = 0; i < 30; i++) {
    const [c] = pickClips(st, 1, student({ lang: 'vi', maxLen: 60, never: ['wealth'] }), { mood: 3, now: hour(i), rng: r });
    expect(['vi', 'vi_sub']).toContain(c.lang);
    expect(c.sec).toBeLessThanOrEqual(60);
    expect(c.flags).not.toContain('wealth');
    expect(pickClips(st, 1, student(), { ctx: 'notif', now: hour(i), rng: r })[0].sec).toBeLessThanOrEqual(45);
  }
});
test('clip hợp hồ sơ ra nhiều hơn mức ngẫu nhiên', () => {
  const st = clipStateFrom();
  const r = rng(6);
  const p = student();
  const fit = (c: (typeof library)[number]) => c.motive.some((m) => p.motives.includes(m)) || p.themes.includes(c.theme);
  const n = 120;
  let hit = 0;
  for (let i = 0; i < n; i++) if (fit(pickClips(st, 1, p, { mood: 3, now: hour(i * 7), rng: r })[0])) hit++;
  expect(hit / n).toBeGreaterThan(library.filter(fit).length / library.length);
});
test('thả tim tăng điểm, bỏ tim và lướt qua giảm', () => {
  const st = clipStateFrom();
  const c = library[0];
  const s = () => score(c, student(), 3, 'focus', st);
  const base = s();
  feedback(st, c, 'heart');
  expect(s()).toBeGreaterThan(base);
  expect(st.liked).toContain(c.id);
  feedback(st, c, 'unheart');
  feedback(st, c, 'skip');
  expect(s()).toBeLessThan(base);
});
