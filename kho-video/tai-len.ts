// Nén clip mới, tải cả kho lên Firebase Hosting rồi cập nhật danh mục trong Realtime Database.
// Chạy: npm run clips          (thêm --chi-nen để chỉ nén, chưa tải lên)
import { execFile, execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { promisify } from 'node:util';
import { type ClipRow, catalogFor, checkClips } from './catalog.ts';

const project = 'disgret-video';
const base = `https://${project}.web.app/`;
const here = import.meta.dirname;
const listFile = join(here, '../src/data/clips.json');
const out = join(here, 'cong-khai/clips');
const run = promisify(execFile);
const fail = (m: string): never => {
  console.error(m);
  process.exit(1);
};

// 720p, H.264: trình duyệt và điện thoại nào cũng phát được, đủ nét cho khung dọc.
const encode = [
  '-vf', "scale='if(gt(iw,ih),-2,min(720,iw))':'if(gt(iw,ih),min(720,ih),-2)':flags=lanczos,scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p",
  '-fpsmax', '30', '-c:v', 'libx264', '-preset', 'slow', '-crf', '30', '-c:a', 'aac', '-b:a', '96k', '-ac', '2', '-map_metadata', '-1', '-movflags', '+faststart',
];

const data = JSON.parse(readFileSync(listFile, 'utf8')) as { clips: ClipRow[] };
const errors = checkClips(data.clips);
if (errors.length) fail(`clips.json chưa đúng:\n${errors.join('\n')}`);
mkdirSync(out, { recursive: true });

async function prepare(c: ClipRow) {
  const src = join(here, 'goc', `${c.id}.mp4`);
  if (existsSync(src)) {
    // Tên file mang dấu vân tay của nội dung, nên thay clip là đổi tên và không máy nào giữ nhầm bản cũ.
    const hash = createHash('sha256').update(encode.join(' ')).update(readFileSync(src)).digest('hex').slice(0, 8);
    c.file = `clips/${c.id}.${hash}.mp4`;
    const dst = join(here, 'cong-khai', c.file);
    if (existsSync(dst)) return;
    await run('ffmpeg', ['-v', 'error', '-y', '-i', src, ...encode, `${dst}.tmp.mp4`]);
    renameSync(`${dst}.tmp.mp4`, dst);
    console.log('đã nén', c.id);
    return;
  }
  // Máy này không có bản gốc: lấy bản đang chạy trên kho, vì mỗi lần tải lên phải có đủ mọi clip.
  const dst = join(here, 'cong-khai', c.file ?? '');
  if (c.file && existsSync(dst)) return;
  const res = c.file ? await fetch(base + c.file) : null;
  if (!res?.ok) throw new Error(`${c.id}: không có kho-video/goc/${c.id}.mp4 và cũng không có trên kho`);
  writeFileSync(dst, Buffer.from(await res.arrayBuffer()));
  console.log('đã lấy về', c.id);
}
const queue = [...data.clips];
await Promise.all(Array.from({ length: 4 }, async () => { for (let c = queue.shift(); c; c = queue.shift()) await prepare(c); })).catch((e: Error) => fail(e.message));

const keep = new Set(data.clips.map((c) => c.file.split('/').pop()!));
for (const f of readdirSync(out)) if (!keep.has(f)) rmSync(join(out, f));
writeFileSync(listFile, `${JSON.stringify(data, null, 1).replace(/^ +/gm, '')}\n`);
console.log(`${keep.size} clip đã sẵn sàng.`);
if (process.argv.includes('--chi-nen')) process.exit();

// Video lên trước, danh mục lên sau: app không bao giờ nhận tên một clip chưa có trên kho.
const catalogFile = 'danh-muc.local.json';
writeFileSync(join(here, catalogFile), JSON.stringify(catalogFor(data.clips, base)));
// Mặc định công cụ gửi 200 file cùng lúc, với video thì nó tự sập giữa chừng.
const env = { ...process.env, FIREBASE_HOSTING_UPLOAD_CONCURRENCY: '4' };
const firebase = (args: string) => execFileSync(`firebase ${args} --project ${project}`, { cwd: here, stdio: 'inherit', shell: true, env });
firebase('deploy --only hosting,database');
firebase(`database:set /catalog ${catalogFile} --force`);
console.log('Xong. Cả hai app sẽ thấy danh sách mới ở lần mở tiếp theo.');
