// Gọi Firebase (project disgret) qua REST: đăng nhập bằng email và kho dữ liệu của từng tài khoản.
// Khoá dưới đây là khoá công khai của trang web, không phải mật khẩu; quyền đọc ghi do firestore.rules quyết định.
import type { Cells } from './cells';

const emulator = import.meta.env.MODE === 'emulator'; // vite --mode emulator: dùng Firebase giả lập trên máy
const KEY = emulator ? 'gia-lap' : 'AIzaSyAQ0UU22mDcp3xOWnMYhpTGw1bycOQpLow';
const PROJECT = emulator ? 'demo-disgret' : 'disgret';
const auth = emulator ? 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1' : 'https://identitytoolkit.googleapis.com/v1';
const token = emulator ? 'http://127.0.0.1:9099/securetoken.googleapis.com/v1' : 'https://securetoken.googleapis.com/v1';
const store = emulator ? 'http://127.0.0.1:8085/v1' : 'https://firestore.googleapis.com/v1';
const root = `projects/${PROJECT}/databases/(default)/documents`;

/** code: 'OFFLINE' khi không tới được máy chủ, còn lại là mã của Firebase. */
export class CloudError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}
export interface Login {
  uid: string;
  email: string;
  refresh: string;
  id: string; // dùng trong khoảng 1 giờ
}
export interface Part {
  cells: Cells;
  updateTime: string;
}

async function call(url: string, init: RequestInit = {}): Promise<Record<string, unknown>> {
  let res: Response, text: string;
  try {
    res = await fetch(url, { ...init, signal: AbortSignal.timeout(15_000) });
    text = await res.text();
  } catch {
    throw new CloudError('OFFLINE');
  }
  let body: unknown;
  try {
    body = JSON.parse(text || '{}');
  } catch {
    throw new CloudError('OFFLINE'); // trang đăng nhập của wifi công cộng trả về HTML
  }
  if (res.ok) return body as Record<string, unknown>;
  const e = ((Array.isArray(body) ? body[0] : body) as { error?: { status?: string; message?: string } }).error ?? {};
  // Phần đăng nhập để mã trong message ("WEAK_PASSWORD : ..."), kho dữ liệu để mã trong status.
  const word = (e.message ?? '').split(' ')[0];
  throw new CloudError(/^[A-Z_]{6,}$/.test(word) ? word : (e.status ?? `HTTP_${res.status}`));
}
const post = (url: string, body: unknown, headers: Record<string, string> = {}) => call(url, { method: 'POST', headers: { 'Content-Type': 'application/json', ...headers }, body: JSON.stringify(body) });

const enter = async (how: string, email: string, password: string): Promise<Login> => {
  const r = await post(`${auth}/accounts:${how}?key=${KEY}`, { email, password, returnSecureToken: true });
  return { uid: r.localId as string, email: r.email as string, refresh: r.refreshToken as string, id: r.idToken as string };
};
export const signUp = (email: string, password: string) => enter('signUp', email, password);
export const signIn = (email: string, password: string) => enter('signInWithPassword', email, password);
export const sendReset = (email: string) => post(`${auth}/accounts:sendOobCode?key=${KEY}`, { requestType: 'PASSWORD_RESET', email }, { 'X-Firebase-Locale': 'vi' });
export const checkUser = (id: string) => post(`${auth}/accounts:lookup?key=${KEY}`, { idToken: id });
export const deleteUser = (id: string) => post(`${auth}/accounts:delete?key=${KEY}`, { idToken: id });
export async function refreshId(refresh: string): Promise<{ id: string; refresh: string }> {
  const r = await call(`${token}/token?key=${KEY}`, { method: 'POST', body: new URLSearchParams({ grant_type: 'refresh_token', refresh_token: refresh }) });
  return { id: r.id_token as string, refresh: r.refresh_token as string };
}

const bearer = (id: string) => ({ Authorization: `Bearer ${id}` });
export async function pull(uid: string, id: string): Promise<Record<string, Part>> {
  const out: Record<string, Part> = {};
  let page = '';
  do {
    const r = await call(`${store}/${root}/users/${uid}/parts?pageSize=100${page && `&pageToken=${encodeURIComponent(page)}`}`, { headers: bearer(id) });
    for (const d of (r.documents ?? []) as { name: string; updateTime: string; fields: { cells: { stringValue: string } } }[])
      out[d.name.split('/').pop()!] = { cells: JSON.parse(d.fields.cells.stringValue), updateTime: d.updateTime };
    page = (r.nextPageToken as string) ?? '';
  } while (page);
  return out;
}
/** Ghi nhiều phần một lượt, chỉ khi chưa ai ghi chen vào. Bị chen thì lỗi và không phần nào được ghi. */
export const push = (uid: string, id: string, parts: { part: string; cells: Cells; updateTime?: string }[]) =>
  post(
    `${store}/${root}:commit`,
    {
      writes: parts.map((p) => ({
        update: { name: `${root}/users/${uid}/parts/${p.part}`, fields: { cells: { stringValue: JSON.stringify(p.cells) } } },
        currentDocument: p.updateTime ? { updateTime: p.updateTime } : { exists: false },
      })),
    },
    bearer(id),
  );
export const erase = (uid: string, id: string, parts: string[]) => post(`${store}/${root}:commit`, { writes: parts.map((p) => ({ delete: `${root}/users/${uid}/parts/${p}` })) }, bearer(id));
export const isConflict = (e: unknown) => e instanceof CloudError && ['FAILED_PRECONDITION', 'ABORTED', 'ALREADY_EXISTS', 'NOT_FOUND'].includes(e.code);
