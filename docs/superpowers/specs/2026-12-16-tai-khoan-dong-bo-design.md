# Tài khoản và đồng bộ giữa web và app

Người dùng duyệt trong chat ngày 2026-12-16 ("Làm luôn"). Áp dụng cho web (repo này) và app Flutter (nhánh `feature/accounts-sync-mobile`).

## Vì sao
Một người dùng cả web lẫn app thì thói quen, việc, lịch, Focus và ngọc trai phải là một, không phải hai bản rời nhau.

## Làm gì
- Đăng ký, đăng nhập bằng email và mật khẩu (tối thiểu 8 ký tự), quên mật khẩu qua email, đăng xuất, xoá tài khoản.
- Không đăng nhập vẫn dùng đủ mọi thứ như trước.
- Đồng bộ: hồ sơ (kể cả tên), thói quen, lượt tick, số đếm hôm nay, việc lẻ, lịch, lịch sử Focus, ngọc trai, đồ đã mua và đang đeo, cảnh, clip đã thả tim.
- Không đồng bộ: **tâm trạng** (app hứa "không gửi đi đâu"), trang/app bị chặn, quyền thông báo, sáng/tối, lịch sử xem clip, nhật ký khoảng dừng.
- Mất mạng vẫn dùng; có mạng thì tự cập nhật.
- Đăng nhập lần đầu khi cả hai bên có dữ liệu: hỏi gộp hay chỉ lấy dữ liệu tài khoản.
- Đăng xuất: chọn giữ dữ liệu trên máy hoặc xoá khỏi máy (máy dùng chung).

## Không làm
Đăng nhập Google, đồng bộ tức thời từng giây, chia sẻ giữa nhiều người, chuyển dữ liệu của bản app cũ (016).

## Các cách đã cân nhắc
1. **Firebase qua REST, mỗi mục một dấu thời gian (chọn).** Cùng một luật gộp viết ở hai ngôn ngữ, thử được không cần mạng, không thêm thư viện nặng.
2. Thư viện Firebase chính thức. Nhiều sẵn có hơn nhưng app Android nặng thêm và hai bên vẫn phải tự viết luật gộp vì dữ liệu gốc nằm trên máy.
3. Lưu nguyên cả file lên mạng, bản sau đè bản trước. Đơn giản nhất nhưng mất dữ liệu khi hai máy cùng sửa.

## Dữ liệu
Trạng thái được trải thành các ô `đường dẫn -> [mốc ms, giá trị]`, giá trị `null` là đã xoá. Gộp: mốc lớn hơn thắng, bằng nhau thì bản trên máy chủ thắng. Sửa trên máy thì mốc = max(giờ hiện tại, mốc cũ + 1).

| Đường dẫn | Giá trị |
|---|---|
| `profile/{trường}` | giá trị; trường còn mặc định và chưa từng ghi thì bỏ qua |
| `habits/{id}`, `tasks/{id}`, `events/{id}` | bản ghi, không kèm id |
| `ticks/{habitId}/{ngày}` | 1 |
| `counts/{habitId}` | `{ngày: số}`, trống thì bỏ |
| `focus/{bắt đầu, giờ UTC tới ms}` | `{planned, done, label, pauses}` |
| `pearls/{mã máy}` | phần máy đó góp vào; tổng = cộng mọi máy, không dưới 0 |
| `owned/{id}`, `liked/{id}`, `perfect/{ngày}`, `paid/{ngày}` | 1 |
| `wear/{chỗ}`, `scene` | id món |

Trên Firestore: `users/{uid}/parts/{main|tasks|y2026…}`, mỗi tài liệu có một trường `cells` là chuỗi JSON. Chia theo năm để không chạm trần 1 MiB một tài liệu. Ghi có điều kiện `updateTime`; trùng thì đọc lại, gộp lại, ghi lại. Vùng `asia-southeast1` (theo ADR-0013 của nhóm).

Giờ lưu trong ô luôn là UTC có `Z`. Biểu tượng thói quen lưu theo tên của bản web.

Sổ ghi mốc nằm chung chỗ lưu với dữ liệu (khoá `sync` trong `disgret` trên web, trong `disgret.json` trên app), ghi một lần nên hai thứ không lệch nhau. Mỗi lần đăng nhập là một mã máy mới.

## Khi nào đồng bộ
2 giây sau mỗi lần sửa, khi mở hoặc quay lại app, khi có mạng lại, và 2 phút một lần lúc app đang hiện. App điện thoại thử lại sau 30 giây khi mất mạng.

## Gộp lúc đăng nhập
Gộp thì tên và cài đặt lấy theo tài khoản, ngọc trai cộng lại. Nếu hai bên có mục trùng mã (máy này từng nhập file xuất từ máy kia) thì đó là bản chép: mỗi mục một bản, ngọc trai chỉ tính phần hơn.

## Mức miễn phí (xem lại 2026-12-17)
Firestore gói Spark: 50.000 lượt đọc, 20.000 lượt ghi một ngày, 1 GiB lưu trữ. Đăng nhập email: 3.000 người một ngày. Mỗi lần đồng bộ đọc khoảng 3 tài liệu, tức khoảng 90 lượt đọc cho một giờ mở app.

## Giới hạn đã biết
Hai máy cùng tick một thói quen khi đều mất mạng thì được cộng ngọc trai hai lần.
