"""Sinh supabase/setup.sql từ assets/clips/clips.json.

Chạy lại mỗi khi sửa clips.json:  python3 tool/gen_setup_sql.py
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "clips" / "clips.json"
OUT = ROOT / "supabase" / "setup.sql"

COLS = ["id", "video", "title", "author", "theme", "sport", "motive", "format", "energy",
        "need", "lang", "sec", "moment", "flags", "quote", "credit"]


def q(v):
    """Giá trị SQL an toàn: chuỗi bọc nháy đơn (nhân đôi nháy bên trong), null, số, mảng text[]."""
    if v is None:
        return "null"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, list):
        return "'{}'::text[]" if not v else "array[" + ", ".join(q(x) for x in v) + "]::text[]"
    return "'" + str(v).replace("'", "''") + "'"


HEADER = """-- DisGret: database kho clip trên Supabase.
-- File này được sinh bởi tool/gen_setup_sql.py từ assets/clips/clips.json. Đừng sửa tay.
--
-- Cách dùng: Supabase Dashboard > SQL Editor > New query > dán toàn bộ file này > Run.
-- Chạy lại nhiều lần cũng được (mọi lệnh đều "nếu chưa có thì tạo, có rồi thì cập nhật").

-- 1. Bảng nhãn clip ------------------------------------------------------------
create table if not exists public.clips (
  id          text primary key,
  video       text not null,                    -- tên file trong bucket "clips", vd. k001.mp4
  title       text not null,
  author      text not null default '—',
  theme       text not null,
  sport       text,
  motive      text[] not null default '{}',
  format      text not null,
  energy      text not null,
  need        text not null,
  lang        text not null,
  sec         integer not null check (sec > 0),
  moment      text[] not null default '{}',
  flags       text[] not null default '{}',
  quote       text,
  credit      text,
  active      boolean not null default true,   -- tắt clip mà không cần xoá
  created_at  timestamptz not null default now()
);

-- App chỉ được ĐỌC clip đang bật. Không ai ghi/xoá được bằng khoá anon.
alter table public.clips enable row level security;
drop policy if exists "Doc clip dang bat" on public.clips;
create policy "Doc clip dang bat" on public.clips for select to anon, authenticated using (active);
grant select on public.clips to anon, authenticated;

-- 2. Bucket chứa video (công khai để app phát thẳng bằng link) ------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('clips', 'clips', true, 52428800, array['video/mp4'])
on conflict (id) do update
  set public = true,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 3. MỞ TẠM quyền tải video lên bằng khoá anon, để tải 188 file từ máy chủ mà không cần khoá bí mật.
--    Tải xong nhớ chạy supabase/lock.sql để khoá lại.
drop policy if exists "Tam mo tai clip len" on storage.objects;
create policy "Tam mo tai clip len" on storage.objects for insert to anon with check (bucket_id = 'clips');

-- 4. Dữ liệu 188 clip -----------------------------------------------------------
"""


def main():
    data = json.loads(SRC.read_text(encoding="utf-8"))
    clips = data["clips"]
    rows = []
    for c in clips:
        row = dict(c)
        row["video"] = c["file"].split("/")[-1]
        rows.append("  (" + ", ".join(q(row.get(k)) for k in COLS) + ")")
    upd = ",\n  ".join(f"{k} = excluded.{k}" for k in COLS if k != "id")
    sql = HEADER
    sql += f"insert into public.clips ({', '.join(COLS)}) values\n" + ",\n".join(rows) + "\n"
    sql += f"on conflict (id) do update set\n  {upd};\n\n"
    sql += f"-- Kiểm tra: phải ra {len(clips)}\nselect count(*) as so_clip from public.clips where active;\n"
    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(sql, encoding="utf-8")
    print(f"Đã ghi {OUT.relative_to(ROOT)}: {len(clips)} clip", file=sys.stderr)


if __name__ == "__main__":
    main()
