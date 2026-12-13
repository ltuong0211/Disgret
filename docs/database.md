# Database kho clip (Supabase)

## Vì sao Supabase

- Gói Free không cần thẻ: database Postgres 500 MB, Storage 1 GB, file tối đa 50 MB, 5 GB băng thông mỗi tháng.
- Kho có 188 clip, tổng 611 MB, file lớn nhất 34,7 MB, nên vừa gói Free.
- Một project có cả bảng (nhãn clip) lẫn Storage (file video), app chỉ cần URL + khoá anon.
- Lưu ý: project Free bị tạm dừng sau 1 tuần không ai dùng. Trước buổi demo mở Dashboard xem project còn chạy không (bấm Restore nếu bị dừng).

## Cách app dùng database

| Lúc nào | App làm gì |
|---|---|
| Mở app | Lấy nhãn của mọi clip đang bật từ bảng `clips` (một lần, ~60 KB) cho bộ gợi ý, lưu bản sao `clips-cache.json` trên máy. Không có mạng thì dùng bản sao lần trước, chưa có bản sao thì dùng `assets/clips/clips.json`. |
| Mỗi lần lướt tới một reel | Đọc dòng của đúng clip đó trong bảng `clips` (`/rest/v1/clips?id=eq.<id>`), rồi phát video từ link công khai `/storage/v1/object/public/clips/<file>.mp4`. Clip kế tiếp được chuẩn bị sẵn ở nền. |

Dữ liệu cá nhân (hồ sơ, thói quen, tâm trạng, lượt tim) vẫn chỉ nằm trên máy như cũ, không gửi lên database.

Bộ cài không còn chứa 611 MB video (trong `pubspec.yaml` chỉ đóng gói `clips.json`). File video vẫn để trong `assets/clips/` của repo làm bản gốc để tải lên.

Code: `lib/config.dart` (cấu hình), `lib/logic/clip_source.dart` (gọi Supabase), `lib/data/store.dart` (`refreshLibrary`), `lib/ui/focus/reel.dart` (lấy từng reel khi lướt).

## Project đang dùng

- Project `disgret` (Free, Southeast Asia (Singapore)): `https://iizwtjqcmtewppkzbopz.supabase.co`, đã điền sẵn trong `lib/config.dart` cùng khoá **publishable** (khoá công khai, chỉ đọc được).
- Đã nạp 188 clip vào bảng `clips` và 188 video vào bucket `clips` ngày 13/12/2026, quyền tải lên tạm thời đã khoá.
- Supabase có lịch bảo trì 15/12 từ 21:15 đến 22:15 (giờ theo máy của nhóm), trùng tối demo. Nếu lúc demo không tải được video: chạy app với `--dart-define=SUPABASE_URL= --dart-define=SUPABASE_ANON_KEY=` và đóng gói lại video (xem "Chạy offline không cần Supabase" bên dưới).

Muốn dựng lại project mới (hoặc project bị xoá) thì làm theo các bước dưới.

## Dựng database (làm một lần, khoảng 10 phút)

1. Vào https://supabase.com, đăng nhập, bấm **New project**. Đặt tên `disgret`, Region chọn **Southeast Asia (Singapore)**, gói **Free**. Mật khẩu database tự giữ, không gửi cho ai.
2. Đợi project tạo xong, mở **SQL Editor > New query**, dán toàn bộ `supabase/setup.sql`, bấm **Run**. Dòng cuối phải ra `188`.
   File này tạo bảng `clips` (chỉ cho đọc), bucket `clips` (công khai), nạp 188 clip, và **mở tạm** quyền tải video lên.
3. Tải 188 video lên bucket `clips`, chọn một cách:
   - Chạy script (cần Python 3): `SUPABASE_URL=... SUPABASE_KEY=<khoá anon> python3 tool/upload_clips.py`. Chạy lại bao nhiêu lần cũng được, file có rồi thì bỏ qua.
   - Hoặc Dashboard > **Storage > clips**, kéo thả các file `.mp4` trong `assets/clips/` vào (để ở thư mục gốc của bucket).
4. Mở **SQL Editor**, chạy `supabase/lock.sql` để khoá quyền tải lên. Kết quả `so_video` phải ra `188`.
5. Lấy **Project URL** và khoá **anon public** (hoặc **publishable**) ở **Project Settings > API Keys**, điền vào `lib/config.dart`, hoặc chạy:
   ```bash
   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=...
   ```
   Không bao giờ dùng khoá `service_role` / `secret` trong app hay gửi qua chat.
6. `flutter pub get && flutter run`. Lướt reel thấy video phát là xong. Kiểm tra lại kho bất cứ lúc nào: `python3 tool/upload_clips.py --check`.

## Thêm, sửa, tắt clip

- Thêm clip: tải file `.mp4` vào bucket `clips`, thêm một dòng vào bảng `clips` (Table Editor) với cột `video` là tên file. Mở lại app là có.
- Tắt clip: đặt `active = false`, không cần xoá.
- Sửa `assets/clips/clips.json` rồi muốn đồng bộ cả bảng: `python3 tool/gen_setup_sql.py` rồi chạy lại `supabase/setup.sql`.

## Chạy offline không cần Supabase

Chạy với `--dart-define=SUPABASE_URL= --dart-define=SUPABASE_ANON_KEY=` (hoặc xoá giá trị mặc định trong `lib/config.dart`) và đổi dòng `- assets/clips/clips.json` trong `pubspec.yaml` thành `- assets/clips/`. App sẽ đóng gói video và phát từ máy như bản cũ.
