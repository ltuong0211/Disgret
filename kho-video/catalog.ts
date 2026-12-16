// Danh mục clip gửi lên Firebase Realtime Database. Cả bản web và bản mobile đọc chung danh mục này.
import { createHash } from 'node:crypto';

export interface ClipRow {
  id: string;
  file: string;
  [k: string]: unknown;
}
const text = ['id', 'title', 'author', 'theme', 'format', 'energy', 'need', 'lang'];
const lists = ['motive', 'moment', 'flags'];
const allowed: Record<string, string[]> = {
  theme: ['study', 'never_give_up', 'discipline', 'money', 'sport', 'talk', 'stoic', 'anime', 'gentle', 'family'],
  format: ['speech', 'quote', 'edit', 'story', 'study_with'],
  energy: ['calm', 'warm', 'intense'],
  need: ['push', 'comfort', 'both'],
  lang: ['vi', 'vi_sub', 'en', 'other'],
};

/** Danh sách lỗi của clips.json, rỗng là dùng được. */
export function checkClips(clips: ClipRow[]): string[] {
  const seen = new Set<string>();
  return clips.flatMap((c) => {
    const bad: string[] = [];
    if (seen.has(c.id)) bad.push('trùng mã');
    seen.add(c.id);
    if (!/^[a-z0-9_-]+$/.test(c.id)) bad.push('mã chỉ gồm chữ thường, số, - và _');
    for (const k of text) if (typeof c[k] !== 'string' || !c[k]) bad.push(`thiếu ${k}`);
    for (const k of lists) if (!Array.isArray(c[k])) bad.push(`${k} phải là danh sách`);
    for (const [k, v] of Object.entries(allowed)) if (c[k] && !v.includes(c[k] as string)) bad.push(`${k} "${c[k]}" không có trong: ${v.join(', ')}`);
    if (typeof c.sec !== 'number' || c.sec <= 0) bad.push('sec phải là số giây');
    return bad.map((b) => `${c.id}: ${b}`);
  });
}

/** base là địa chỉ kho video. Chuyển kho sang chỗ khác chỉ cần đổi base, không phải sửa app. */
export function catalogFor(clips: ClipRow[], base: string) {
  const version = createHash('sha256').update(JSON.stringify([base, clips])).digest('hex').slice(0, 12);
  return { version, base, clips: Object.fromEntries(clips.map((c) => [c.id, c])) };
}
