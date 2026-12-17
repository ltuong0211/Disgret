// Tài khoản: phiên đăng nhập và việc đồng bộ. Dữ liệu trên máy luôn là gốc; mất mạng thì app vẫn chạy, có mạng lại thì gộp.
import { useSyncExternalStore } from 'react';
import { newId } from '../data/models';
import { type AppState, app } from '../data/store';
import { adoptGuest, type Cells, hasData, merge, partOf, touch } from './cells';
import * as cloud from './cloud';
import { CloudError, type Login } from './cloud';

const KEY = 'disgret.account';
export interface Session {
  uid: string;
  email: string;
  refresh: string;
}
type Status = 'idle' | 'syncing' | 'ok' | 'offline' | 'error';
/** Vào tài khoản mà cả hai bên đều có dữ liệu: phải hỏi người dùng. foreign = dữ liệu trên máy là của tài khoản khác. */
export interface Ask {
  login: Login;
  foreign: boolean;
  remote: Cells;
}

const goneCodes = ['USER_NOT_FOUND', 'EMAIL_NOT_FOUND'];
const expiredCodes = ['TOKEN_EXPIRED', 'INVALID_REFRESH_TOKEN', 'USER_DISABLED', 'INVALID_ID_TOKEN', 'UNAUTHENTICATED', 'MISSING_REFRESH_TOKEN', 'INVALID_GRANT'];

export class Account {
  constructor(
    private s: AppState = app,
    private persist = true,
  ) {}

  session: Session | null = null;
  status: Status = 'idle';
  lastAt: Date | null = null;
  /** Câu báo cho người dùng khi bị đăng xuất ngoài ý muốn. */
  notice = '';
  private id = ''; // mã vào cửa, sống 1 giờ, chỉ giữ trong bộ nhớ
  private idAt = 0;
  private running: Promise<void> | null = null;
  private again = false;
  private closing = false; // đang xoá tài khoản: không đồng bộ chen vào
  private timer: ReturnType<typeof setTimeout> | undefined;

  private v = 0;
  private subs = new Set<() => void>();
  subscribe = (f: () => void) => (this.subs.add(f), () => void this.subs.delete(f));
  version = () => this.v;
  private set(o: Partial<Pick<Account, 'session' | 'status' | 'lastAt' | 'notice'>>) {
    Object.assign(this, o);
    if ('session' in o && this.persist) localStorage.setItem(KEY, JSON.stringify(this.session ?? { notice: this.notice }));
    this.v++;
    this.subs.forEach((f) => f());
  }

  load() {
    let saved: Partial<Session & { notice: string }> = {};
    try {
      saved = JSON.parse(localStorage.getItem(KEY) ?? '{}');
    } catch {}
    this.session = saved.uid ? (saved as Session) : null;
    this.notice = saved.notice ?? '';
    this.id = '';
    this.v++;
    this.subs.forEach((f) => f());
  }

  // ---------- Vào, ra ----------

  signUp = async (email: string, password: string) => this.enter(await cloud.signUp(email.trim(), password));
  signIn = async (email: string, password: string) => this.enter(await cloud.signIn(email.trim(), password));
  reset = (email: string) => cloud.sendReset(email.trim());

  /** Trả về Ask nếu cần người dùng chọn; chưa chọn thì chưa tính là đã đăng nhập. */
  private async enter(login: Login): Promise<Ask | null> {
    const remote: Cells = Object.assign({}, ...Object.values(await cloud.pull(login.uid, login.id)).map((p) => p.cells));
    const j = this.s.journal;
    touch(j, this.s, this.s.now().getTime());
    if (j.owner !== login.uid) {
      const foreign = !!j.owner;
      if (hasData(j.cells) && (foreign || hasData(remote))) return { login, foreign, remote };
      this.adopt(remote);
    }
    await this.finish(login);
    return null;
  }
  async choose(ask: Ask, how: 'merge' | 'replace') {
    if (how === 'replace') this.s.forget();
    this.adopt(ask.remote);
    await this.finish(ask.login);
  }
  private adopt(remote: Cells) {
    adoptGuest(this.s.journal, remote);
    this.s.receive(this.s.journal.cells);
  }
  private async finish(login: Login) {
    // Mỗi lần vào là một mã máy mới: hai máy chép cùng một bản sao lưu cũng không dùng chung ô ngọc trai.
    Object.assign(this.s.journal, { owner: login.uid, device: newId() });
    this.s.save();
    this.id = login.id;
    this.idAt = Date.now();
    this.set({ session: { uid: login.uid, email: login.email, refresh: login.refresh }, notice: '', lastAt: null });
    await this.sync();
  }

  /** Thử gửi nốt rồi ra. wipe = xoá dữ liệu khỏi máy này (trên tài khoản vẫn còn). */
  async signOut(wipe: boolean) {
    clearTimeout(this.timer);
    await this.running;
    this.id = '';
    if (wipe) this.s.forget();
    this.set({ session: null, status: 'idle', lastAt: null, notice: '' });
  }
  /** Xoá dữ liệu trên mạng rồi xoá tài khoản. Dữ liệu trên máy này vẫn còn. */
  async remove(password: string) {
    clearTimeout(this.timer);
    this.closing = true;
    try {
      await this.running;
      const { id, uid } = await cloud.signIn(this.session!.email, password);
      const parts = Object.keys(await cloud.pull(uid, id));
      if (parts.length) await cloud.erase(uid, id, parts);
      await cloud.deleteUser(id);
      // Máy khác có thể vừa kịp gửi lên giữa hai bước trên: quét lại cho sạch.
      try {
        const late = Object.keys(await cloud.pull(uid, id));
        if (late.length) await cloud.erase(uid, id, late);
      } catch {}
      this.leave('');
    } finally {
      this.closing = false;
    }
  }
  /** Tài khoản không còn: dữ liệu trên máy trở lại thành của khách. */
  private leave(notice: string) {
    Object.assign(this.s.journal, { owner: null, synced: false, dirty: true });
    this.s.save();
    this.id = '';
    this.set({ session: null, status: 'idle', lastAt: null, notice });
  }

  // ---------- Đồng bộ ----------

  /** Gọi sau mỗi lần sửa: gom vài giây rồi gửi một lần. */
  soon = (ms = 2000) => {
    if (!this.session) return;
    clearTimeout(this.timer);
    this.timer = setTimeout(() => void this.sync(), ms);
  };

  sync(): Promise<void> {
    if (!this.session || this.closing) return Promise.resolve();
    if (this.running) {
      this.again = true; // có thay đổi trong lúc đang gửi: chạy thêm một lượt
      return this.running;
    }
    this.running = (async () => {
      do {
        this.again = false;
        await this.once();
      } while (this.again && this.session);
    })().finally(() => (this.running = null));
    return this.running;
  }

  private async once() {
    this.set({ status: 'syncing' });
    let renewed = false;
    try {
      for (let i = 0; ; i++) {
        try {
          await this.exchange();
          break;
        } catch (e) {
          if (e instanceof CloudError && ['UNAUTHENTICATED', 'PERMISSION_DENIED'].includes(e.code) && !renewed) {
            renewed = true; // mã vào cửa không còn dùng được: xin mã mới
            this.id = '';
          } else if (!cloud.isConflict(e) || i >= 5) throw e; // máy khác vừa ghi chen vào: kéo lại, gộp lại
        }
      }
      this.set(this.session ? { status: 'ok', lastAt: this.s.now() } : { status: 'idle' });
    } catch (e) {
      const code = e instanceof CloudError ? e.code : '';
      if (goneCodes.includes(code)) this.leave('Tài khoản này không còn nữa. Dữ liệu vẫn còn trên máy này.');
      else if (expiredCodes.includes(code)) {
        this.id = '';
        this.set({ session: null, status: 'idle', notice: 'Phiên đăng nhập đã hết hạn. Đăng nhập lại để đồng bộ tiếp.' });
      } else {
        this.s.journal.dirty = true;
        if (code !== 'OFFLINE') console.error('Đồng bộ lỗi', e);
        this.set({ status: code === 'OFFLINE' ? 'offline' : 'error' });
      }
    }
  }

  private async exchange() {
    const ss = this.session!;
    if (!this.id || Date.now() - this.idAt > 50 * 60_000) {
      const r = await cloud.refreshId(ss.refresh);
      this.id = r.id;
      this.idAt = Date.now();
      if (r.refresh !== ss.refresh) this.set({ session: { ...ss, refresh: r.refresh } });
    }
    const remote = await cloud.pull(ss.uid, this.id);
    const s = this.s;
    const mine = () => this.session?.uid === ss.uid && s.journal.owner === ss.uid;
    if (this.session?.uid !== ss.uid) return; // vừa đăng xuất ở thẻ khác
    if (!mine()) return this.set({ session: null, notice: 'Đăng nhập lại để đồng bộ tiếp.' }); // sổ trên máy bị mất
    const j = s.journal;
    // Kho trống dù từng đồng bộ: có thể tài khoản đã bị xoá ở máy khác. Hỏi lại trước khi đẩy dữ liệu lên.
    if (!Object.keys(remote).length && j.synced) await cloud.checkUser(this.id);
    const merged = { ...j.cells };
    let won = false;
    for (const p of Object.values(remote)) won = merge(merged, p.cells) || won;
    if (won) s.receive(merged);

    const parts = new Map<string, Cells>(), stale = new Set<string>();
    for (const [path, c] of Object.entries(j.cells)) {
      const part = partOf(path);
      if (!parts.has(part)) parts.set(part, {});
      parts.get(part)![path] = c;
      if (remote[part]?.cells[path]?.[0] !== c[0]) stale.add(part);
    }
    j.dirty = false;
    if (stale.size) await cloud.push(ss.uid, this.id, [...stale].map((part) => ({ part, cells: parts.get(part)!, updateTime: remote[part]?.updateTime })));
    if (!mine()) return;
    s.journal.synced = true; // không dùng j: thẻ khác có thể vừa thay sổ
    s.save();
  }
}

export const account = new Account();
export function useAccount() {
  useSyncExternalStore(account.subscribe, account.version);
  return account;
}

/** Đồng bộ khi mở trang, quay lại trang, có mạng lại, sau mỗi lần sửa và mỗi 2 phút khi trang đang hiện. */
export function startAccount() {
  account.load();
  app.afterChange = () => account.soon();
  const now = () => document.visibilityState === 'visible' && void account.sync();
  // Quay lại trang liên tục thì thôi, nhưng còn thứ chưa gửi thì gửi luôn (kể cả lúc vừa rời trang).
  const back = () => (app.journal.dirty || (!document.hidden && Date.now() - (account.lastAt?.getTime() ?? 0) > 10_000)) && void account.sync();
  document.addEventListener('visibilitychange', back);
  addEventListener('focus', back);
  addEventListener('online', now);
  setInterval(now, 120_000); // thưa để không tốn lượt đọc miễn phí
  addEventListener('storage', (e) => e.key === KEY && account.load()); // đăng nhập, đăng xuất ở thẻ khác
  now();
}

export function errorText(e: unknown): string {
  const code = e instanceof CloudError ? e.code : '';
  const texts: Record<string, string> = {
    EMAIL_EXISTS: 'Email này đã có tài khoản. Bạn đăng nhập nhé.',
    INVALID_LOGIN_CREDENTIALS: 'Email hoặc mật khẩu không đúng.',
    INVALID_PASSWORD: 'Email hoặc mật khẩu không đúng.',
    EMAIL_NOT_FOUND: 'Email hoặc mật khẩu không đúng.',
    INVALID_EMAIL: 'Email này chưa đúng.',
    WEAK_PASSWORD: 'Mật khẩu cần ít nhất 8 ký tự.',
    TOO_MANY_ATTEMPTS_TRY_LATER: 'Thử sai nhiều lần quá. Đợi vài phút rồi thử lại nhé.',
    USER_DISABLED: 'Tài khoản này đang bị khoá.',
    OFFLINE: 'Không có mạng. Thử lại sau nhé.',
  };
  return texts[code] ?? 'Có lỗi, thử lại sau nhé.';
}
