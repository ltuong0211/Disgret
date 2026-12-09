# DisGret – Thiết kế flow app điện thoại (bản làm lại)

Bản thiết kế toàn bộ màn hình điện thoại của DisGret theo hướng mới mà nhóm đã thống nhất. Đây là **thiết kế để duyệt, chưa có code**.

- Canvas trực tuyến (Claude Design): https://claude.ai/artifact/9YbUqj3mrt8rRMsXAjRLWS
- Ngày: 9/12/2026
- Có **bản sáng** và **bản tối** cho mọi màn điện thoại. Màu, chữ và Dizzy giữ theo gói thiết kế của nhóm.

## Trong gói này có gì

| Thứ | Số lượng | Ghi chú |
|---|---|---|
| Màn điện thoại, bản sáng | 68 | `Ten.dc.html` |
| Màn điện thoại, bản tối | 68 | `Ten-Dark.dc.html` |
| Bảng tổng quan và quy tắc | 6 | Chỉ có một bản: `Main`, `TagRules`, `ClipLibrary`, `Shuffle`, `NotifRules`, `MoodRules` |
| `canvas.json` | 1 | Vị trí các màn trên canvas |
| `clip-tags/` | 7 | Nhãn của 195 clip (`clips_tagged.json`, `clips_tagged.csv`) và code gợi ý tham khảo (`schema.py`, `recommend.py`, `simulate.py`, `sim.json`) |

Các file `.dc.html` cần `support.js` của Claude Design nên **không mở riêng lẻ được**. Hãy xem và bình luận trên canvas ở đường dẫn trên.

## Thứ tự flow

1. **Mở đầu** (bắt buộc, không có Bỏ qua, không hiện số câu, chỉ có nút quay lại)
   - `Welcome` (đặt tên), `Source` (biết app từ đâu), `Notice` (Dizzy nhắn tin)
   - `Chat1` đến `Chat7`: hội thoại với Dizzy theo kịch bản của nhóm
   - `Guide1` đến `Guide3`: hướng dẫn (giữ 3 giây, dừng 10 giây, nhắc vào giờ rảnh)
   - 11 câu hỏi: `QMoment`, `QMotive`, `QTheme` (mới: chủ đề clip), `QClip` (kiểu clip, ngôn ngữ, độ dài), `QVibe` (mới: năng lượng và điều không muốn thấy), `QTone`, `QIntensity`, `QHabits`, `QSchedule`, `QScroll`, `QFeel`, xen `Math` và `Year`
   - `DontWorry`, `Result` (bộ động lực và nhãn clip), `Apps`, `Notif`, `Hold`, `Start`
   - `Tour1` đến `Tour3`: 3 bước chỉ chỗ trên Trang chủ
2. **Trang chủ**: `Home`, `HomeAdd` (thêm việc lẻ bằng nút +), `HomeEdit` (vuốt để xoá hoặc dời sang mai)
3. **Vào học (nút giữa thanh dưới)**: `FocusHold`, `FocusReel` (3 clips), `FocusSetup`, `FocusRun`, `Pause10` (dừng 10 giây có nền biển), `PauseChoice`, `FocusDone`
4. **Tâm trạng mỗi sáng**: `MoodNotif`, `MoodAsk`, `MoodLow`, `MoodMid`, `MoodHigh`, `MoodAdapt`
5. **Thói quen và thống kê (nút biểu đồ cột)**: `Habits` (Bảng tháng và biểu đồ tâm trạng), `HabitAdd`, `AnaWeek`, `AnaMonth`, `AnaYear`, `AnaEmpty`
6. **Lịch**: `Cal`, `CalAdd`, `CalImport`
7. **Thông báo theo giọng Dizzy**: `NotifGentle`, `NotifDirect`, `NotifFunny`
8. **Cửa hàng Gret và Cài đặt**: `Shop`, `Settings`, `SetProfile`, `SetRemind`, `SetBlock`

Thanh dưới: Trang chủ, Thói quen, [Focus], Lịch, Cửa hàng Gret.

## Những gì đã đổi so với bản cũ

- Bỏ đăng nhập và Firebase. Dữ liệu ở trên máy; Cài đặt có Xuất dữ liệu.
- Bỏ bản đồ và tab Thử thách.
- Thói quen và thống kê gộp một tab. Bảng tháng chỉ có tick hoặc trống, chỉ tick được hôm nay, khoá lúc 03:00.
- Phân tích Tuần, Tháng, Năm theo bố cục 2 ảnh nhóm gửi. Nhận xét của Dizzy chỉ hiện khi đủ 14 ngày dữ liệu.
- Clip động lực vẫn ẩn. Giữ nút Focus 3 giây thì xem **3 clips**; lời nhắc động lực chỉ kèm **1 clip**. Màn clip có nút "Không hợp" để ẩn clip đó.
- Trang chủ: việc lẻ có nút + để thêm, vuốt để xoá hoặc dời, có Hoàn tác.
- Lịch kiểu Google Calendar. Không nhập giờ cho việc; Dizzy dùng giờ trống để nhắc "Hôm nay bạn còn … chưa làm".
- Thông báo đổi theo lựa chọn: giọng (Nhẹ nhàng, Thẳng thắn, Hài hước) và mức (Nhẹ, Vừa, Gắt).
- Khoảng dừng 10 giây có nền biển; hết 10 giây mới cho chọn mở app.
- Tâm trạng mỗi sáng: lời nhắc đầu tiên sau giờ im lặng hỏi về ngày hôm qua (5 mức). Dizzy đổi mặt và giọng để hỏi lý do, rồi chỉnh cách nhắc và chọn clip trong ngày. Có biểu đồ đường trong Bảng tháng.

## Gán nhãn và gợi ý clip động lực

Thư viện lấy từ repo `ltuong0211/Disgret` (`assets/reels/`): **195 clip**.

**Cách gán nhãn.** Mỗi clip được cắt 4 khung hình rải đều để xem bằng mắt, kết hợp với tên, vibe, độ dài và tag có sẵn trong `reels_full.json`. 187/195 clip đã được xem; 8 clip không đọc được hình nên gán theo tên và vibe, đánh dấu `checked: false` để nhóm duyệt lại.

| Nhãn | Giá trị | Lấy từ câu hỏi |
|---|---|---|
| `motive` (≤2) | family, money_tuition, career, prove_self, health, passion, peers | Câu 2 · Động lực |
| `theme`, `sport` | study, family, sport (gym, football, boxing, running, basketball), discipline, never_give_up, talk, money, stoic, gentle, anime | Câu 3 · Chủ đề (mới) |
| `format` | speech, edit, study_with, story, quote | Câu 4 · Kiểu clip |
| `lang`, `length` | vi, vi_sub, en, other / ≤30, ≤60, ≤120, >120 giây | Câu 4 · Ngôn ngữ, độ dài |
| `energy` | calm, warm, intense | Câu 5 · Năng lượng (mới) |
| `flags` | wealth, loud, heavy_sad, fast_cuts, long | Câu 5 · Không muốn thấy (mới) |
| `need` | comfort, push, both | Câu 11 · Cảm giác sau khi lướt, và tâm trạng buổi sáng |
| `moment` | start, distracted | Câu 1 · Vướng lúc nào |

**Cách chọn clip mỗi lần bấm** (chi tiết trên bảng `TagRules`):
1. Lọc cứng: ngôn ngữ, độ dài, Không muốn thấy, clip đã ẩn, clip hỏng hoặc không phát được trên iPhone.
2. Túi xáo trộn: clip đã xem rút khỏi túi, túi còn dưới 25% thì đổ đầy lại.
3. Chặn lặp: bỏ 40 clip vừa xem và mọi clip đã xem trong 72 giờ.
4. Tính điểm: động lực ×3 (tối đa 2), chủ đề +2, kiểu +2, năng lượng ±2, need +1, moment +1, cộng trọng số học được từ hành vi (xem hết, thả tim, vào Focus, lướt qua, "Không hợp").
5. Bốc thăm có trọng số trong 24 clip điểm cao nhất (xác suất ∝ e^(điểm/2)), nên mỗi lần ra clip khác nhau.
6. Trong 3 clips trước Focus, tránh trùng tác giả và chủ đề. Lời nhắc lấy 1 clip ≤45 giây.

**Tâm trạng buổi sáng**: Rất tệ hoặc Tệ thì ưu tiên clip nhẹ nhàng, bỏ hẳn clip buồn nặng nề và la hét. Tốt hoặc Rất tốt thì ưu tiên clip thúc đẩy.

**Chạy thử** (`simulate.py`, 30 ngày × 2 phiên Focus và 2 lời nhắc mỗi ngày, 50 lần): với hồ sơ mẫu có 153 clip đủ điều kiện; tuần đầu 100% lượt xem là clip mới; clip lặp lại sớm nhất sau 41 lượt; ngày tâm trạng thấp không chiếu clip Hừng hực nào. Đây là mô phỏng, chưa phải dữ liệu người dùng thật. Mỗi lần chạy có thể lệch ±1 clip do ngẫu nhiên.

**Cần nhóm xử lý trong thư viện**
- `k156` là file MP3, chỉ có tiếng, không có hình.
- 6 clip dùng mã hoá VP9 hoặc AV1 (`k033`, `k034`, `k048`, `k185`, `k186`, `k188`). iPhone không phát được VP9, AV1 chỉ chạy trên máy rất mới. Đã tạm loại; nên chuyển sang H.264.
- Chỉ 46 clip (23%) có tiếng hoặc phụ đề Việt. Hồ sơ "Chỉ tiếng Việt" còn 34 clip, lặp lại sau 22 lượt. Nên bổ sung clip Việt.
- Anime 7 clip, Triết lý 12 clip: ít, nên bổ sung nếu nhiều người chọn.

## Quy tắc đã chốt trong thiết kế

- Ngày khoá lúc 03:00. Giờ im lặng 22:00 đến 07:00, không ngoại lệ.
- Mức nhắc: Nhẹ, Vừa, Gắt cách nhau 60, 30, 15 phút; tối đa 3, 6, 10 lần mỗi ngày. Mỗi việc tối đa 3 bước rồi dừng.
- Lời nhắc không bao giờ nhắc tên app giải trí hay nội dung người dùng xem.
- Không có số liệu bịa; nhận xét phân tích chỉ hiện sau 14 ngày.
- Đơn vị thưởng là ngọc trai.

## Giả định cần nhóm xác nhận

- Số liệu, tên "Khang" và các ví dụ trong màn hình chỉ là dữ liệu mẫu.
- Các con số mức nhắc và cách cộng ngọc trai (+5 mỗi phiên Focus, +1 mỗi việc tick) là đề xuất, cần thử với người dùng thật.
- Phụ kiện trong Cửa hàng là hình vẽ đơn giản.
- Khi 3 sáng liền chấm Rất tệ hoặc Tệ, Dizzy sẽ hiện thẻ quan tâm. Màn này chưa vẽ; cần chọn đường dây hỗ trợ tâm lý đã kiểm chứng trước.

## Chưa làm

Chưa viết code cho app. `recommend.py` chỉ là code Python tham khảo để kiểm tra thuật toán, chưa chuyển sang Dart và chưa đưa vào repo. Việc đăng nhập bị bỏ nên spec 016 (tài khoản trực tuyến) không còn cần; nhóm cần quyết định giữ hay bỏ nhánh đó.
