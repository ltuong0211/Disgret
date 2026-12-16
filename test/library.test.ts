import { expect, test } from 'vitest';
import { profileFrom } from '../src/data/models';
import { refreshCatalog } from '../src/logic/catalog';
import { clipStateFrom, clipUrl, library, pickClips, useCatalog } from '../src/logic/clips';

const row = (id: string) => ({
  id, file: `clips/${id}.ab12cd34.mp4`, title: id, author: '—', theme: 'study', sport: null, motive: [],
  format: 'speech', energy: 'warm', need: 'push', lang: 'vi', sec: 20, moment: ['start'], flags: [],
});
const remote = (version: string, ids: string[]) => ({ version, base: 'https://kho.example/', clips: Object.fromEntries(ids.map((id) => [id, row(id)])) });
/** Máy chủ giả: trả đúng những gì Realtime Database trả ở từng địa chỉ, và ghi lại các lần gọi. */
const server = (cat: { version: string } | null) => {
  const calls: string[] = [];
  const get = async (url: string) => {
    calls.push(url.split('/catalog')[1]);
    if (!cat) throw new TypeError('Failed to fetch');
    return new Response(JSON.stringify(url.endsWith('/version.json') ? cat.version : cat));
  };
  return { calls, get };
};

test('clip đóng gói sẵn trỏ tới kho trên mạng, không còn trong app', () => {
  expect(library).toHaveLength(188);
  for (const c of library) expect(clipUrl(c)).toMatch(/^https:\/\/disgret-video\.web\.app\/clips\/[a-z0-9]+\.[0-9a-f]{8}\.mp4$/);
});
test('có phiên bản mới thì lấy danh mục mới', async () => {
  const s = server(remote('v2', ['n1', 'n2']));
  expect((await refreshCatalog('v1', s.get))?.clips.map((c) => c.id)).toEqual(['n1', 'n2']);
});
test('phiên bản không đổi thì chỉ hỏi phiên bản, không tải lại danh mục', async () => {
  const s = server(remote('v1', ['n1']));
  expect(await refreshCatalog('v1', s.get)).toBeNull();
  expect(s.calls).toEqual(['/version.json']);
});
test('mất mạng thì giữ danh mục cũ, không báo lỗi', async () => {
  expect(await refreshCatalog('v1', server(null).get)).toBeNull();
});
test('máy chủ trả lỗi thì giữ danh mục cũ', async () => {
  expect(await refreshCatalog('v1', async () => new Response('{"error":"Permission denied"}', { status: 401 }))).toBeNull();
});
test('sau khi nhận danh mục mới, app chọn và phát clip mới; clip đã gỡ không còn ra', async () => {
  const st = clipStateFrom({ bag: ['k001'], liked: ['k001'] });
  useCatalog((await refreshCatalog('', server(remote('v3', ['n1', 'n2', 'n3'])).get))!);
  const ids = pickClips(st, 3, profileFrom({ lang: 'any', maxLen: 999 })).map((c) => c.id);
  expect(ids.sort()).toEqual(['n1', 'n2', 'n3']);
  expect(clipUrl(library[0])).toBe('https://kho.example/clips/n1.ab12cd34.mp4');
});
