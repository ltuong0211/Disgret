# DisGret 2.0 (bản làm lại)

App Flutter giúp học sinh, sinh viên vào học nhanh hơn: nhắc vào giờ rảnh, clip động lực ngắn trước khi học, khoảng dừng 10 giây khi mở app giải trí giữa phiên Focus. Không cần tài khoản: dữ liệu của bạn nằm trên máy. Đăng nhập thì dùng chung dữ liệu với bản web, riêng tâm trạng không gửi đi đâu. Clip tải từ kho trên mạng.

Dựng lại từ đầu theo gói thiết kế `DisGret-Flow-Design` (bản sáng và tối, 68 màn). Chỉ lấy video từ repo cũ, không lấy code.

## Chạy

```bash
flutter pub get
flutter run            # Android
flutter test
```

Thư mục nằm ngoài iCloud (`~/dev`) để tránh file trùng “ 2” làm hỏng bản build.

## Clip và cách gợi ý

- Video nằm trên kho Firebase dùng chung với bản web, không nằm trong app. Cách thêm và gỡ clip ở README của nhánh `disgret-web`, mục Kho clip.
- `lib/logic/clip_store.dart`: hỏi danh mục mới mỗi lần mở app, tải clip khi cần và giữ tối đa 200 MB clip vừa xem trong bộ nhớ tạm.
- `assets/clips/clips.json`: danh mục đóng gói sẵn cho lần mở đầu tiên, 188 clip có nhãn. Mỗi clip có chủ đề, động lực, kiểu clip, năng lượng, nhu cầu (vỗ về / thúc), ngôn ngữ, độ dài, thời điểm hợp (bắt đầu / quay lại / đang học) và cờ nội dung (khoe tiền, cảnh buồn, la hét, cắt cảnh nhanh).
- 7 file không đưa vào vì máy Android phổ thông khó phát: k033, k034, k048, k186 (VP9), k185, k188 (AV1), k156 (chỉ có tiếng). Danh sách nằm ở `held` trong clips.json.
- 22 clip có độ dài ghi sai (30 giây) đã được sửa theo thời lượng thật đọc từ file MP4.
- Câu hỏi mở đầu sinh ra hồ sơ: thời điểm hay vướng, động lực (tối đa 3), chủ đề (tối đa 3), môn thể thao, kiểu clip, năng lượng, nhu cầu sau khi lướt, ngôn ngữ, độ dài, nội dung không muốn thấy.
- Bộ gợi ý (`lib/logic/clips.dart`):
  1. Lọc cứng: ngôn ngữ, độ dài, nội dung không muốn thấy. Hôm qua chấm Rất tệ/Tệ thì bỏ thêm cảnh buồn và la hét. Clip từ lời nhắc ≤ 45 giây.
  2. Chấm điểm theo hồ sơ, tâm trạng sáng nay (thấp → ưu tiên vỗ về, nhẹ; cao → tiếp lửa) và điểm học được từ cách xem.
  3. Xáo trộn: “túi” clip rút dần, không lặp 40 clip gần nhất (hoặc 60% kho), không lặp clip đã xem trong 72 giờ; rút có trọng số trong 24 clip điểm cao nhất; 3 clip một lần thì khác tác giả, khác chủ đề nếu được.
- Học từ cách xem, **không có nút “Không hợp”**: xem hết (+), thả tim (+), vào Focus trong 2 phút sau khi xem (+), lướt qua dưới 3 giây (−).

## Cấu trúc

- `lib/data`: mô hình, lựa chọn, trạng thái và lưu file JSON.
- `lib/logic`: gợi ý clip, lời nhắc, phiên Focus, thống kê, đọc .ics, cầu nối Android.
- `lib/ui`: các màn theo thiết kế (mở đầu, Trang chủ, Focus, tâm trạng, Thói quen và Phân tích, Lịch, Cửa hàng, Cài đặt).
- `android/.../FocusGuardService.kt`: dịch vụ Hỗ trợ tiếp cận chỉ đọc tên app đang mở trong giờ Focus để hiện khoảng dừng.

## Chưa làm

- Khoảng dừng trên iPhone (cần Screen Time API, tài khoản Apple Developer).
- Ký bản phát hành: đang ký bằng khoá debug.
