import { describe, expect, it } from 'vitest';
import { AppState } from '../src/data/store';
import { makeHabit } from '../src/data/models';
import { type Cells, adoptGuest, applyCells, hasData, isCopy, type Journal, merge, newJournal, partOf, pearlTotal, touch } from '../src/logic/cells';
import cases from './sync-cases.json';

const T = new Date(2026, 11, 16, 10).getTime();
/** Một máy: trạng thái và sổ ghi mốc. Mỗi thao tác xong là chấm mốc. */
class Device {
  t = T;
  s = new AppState(() => new Date(this.t), false);
  j: Journal;
  constructor(id: string) {
    this.j = { ...newJournal(), device: id };
  }
  do(f: (s: AppState) => void, after = 1000) {
    this.t += after;
    f(this.s);
    touch(this.j, this.s, this.t);
    return this;
  }
}
/** Đồng bộ qua một "máy chủ" trong bộ nhớ, đúng thứ tự như thật: kéo, gộp, đẩy. */
function sync(d: Device, server: Cells) {
  touch(d.j, d.s, d.t);
  if (merge(d.j.cells, structuredClone(server))) applyCells(d.s, d.j.cells);
  Object.assign(server, structuredClone(d.j.cells));
}
const adopt = (d: Device, server: Cells) => {
  adoptGuest(d.j, structuredClone(server));
  applyCells(d.s, d.j.cells);
};
const live = (c: Cells) => Object.fromEntries(Object.entries(c).filter(([, v]) => v[1] !== null).map(([k, v]) => [k, v[1]]));
const habit = (id: string, name = id) => makeHabit({ id, name, startKey: '2026-12-01' });

describe('ô dữ liệu: ca thử chung với app', () => {
  it('trải trạng thái ra đúng các ô, không có tâm trạng và cài đặt riêng của máy', () => {
    const d = new Device('may1');
    d.do((s) => s.fromJson(structuredClone(cases.state)));
    expect(live(d.j.cells)).toEqual(cases.cells);
    expect(JSON.stringify(d.j.cells)).not.toContain('riêng tư');
  });
  it('dựng lại trạng thái từ các ô', () => {
    const d = new Device('may2');
    applyCells(d.s, Object.fromEntries(Object.entries(cases.cells).map(([k, v]) => [k, [5, v]])) as Cells);
    d.j.cells = Object.fromEntries(Object.entries(cases.cells).map(([k, v]) => [k, [5, v]])) as Cells;
    expect(touch(d.j, d.s, T)).toBe(false); // không sinh thay đổi giả
    expect(d.s.profile.blocked).toEqual(['youtube', 'tiktok', 'facebook', 'instagram', 'threads', 'lienquan']);
    expect(d.s.pearls).toBe(12.4);
    expect(d.s.owned.sort()).toEqual(['day', 'gold', 'night']);
  });
  it('chia phần', () => {
    for (const [p, part] of Object.entries(cases.parts)) expect(partOf(p), p).toBe(part);
  });
  for (const c of cases.merge)
    it(`gộp: ${c.name}`, () => {
      const local = structuredClone(c.local) as unknown as Cells;
      expect(merge(local, c.remote as unknown as Cells)).toBe(c.won);
      expect(local).toEqual(c.out);
    });
});

describe('hai máy dùng chung một tài khoản', () => {
  it('máy mới tinh không đè hồ sơ của tài khoản', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => ((s.profile.name = 'An'), (s.profile.onboarded = true)));
    sync(a, server);
    const b = new Device('b');
    sync(b, server);
    expect([b.s.profile.name, b.s.profile.onboarded]).toEqual(['An', true]);
  });
  it('mất mạng, mỗi máy làm một việc: có đủ cả hai, ngọc trai cộng dồn', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => (s.saveHabit(habit('h1')), s.saveHabit(habit('h2')), (s.pearls = 10)));
    sync(a, server);
    const b = new Device('b');
    sync(b, server);
    a.do((s) => s.toggleHabit(s.habits[0]));
    b.do((s) => s.toggleHabit(s.habits[1]), 5000);
    sync(a, server);
    sync(b, server);
    sync(a, server);
    for (const d of [a, b]) {
      expect(d.s.ticks.h1).toEqual(['2026-12-16']);
      expect(d.s.ticks.h2).toEqual(['2026-12-16']);
      expect(d.s.pearls).toBe(10.4);
    }
  });
  it('xoá việc trên một máy thì máy kia cũng mất, không sống lại', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => s.addTask({ id: 't', title: 'x', dueKey: '2026-12-16', minutes: null, doneAt: null }));
    sync(a, server);
    const b = new Device('b');
    sync(b, server);
    a.do((s) => s.removeTask(s.tasks[0]));
    sync(a, server);
    b.do((s) => (s.profile.pledge = 'cố lên'));
    sync(b, server);
    sync(a, server);
    expect([a.s.tasks, b.s.tasks]).toEqual([[], []]);
    expect(a.s.profile.pledge).toBe('cố lên');
  });
  it('cùng sửa một thói quen: bản sửa sau cùng thắng, dù máy kia gửi lên trước', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => s.saveHabit(habit('h')));
    sync(a, server);
    const b = new Device('b');
    sync(b, server);
    a.do((s) => s.saveHabit({ ...s.habits[0], name: 'sửa trước' }), 1000);
    b.do((s) => s.saveHabit({ ...s.habits[0], name: 'sửa sau' }), 9000);
    a.do((s) => (s.profile.reward = 'phim'), 60_000); // sửa thứ khác không kéo mốc thói quen theo
    sync(b, server);
    sync(a, server);
    expect([a.s.habits[0].name, b.s.habits[0].name]).toEqual(['sửa sau', 'sửa sau']);
  });
  it('đồng hồ chạy chậm vẫn sửa đè được bản vừa nhận', () => {
    const server: Cells = { 'profile/name': [T + 1e9, 'Cũ'] };
    const a = new Device('a');
    sync(a, server);
    a.do((s) => (s.profile.name = 'Mới'));
    sync(a, server);
    expect(server['profile/name']).toEqual([T + 1e9 + 1, 'Mới']);
  });
  it('đồng bộ lặp lại nhiều lần không sinh thay đổi', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => s.fromJson(structuredClone(cases.state)));
    const b = new Device('b');
    for (const d of [a, b, a, b]) sync(d, server);
    const before = JSON.stringify(server);
    for (const d of [a, b, a, b]) sync(d, ((d.t += 60_000), server));
    expect(JSON.stringify(server)).toBe(before);
  });
  it('gặp loại dữ liệu của bản mới hơn thì để yên, không xoá', () => {
    const server: Cells = { 'ghichu/1': [5, 'bản sau mới có'], 'profile/truongMoi': [5, 'x'] };
    const a = new Device('a');
    sync(a, server);
    a.do((s) => (s.profile.name = 'An'));
    sync(a, server);
    expect([server['ghichu/1'], server['profile/truongMoi']]).toEqual([[5, 'bản sau mới có'], [5, 'x']]);
  });
  it('cả hai cùng tiêu ngọc trai khi mất mạng: không âm, kiếm thêm vẫn lên', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => (s.pearls = 30));
    sync(a, server);
    const b = new Device('b');
    sync(b, server);
    a.do((s) => (s.pearls = 0));
    b.do((s) => (s.pearls = 5));
    for (const d of [a, b, a]) sync(d, server);
    expect([a.s.pearls, b.s.pearls]).toEqual([0, 0]);
    a.do((s) => (s.pearls = 5));
    for (const d of [a, b]) sync(d, server);
    expect([a.s.pearls, b.s.pearls]).toEqual([5, 5]);
  });
  it('sửa một việc không làm mất đối tượng đang mở trên màn hình', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => (s.saveHabit(habit('h1')), s.saveHabit(habit('h2'))));
    sync(a, server);
    const keep = a.s.habits[0];
    server['habits/h2'] = [T + 1e6, { ...(server['habits/h2'][1] as object), name: 'đổi' }];
    sync(a, server);
    expect(a.s.habits[0]).toBe(keep);
    expect(a.s.habits[1].name).toBe('đổi');
  });
});

describe('khách đăng nhập vào tài khoản đã có dữ liệu', () => {
  it('gộp: giữ hồ sơ của tài khoản, thêm thói quen và ngọc trai của khách', () => {
    const server: Cells = {};
    sync(new Device('a').do((s) => ((s.profile.name = 'An'), (s.pearls = 10), s.saveHabit(habit('h1')))), server);
    const b = new Device('b').do((s) => ((s.profile.name = 'Khách'), (s.profile.pledge = 'của khách'), (s.pearls = 3), s.saveHabit(habit('h9')), s.saveHabit(habit('h8'))), 90_000);
    b.do((s) => (s.habits = s.habits.filter((h) => h.id !== 'h8')));
    adopt(b, server);
    expect(b.s.pearls).toBe(13); // gộp xong ngay trên máy, chưa cần gửi
    sync(b, server);
    expect(b.s.profile.name).toBe('An');
    expect(b.s.profile.pledge).toBe('của khách'); // tài khoản chưa có thì lấy của khách
    expect(b.s.habits.map((h) => h.id).sort()).toEqual(['h1', 'h9']);
    expect(b.s.pearls).toBe(13);
  });
  it('máy này là bản chép từ máy kia (xuất, nhập file): ngọc trai không bị tính hai lần', () => {
    const server: Cells = {};
    const a = new Device('a').do((s) => ((s.pearls = 10), s.saveHabit(habit('h1'))));
    const b = new Device('b').do((s) => s.fromJson(structuredClone(a.s.toJson())));
    b.do((s) => (s.pearls = 12)); // rồi kiếm thêm 2
    sync(a, server);
    expect(isCopy(b.j.cells, server)).toBe(true);
    adopt(b, server);
    sync(b, server);
    expect([b.s.pearls, b.s.habits.length]).toEqual([12, 1]);
    expect(isCopy({ 'habits/x': [1, {}] }, server)).toBe(false);
  });
  it('gộp dữ liệu từng thuộc tài khoản khác: tổng ngọc trai giữ nguyên, mã máy mới', () => {
    const j = { ...newJournal(), device: 'cu', cells: { 'pearls/cu': [5, 4], 'pearls/khac': [5, 6], 'tasks/x': [5, null] } as Cells };
    adoptGuest(j, {});
    expect(j.device).not.toBe('cu');
    expect(pearlTotal(j.cells)).toBe(10);
    expect(Object.keys(j.cells)).toEqual([`pearls/${j.device}`]);
  });
  it('một ô hỏng không làm hỏng dữ liệu trên máy', () => {
    const a = new Device('a').do((s) => s.saveHabit(habit('h1')));
    expect(() => applyCells(a.s, { 'profile/name': [5, 'Lạ'], 'habits/x': [5, 'không phải bản ghi'] })).toThrow();
    expect([a.s.habits.length, a.s.profile.name]).toEqual([1, '']);
  });
  it('biết khi nào máy có dữ liệu', () => {
    expect(hasData({})).toBe(false);
    expect(hasData({ 'tasks/x': [1, null], 'profile/tone': [1, 'fun'] })).toBe(false);
    expect(hasData({ 'profile/onboarded': [1, true] })).toBe(true);
    expect(hasData({ 'habits/h': [1, {}] })).toBe(true);
  });
});
