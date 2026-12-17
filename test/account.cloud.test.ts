// Thử tài khoản và đồng bộ với Firebase giả lập. Chạy bằng: npm run test:cloud
import { describe, expect, it } from 'vitest';
import { AppState } from '../src/data/store';
import { makeHabit } from '../src/data/models';
import { Account, errorText } from '../src/logic/account';
import { newJournal } from '../src/logic/cells';
import * as cloud from '../src/logic/cloud';

const on = import.meta.env.MODE === 'emulator';
let n = 0;
const mail = () => `thu-${Date.now()}-${++n}@example.com`;
const PW = 'mat-khau-thu';
const device = () => {
  const s = new AppState(() => new Date(), false);
  return { s, a: new Account(s, false) };
};
const habit = (id: string) => makeHabit({ id, name: id, startKey: '2026-01-01' });
const add = (d: ReturnType<typeof device>, id: string) => d.s.saveHabit(habit(id));
const ids = (d: ReturnType<typeof device>) => d.s.habits.map((h) => h.id).sort();
const code = (p: Promise<unknown>) => p.then(() => 'OK', (e) => (e as cloud.CloudError).code);

describe.skipIf(!on)('tài khoản với Firebase giả lập', () => {
  it('tạo tài khoản trên máy có dữ liệu, đăng nhập ở máy mới thì thấy đủ', async () => {
    const email = mail(), one = device(), two = device();
    one.s.profile.name = 'An';
    one.s.profile.onboarded = true;
    add(one, 'h1');
    one.s.toggleHabit(one.s.habits[0]);
    one.s.moods['2026-12-15'] = { score: 1, reasons: [], text: 'chuyện riêng' };
    one.s.changed();
    expect(await one.a.signUp(email, PW)).toBeNull();
    expect(one.a.status).toBe('ok');
    expect(await two.a.signIn(email, PW)).toBeNull();
    expect([two.s.profile.name, two.s.profile.onboarded, ids(two), two.s.pearls]).toEqual(['An', true, ['h1'], 0.4]);
    expect(two.s.moods).toEqual({}); // tâm trạng không rời máy
  });

  it('hai máy gửi lên cùng một lúc: không mất bên nào', async () => {
    const email = mail(), one = device(), two = device();
    await one.a.signUp(email, PW);
    await two.a.signIn(email, PW);
    add(one, 'h1');
    add(two, 'h2');
    two.s.addTask({ id: 't', title: 'x', dueKey: '2026-12-16', minutes: null, doneAt: null });
    await Promise.all([one.a.sync(), two.a.sync()]);
    await Promise.all([one.a.sync(), two.a.sync()]);
    expect([ids(one), ids(two), one.s.tasks.length]).toEqual([['h1', 'h2'], ['h1', 'h2'], 1]);
  });

  it('sửa ngay trong lúc đang đồng bộ: vẫn được gửi', async () => {
    const email = mail(), one = device(), two = device();
    await one.a.signUp(email, PW);
    add(one, 'h1');
    const p = one.a.sync();
    add(one, 'h2');
    await one.a.sync();
    await p;
    expect(one.s.journal.dirty).toBe(false);
    await two.a.signIn(email, PW);
    expect(ids(two)).toEqual(['h1', 'h2']);
  });

  it('cả hai bên đều có dữ liệu: hỏi; chưa chọn thì chưa đổi gì', async () => {
    const email = mail(), one = device(), two = device(), three = device();
    add(one, 'h1');
    await one.a.signUp(email, PW);
    add(two, 'khach');
    const ask = await two.a.signIn(email, PW);
    expect(ask?.foreign).toBe(false);
    expect([two.a.session, ids(two)]).toEqual([null, ['khach']]);
    await two.a.choose(ask!, 'merge');
    expect(ids(two)).toEqual(['h1', 'khach']);
    add(three, 'bo');
    await three.a.choose((await three.a.signIn(email, PW))!, 'replace');
    expect(ids(three)).toEqual(['h1', 'khach']);
    await two.a.sync();
    expect(ids(two)).toEqual(['h1', 'khach']); // "bo" không lẫn vào tài khoản
  });

  it('máy dùng chung: đăng xuất rồi người khác vào thì không lẫn dữ liệu', async () => {
    const pc = device(), an = mail(), binh = mail();
    add(pc, 'cua-an');
    await pc.a.signUp(an, PW);
    await pc.a.signOut(true);
    expect([ids(pc), pc.a.session]).toEqual([[], null]);
    expect(await pc.a.signUp(binh, PW)).toBeNull();
    add(pc, 'cua-binh');
    await pc.a.sync();
    await pc.a.signOut(false); // giữ dữ liệu trên máy
    const ask = await pc.a.signIn(an, PW);
    expect(ask?.foreign).toBe(true);
    await pc.a.choose(ask!, 'replace');
    expect(ids(pc)).toEqual(['cua-an']);
  });

  it('đăng xuất giữ dữ liệu, sửa, đăng nhập lại: không hỏi, không mất, không cộng đôi ngọc trai', async () => {
    const email = mail(), one = device();
    one.s.pearls = 7;
    add(one, 'h1');
    await one.a.signUp(email, PW);
    await one.a.signOut(false);
    add(one, 'h2');
    expect(await one.a.signIn(email, PW)).toBeNull();
    expect([ids(one), one.s.pearls]).toEqual([['h1', 'h2'], 7]);
  });

  it('xoá tài khoản: máy khác không đẩy dữ liệu trở lại, dữ liệu trên máy vẫn còn', async () => {
    const email = mail(), one = device(), two = device();
    add(one, 'h1');
    await one.a.signUp(email, PW);
    await two.a.signIn(email, PW);
    expect(await code(one.a.remove('sai-mat-khau'))).toMatch(/INVALID/);
    expect(one.a.session).not.toBeNull();
    const uid = one.a.session!.uid;
    await one.a.remove(PW);
    expect([one.a.session, ids(one)]).toEqual([null, ['h1']]);
    add(two, 'h2');
    await two.a.sync();
    expect([two.a.session, ids(two)]).toEqual([null, ['h1', 'h2']]);
    expect(two.a.notice).toContain('không còn');
    const left = await fetch(`http://127.0.0.1:8085/v1/projects/demo-disgret/databases/(default)/documents/users/${uid}/parts`, { headers: { Authorization: 'Bearer owner' } }).then((r) => r.json());
    expect(left.documents ?? []).toEqual([]);
  });

  it('sổ đồng bộ trên máy bị mất: mời đăng nhập lại, không tự cộng đôi ngọc trai', async () => {
    const email = mail(), one = device();
    one.s.pearls = 7;
    add(one, 'h1');
    await one.a.signUp(email, PW);
    one.s.journal = newJournal();
    await one.a.sync();
    expect([one.a.session, one.a.notice]).toEqual([null, 'Đăng nhập lại để đồng bộ tiếp.']);
    expect(ids(one)).toEqual(['h1']);
  });

  it('hai máy chép cùng một bản sao lưu: ngọc trai kiếm ở mỗi máy vẫn cộng đủ', async () => {
    const email = mail(), one = device(), two = device();
    one.s.pearls = 10;
    add(one, 'h1');
    await one.a.signUp(email, PW);
    await one.a.signOut(false);
    two.s.fromJson(structuredClone(one.s.toJson()));
    two.s.journal = structuredClone(one.s.journal);
    for (const d of [one, two]) expect(await d.a.signIn(email, PW)).toBeNull();
    for (const d of [one, two]) ((d.s.pearls += 2), d.s.changed());
    for (const d of [one, two, one]) await d.a.sync();
    expect([one.s.pearls, two.s.pearls]).toEqual([14, 14]);
  });

  it('mã vào cửa hết hạn thì tự xin mã mới', async () => {
    const one = device(), inside = one.a as unknown as { id: string; idAt: number };
    await one.a.signUp(mail(), PW);
    // Máy chủ từ chối mã đang giữ: xin mã mới rồi thử lại.
    inside.id = (await cloud.signUp(mail(), PW)).id;
    add(one, 'h1');
    await one.a.sync();
    expect([one.a.status, one.s.journal.dirty]).toEqual(['ok', false]);
    // Mã đã quá 50 phút: không dùng nữa, xin mã mới luôn.
    inside.id = 'hong.hong.hong';
    inside.idAt -= 51 * 60_000;
    add(one, 'h2');
    await one.a.sync();
    expect([one.a.status, one.s.journal.dirty]).toEqual(['ok', false]);
  });

  it('người khác không đọc, không ghi được dữ liệu của mình; không ghi được thứ lạ', async () => {
    const me = await cloud.signUp(mail(), PW), other = await cloud.signUp(mail(), PW);
    await cloud.push(me.uid, me.id, [{ part: 'main', cells: { a: [1, 1] } }]);
    expect(await code(cloud.pull(me.uid, other.id))).toBe('PERMISSION_DENIED');
    expect(await code(cloud.push(me.uid, other.id, [{ part: 'tasks', cells: {} }]))).toBe('PERMISSION_DENIED');
    expect(await code(cloud.erase(me.uid, other.id, ['main']))).toBe('PERMISSION_DENIED');
    expect(await code(cloud.push(me.uid, me.id, [{ part: 'linh-tinh', cells: {} }]))).toBe('PERMISSION_DENIED');
    expect(await code(cloud.push(me.uid, me.id, [{ part: 'y2026', cells: {} }]))).toBe('OK');
  });

  it('lỗi đăng nhập có câu tiếng Việt', async () => {
    const email = mail();
    await cloud.signUp(email, PW);
    const say = (p: Promise<unknown>) => p.then(() => '', errorText);
    expect(await say(cloud.signUp(email, PW))).toContain('đã có tài khoản');
    expect(await say(cloud.signIn(email, 'sai-roi-nhe'))).toContain('không đúng');
    expect(await say(cloud.signUp('khong-phai-email', PW))).toContain('Email');
  });
});
