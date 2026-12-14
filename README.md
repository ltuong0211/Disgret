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
| `npm run build` | Đóng gói vào `dist` (chép cả kho clip, khoảng 900 MB) |
| `npm run preview` | Xem thử bản đã đóng gói |
| `npm test` | Chạy kiểm thử phần logic |

## Có gì

- **Vào học**: giữ nút 3 giây, xem 3 clip động lực hợp với mình, chọn thời gian, học.
- **Khoảng dừng 10 giây**: rời tab từ 3 giây trở lên giữa phiên, quay lại sẽ gặp khoảng dừng.
- **Thói quen và thống kê**, **tâm trạng**, **việc lẻ**, **lịch** (nhập được `.ics`).
- **Dizzy** nhắc vào giờ rảnh, im lặng 22:00 đến 07:00.
- **Cửa hàng Gret**: đổi ngọc trai lấy phụ kiện và cảnh quan.

Ngày mới bắt đầu lúc 03:00. Không cần đăng nhập, dữ liệu nằm trong trình duyệt. Xuất hoặc nhập file ở Cài đặt, mục Dữ liệu.

## Giới hạn của trang web

- Không chặn được TikTok hay YouTube, chỉ nhận ra lúc bạn rời tab DisGret.
- Dizzy chỉ nhắc khi DisGret còn mở ở một tab.
- Xoá dữ liệu trình duyệt là mất dữ liệu DisGret. Nhớ xuất file.

## Thư mục

| Chỗ | Nội dung |
|---|---|
| `public/clips` | 188 clip, đã chuyển sang H.264 để trình duyệt nào cũng phát được |
| `src/data/clips.json` | Nhãn từng clip: chủ đề, động lực, ngôn ngữ, độ dài |
| `src/logic` | Chọn clip, lời nhắc, phiên Focus, thống kê, đọc `.ics` |
| `src/ui` | Các màn |
| `src/data` | Dữ liệu người dùng và các lựa chọn |
