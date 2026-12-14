import { describe, expect, test } from 'vitest';
import { dayOf, isQuiet, keyOf } from '../src/data/day';
import { makeEvent, makeHabit, profileFrom, type Task } from '../src/data/models';
import { AppState } from '../src/data/store';
import { FocusSession } from '../src/logic/focus';
import { parseIcs } from '../src/logic/ics';
import { markSent, planDay } from '../src/logic/reminders';
import { statRange } from '../src/logic/stats';

// Mọi mốc là giờ địa phương.
const at = (y: number, mo: number, d: number, h = 0, mi = 0) => {
  const clock = { t: new Date(y, mo - 1, d, h, mi) };
  const s = new AppState(() => clock.t, false);
  s.profile.onboarded = true;
  return Object.assign(s, { clock });
};
const task = (title: string, dueKey: string, minutes = 30): Task => ({ id: title, title, dueKey, minutes, doneAt: null });

test('ngày khoá lúc 03:00', () => {
  expect(keyOf(dayOf(new Date(2026, 11, 10, 2, 59)))).toBe('2026-12-09');
  expect(keyOf(dayOf(new Date(2026, 11, 10, 3, 0)))).toBe('2026-12-10');
});

test('tick hôm nay +1, ngày hoàn hảo +10 đúng một lần', () => {
  const s = at(2026, 12, 9, 10);
  const h = makeHabit({ name: 'Đọc sách', startKey: '2026-12-01' });
  s.saveHabit(h);
  s.toggleHabit(h);
  expect(s.isTicked(h, '2026-12-09')).toBe(true);
  expect(s.pearls).toBe(11);
  s.toggleHabit(h);
  expect(s.pearls).toBe(10);
  s.toggleHabit(h);
  expect(s.pearls).toBe(11);
});

test('tâm trạng thấp: giọng nhẹ, mức nhắc giảm', () => {
  const s = at(2026, 12, 9, 8);
  Object.assign(s.profile, { tone: 'direct', level: 'hard' });
  s.setMood('2026-12-08', { score: 2, reasons: [], text: '' });
  expect([s.toneToday, s.levelToday]).toEqual(['gentle', 'mid']);
  s.setMood('2026-12-08', { score: 4, reasons: [], text: '' });
  expect([s.toneToday, s.levelToday]).toEqual(['direct', 'hard']);
});

describe('lời nhắc', () => {
  test('không trong giờ bận, không trong giờ im lặng, tối đa 3 bước', () => {
    const s = at(2026, 12, 9, 7, 30);
    s.profile.level = 'hard';
    s.events.push(makeEvent({ title: 'Học trên trường', days: [3], start: 480, end: 690, fromKey: '2026-12-01' }));
    s.addTask(task('Nộp bài Toán', '2026-12-09'));
    const plans = planDay(s);
    const steps = plans.filter((p) => p.id === 'task');
    expect(steps.length).toBeGreaterThan(0);
    expect(steps.length).toBeLessThanOrEqual(3);
    for (const p of steps) {
      expect(p.at >= 480 && p.at < 690).toBe(false);
      expect(isQuiet(p.at)).toBe(false);
    }
    expect(plans.some((p) => p.body.includes('15 phút nữa'))).toBe(true);
  });
  test('đang Focus: không nhắc việc', () => {
    const s = at(2026, 12, 9, 13);
    s.addTask(task('Sửa slide', '2026-12-09'));
    expect(planDay(s, { inFocus: true }).filter((p) => p.id === 'task')).toEqual([]);
  });
  test('đã gửi thì không gửi lại: bước sau cách đúng mức, đủ 3 bước thì dừng', () => {
    const s = at(2026, 12, 9, 13);
    s.addTask(task('Sửa slide', '2026-12-09'));
    for (const step of [0, 1, 2]) {
      const next = planDay(s).find((p) => p.id === 'task')!;
      expect(next.step).toBe(step);
      s.clock.t = new Date(2026, 11, 9, Math.floor(next.at / 60), next.at % 60);
      markSent(s, next);
      const after = planDay(s).find((p) => p.id === 'task');
      if (step < 2) expect(after!.at - next.at).toBe(30);
      else expect(after).toBeUndefined();
    }
  });
  test('sau nửa đêm không nhắc', () => {
    const s = at(2026, 12, 10, 1);
    s.addTask(task('Sửa slide', '2026-12-09'));
    expect(planDay(s)).toEqual([]);
    expect(s.nextFreeSlot()).toBeNull();
  });
});

test('đọc file .ics lặp hằng tuần, bỏ sự kiện cả ngày', () => {
  const ics =
    'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nSUMMARY:Tư duy\r\n  tính toán\r\nDTSTART;TZID=Asia/Ho_Chi_Minh:20260907T073000\r\nDTEND:20260907T093000\r\n' +
    'RRULE:FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261231T000000Z\r\nLOCATION:B4-201\\, CS1\r\nEND:VEVENT\r\n' +
    'BEGIN:VEVENT\r\nSUMMARY:Nghỉ lễ\r\nDTSTART;VALUE=DATE:20260902\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n';
  const evs = parseIcs(ics);
  expect(evs).toHaveLength(1);
  expect(evs[0]).toMatchObject({ title: 'Tư duy tính toán', days: [1, 3], start: 450, end: 570, place: 'B4-201, CS1', fromKey: '2026-09-07' });
});

test('phân tích tuần: tỉ lệ, ngày hoàn hảo, chuỗi', () => {
  const s = at(2026, 12, 9, 20);
  const h = makeHabit({ name: 'Đọc sách', startKey: '2026-12-01' });
  s.habits.push(h);
  s.ticks[h.id] = ['2026-12-07', '2026-12-08', '2026-12-09'];
  expect(statRange(s, new Date(2026, 11, 7), new Date(2026, 11, 13))).toMatchObject({ due: 3, rate: 1, perfect: 3, longestStreak: 3 });
});

test('lưu và đọc lại; nhận file của bản mobile; từ chối file lạ', () => {
  const s = at(2026, 12, 9, 10);
  s.saveHabit(makeHabit({ name: 'Uống 2L nước', startKey: '2026-12-09', icon: '58738' }));
  s.addTask(task('Mua giấy', '2026-12-09'));
  s.setMood('2026-12-08', { score: 4, reasons: ['Ngủ đủ'], text: 'Vui' });
  const b = at(2026, 12, 9, 10);
  b.fromJson(JSON.parse(JSON.stringify(s.toJson())));
  expect(b.habits[0]).toMatchObject({ name: 'Uống 2L nước', icon: 'water' });
  expect(b.tasks[0].title).toBe('Mua giấy');
  expect(b.moods['2026-12-08'].text).toBe('Vui');
  expect(() => b.fromJson({ hello: 1 })).toThrow();
  expect(b.tasks).toHaveLength(1);
  expect(profileFrom({ maxLen: 'x', tone: 'funny' })).toMatchObject({ maxLen: 60, tone: 'funny' });
});

describe('phiên Focus', () => {
  const run = () => {
    const s = at(2026, 12, 9, 10);
    const h = makeHabit({ name: 'Ôn bài', startKey: '2026-12-01', autoFocus: true });
    s.habits.push(h, makeHabit({ name: 'Khác', startKey: '2026-12-01' }));
    let t = 1e12;
    const f = new FocusSession(s, () => t, false);
    const go = (min: number) => {
      for (let i = 0; i < min * 60; i++) {
        t += 1000;
        f.tick();
      }
    };
    return { s, h, f, go, jump: (ms: number) => (t += ms) };
  };
  const opts = { label: 'Ôn bài', minutes: 25, rounds: 2, breakMin: 5, sound: 'none' };

  test('2 vòng có nghỉ giữa, xong được +5, tự tick', () => {
    const { s, h, f, go } = run();
    f.start(opts);
    go(25);
    expect(f.st.phase).toBe('rest');
    go(5);
    expect([f.st.phase, f.st.round]).toEqual(['work', 2]);
    go(25);
    expect(f.st.phase).toBe('done');
    expect(f.st.last).toMatchObject({ completed: true, minutes: 50, ticked: ['Ôn bài'] });
    expect(s.focusLogs[0].done).toBe(50);
    expect(s.isTicked(h)).toBe(true);
    expect(s.pearls).toBe(6);
  });
  test('kết thúc sớm: ghi phút đã học, không có ngọc trai', () => {
    const { s, f, go } = run();
    f.start(opts);
    go(11);
    f.finish(false);
    expect(s.focusLogs[0].done).toBe(11);
    expect(s.pearls).toBe(0);
  });
  test('máy ngủ 2 tiếng: phiên tạm dừng, không tính là đã học', () => {
    const { f, go, jump } = run();
    f.start(opts);
    go(10);
    jump(2 * 3600e3);
    f.tick();
    expect(f.paused).toBe(true);
    expect(f.studiedMin).toBe(10);
  });
  test('rời tab rồi quay lại thì có khoảng dừng, trừ khi đã xin phép', () => {
    const { f, go } = run();
    f.start(opts);
    f.leave();
    go(1);
    expect(f.comeBack()).toBe(60e3);
    f.allowFor(5);
    f.leave();
    go(2);
    expect(f.comeBack()).toBe(0);
    f.leave();
    go(5);
    expect(f.st.allowUntil).toBe(0);
    expect(f.comeBack()).toBeGreaterThan(0);
  });
});

test('thói quen đếm: bấm từng lần, đủ mới tính xong, bớt được, sang ngày mới đếm lại', () => {
  const s = at(2026, 12, 9, 10);
  const h = makeHabit({ name: 'Uống 8 ly nước', startKey: '2026-12-01', goal: 8, unit: 'ly' });
  s.saveHabit(h);
  for (let i = 0; i < 7; i++) s.toggleHabit(h);
  expect(s.countOf(h)).toBe(7);
  expect(s.isTicked(h)).toBe(false);
  expect(s.pearls).toBe(0);
  s.toggleHabit(h);
  expect(s.isTicked(h)).toBe(true);
  expect(s.pearls).toBe(11); // +1 tick, +10 ngày hoàn hảo
  s.undoCount(h);
  expect(s.countOf(h)).toBe(7);
  expect(s.isTicked(h)).toBe(false);
  s.toggleHabit(h);
  s.toggleHabit(h); // đã đủ mà bấm nữa: làm lại từ 0
  expect(s.countOf(h)).toBe(0);
  s.toggleHabit(h);
  s.clock.t = new Date(2026, 11, 10, 10);
  expect(s.countOf(h)).toBe(0);
  expect(JSON.parse(JSON.stringify(s.toJson())).counts[h.id]['2026-12-09']).toBe(1);
});

test('thói quen cũ không có goal vẫn là tick 1 lần', () => {
  const h = makeHabit({ name: 'Cũ', startKey: '2026-12-01', goal: undefined as unknown as number });
  expect(h.goal).toBe(1);
  expect(h.unit).toBe('');
});
