"""Tải video trong assets/clips lên bucket "clips" của Supabase, rồi kiểm tra từng link phát được.

Cần 2 biến môi trường (không ghi vào code, không commit):
  SUPABASE_URL   vd. https://abcd1234.supabase.co
  SUPABASE_KEY   khoá anon/publishable (khi đã chạy supabase/setup.sql, còn mở tạm quyền tải lên)
                 hoặc khoá service_role (chỉ dùng trên máy mình, không bao giờ đưa vào app hay chat)

Chạy:  SUPABASE_URL=... SUPABASE_KEY=... python3 tool/upload_clips.py
       thêm --check để chỉ kiểm tra, không tải lên.
File đã có trên bucket thì bỏ qua, nên chạy lại bao nhiêu lần cũng được.
"""
import json
import os
import pathlib
import sys
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUCKET = "clips"


def headers(key, extra=None):
    h = {"apikey": key}
    if key.startswith("eyJ"):  # khoá kiểu JWT (anon cũ hoặc service_role)
        h["Authorization"] = "Bearer " + key
    h.update(extra or {})
    return h


def request(method, url, key, data=None, extra=None, timeout=300):
    req = urllib.request.Request(url, data=data, method=method, headers=headers(key, extra))
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, r.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read()


def public_ok(base, name):
    url = f"{base}/storage/v1/object/public/{BUCKET}/{urllib.parse.quote(name)}"
    req = urllib.request.Request(url, method="GET", headers={"Range": "bytes=0-0"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status in (200, 206)
    except urllib.error.HTTPError:
        return False


def main():
    base = os.environ.get("SUPABASE_URL", "").rstrip("/")
    key = os.environ.get("SUPABASE_KEY", "")
    if not base or not key:
        sys.exit("Thiếu SUPABASE_URL hoặc SUPABASE_KEY.")
    check_only = "--check" in sys.argv
    clips = json.loads((ROOT / "assets/clips/clips.json").read_text(encoding="utf-8"))["clips"]
    names = [c["file"].split("/")[-1] for c in clips]

    up = skip = fail = 0
    for i, name in enumerate(names, 1):
        if public_ok(base, name):
            skip += 1
            continue
        if check_only:
            print(f"[{i}/{len(names)}] THIẾU {name}")
            fail += 1
            continue
        path = ROOT / "assets/clips" / name
        if not path.exists():
            print(f"[{i}/{len(names)}] không có file trên máy: {name}")
            fail += 1
            continue
        url = f"{base}/storage/v1/object/{BUCKET}/{urllib.parse.quote(name)}"
        status, body = request("POST", url, key, path.read_bytes(),
                               {"Content-Type": "video/mp4", "Cache-Control": "max-age=31536000"})
        if status in (200, 201):
            up += 1
            print(f"[{i}/{len(names)}] đã tải {name} ({path.stat().st_size // 1024} KB)")
        elif status == 409 or b"Duplicate" in body or b"already exists" in body:
            skip += 1
        else:
            fail += 1
            print(f"[{i}/{len(names)}] LỖI {name}: {status} {body[:200]!r}")

    # Kiểm tra bảng clips đọc được bằng REST
    status, body = request("GET", f"{base}/rest/v1/clips?select=id&active=eq.true", key, timeout=60)
    rows = len(json.loads(body)) if status == 200 else f"lỗi {status}: {body[:200]!r}"
    print(f"\nTải lên: {up}, đã có sẵn: {skip}, lỗi/thiếu: {fail}. Bảng clips đọc được: {rows} dòng / {len(names)} clip.")
    sys.exit(1 if fail else 0)


if __name__ == "__main__":
    main()
