# DisGret bản web

Giúp bạn bắt đầu học và quay lại khi lỡ bị cuốn đi. Bản web tương đương app DisGret trên điện thoại (nhánh `disgret-flow`).

## Chạy

Cần Node.js 22 trở lên.

```powershell
npm install
npm run dev
```

Mở http://localhost:5173.

| Lệnh | Việc |
|---|---|
| `npm run dev` | Chạy để dùng và sửa |
| `npm run build` | Đóng gói vào `dist` |
| `npm run preview` | Xem thử bản đã đóng gói |
| `npm test` | Chạy kiểm thử phần logic |
| `npm run clips` | Nén clip mới, tải kho lên Firebase, cập nhật danh mục |
| `npm run deploy` | Kiểm thử, đóng gói rồi đưa lên https://disgret.web.app |

## Có gì

- **Vào học**: giữ nút 3 giây, xem 3 clip động lực hợp với mình, chọn thời gian, học.
- **Khoảng dừng 10 giây**: rời tab từ 3 giây trở lên giữa phiên, quay lại sẽ gặp khoảng dừng.
- **Thói quen và thống kê**, **tâm trạng**, **việc lẻ**, **lịch** (nhập được `.ics`).
- **Dizzy** nhắc vào giờ rảnh, im lặng 22:00 đến 07:00.
- **Cửa hàng Gret**: đổi ngọc trai lấy phụ kiện và cảnh quan.

Ngày mới bắt đầu lúc 03:00. Không cần đăng nhập, dữ liệu của bạn nằm trong trình duyệt. Riêng clip cần có mạng để xem. Xuất hoặc nhập file ở Cài đặt, mục Dữ liệu.

## Giới hạn của trang web

- Không chặn được TikTok hay YouTube, chỉ nhận ra lúc bạn rời tab DisGret.
- Dizzy chỉ nhắc khi DisGret còn mở ở một tab.
- Xoá dữ liệu trình duyệt là mất dữ liệu DisGret. Nhớ xuất file.

## Kho clip

Bản web và bản mobile dùng chung một kho trên project Firebase `disgret-video`:

- **Video** ở Firebase Hosting, `https://disgret-video.web.app/clips/`.
- **Danh mục** (tên, nhãn, tên file, địa chỉ kho) ở Realtime Database, nhánh `catalog`. Ai cũng đọc được, chỉ người quản lý project ghi được.

Mỗi lần mở, app hỏi phiên bản danh mục và chỉ tải danh mục khi có thay đổi. Không có mạng thì dùng danh mục lần trước.

**Thêm clip** (cần `ffmpeg` và `firebase login` bằng tài khoản có quyền trên project):

1. Chép file vào `kho-video/goc`, đặt tên theo mã, ví dụ `k189.mp4`.
2. Thêm một mục `k189` vào `src/data/clips.json`, chép theo mục có sẵn. Bỏ qua dòng `file`, lệnh sẽ tự điền.
3. Chạy `npm run clips`.

**Gỡ clip**: xoá mục đó khỏi `clips.json` rồi chạy `npm run clips`. Cả hai app bỏ clip ở lần mở tiếp theo, không cần phát hành lại.

Sửa thẳng danh mục trên trang Firebase sẽ bị ghi đè ở lần chạy lệnh sau, nên hãy sửa trong `clips.json`.

**Chuyển kho sang nơi khác**: tải thư mục `clips` lên nơi mới rồi đổi `base` trong `kho-video/tai-len.ts`. App không phải sửa.

## Thư mục

| Chỗ | Nội dung |
|---|---|
| `kho-video` | Cấu hình Firebase và lệnh tải clip lên. File video không đưa vào git |
| `src/data/clips.json` | Nhãn từng clip: chủ đề, động lực, ngôn ngữ, độ dài |
| `src/logic` | Chọn clip, lời nhắc, phiên Focus, thống kê, đọc `.ics` |
| `src/ui` | Các màn |
| `src/data` | Dữ liệu người dùng và các lựa chọn |
