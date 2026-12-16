// Danh mục clip đọc từ Firebase Realtime Database.
import { type Clip, useCatalog } from './clips';

export interface Catalog {
  version: string;
  base: string;
  clips: Clip[];
}
type Json = Record<string, unknown>;
const isObj = (v: unknown): v is Json => !!v && typeof v === 'object' && !Array.isArray(v);
// Database bỏ hẳn ô null và danh sách rỗng, nên thiếu nghĩa là rỗng.
const list = (v: unknown) => (Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string') : []);

function clipFrom(v: unknown): Clip | null {
  if (!isObj(v)) return null;
  const s = (k: string) => (typeof v[k] === 'string' ? (v[k] as string) : '');
  const c: Clip = {
    id: s('id'), file: s('file'), title: s('title'), author: s('author'), theme: s('theme'), sport: s('sport') || null, motive: list(v.motive),
    format: s('format'), energy: s('energy'), need: s('need'), lang: s('lang'), sec: Number(v.sec), moment: list(v.moment), flags: list(v.flags),
  };
  const ok = c.id && c.file && c.title && c.theme && c.format && c.need && c.lang && ['calm', 'warm', 'intense'].includes(c.energy) && c.sec > 0;
  return ok ? c : null;
}

/** null khi danh mục không dùng được, lúc đó app giữ danh mục đang có. */
export function parseCatalog(raw: unknown): Catalog | null {
  if (!isObj(raw) || typeof raw.version !== 'string' || typeof raw.base !== 'string' || !raw.base.startsWith('https://') || !isObj(raw.clips)) return null;
  const clips = Object.values(raw.clips).map(clipFrom).filter((c) => c !== null);
  return clips.length ? { version: raw.version, base: raw.base, clips } : null;
}

const db = 'https://disgret-video-default-rtdb.asia-southeast1.firebasedatabase.app/catalog';
const KEY = 'disgret.catalog';

/** Danh mục mới nếu khác phiên bản đang dùng. null khi không có gì mới hoặc không hỏi được. */
export async function refreshCatalog(current: string, get: (url: string) => Promise<Response> = fetch): Promise<Catalog | null> {
  const json = async (url: string): Promise<unknown> => {
    const r = await get(url);
    return r.ok ? r.json() : null;
  };
  try {
    const version = await json(`${db}/version.json`);
    return !version || version === current ? null : parseCatalog(await json(`${db}.json`));
  } catch {
    return null;
  }
}

/** Dùng danh mục đã lưu từ lần trước rồi hỏi danh mục mới ở nền. */
export async function startCatalog() {
  let saved: Catalog | null = null;
  try {
    saved = parseCatalog(JSON.parse(localStorage.getItem(KEY) ?? 'null'));
  } catch { /* bản lưu hỏng: dùng danh mục đóng gói sẵn */ }
  if (saved) useCatalog(saved);
  const fresh = await refreshCatalog(saved?.version ?? '');
  if (!fresh) return;
  useCatalog(fresh);
  try {
    localStorage.setItem(KEY, JSON.stringify(fresh));
  } catch { /* hết chỗ lưu: lần sau hỏi lại */ }
}
