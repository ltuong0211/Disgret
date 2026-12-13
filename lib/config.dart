// Cấu hình database Supabase (kho clip).
//
// Điền URL và khoá công khai (anon / publishable) của project Supabase vào đây,
// hoặc truyền lúc chạy: flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
//
// Khoá anon/publishable được thiết kế để nằm trong app (ai cài app cũng thấy). Bảng và kho video
// chỉ cho đọc nhờ chính sách RLS trong supabase/setup.sql, nên khoá này không ghi hay xoá được gì.
// TUYỆT ĐỐI không dán khoá service_role (khoá bí mật) vào đây.
//
// Để trống cả hai (--dart-define=SUPABASE_URL= --dart-define=SUPABASE_ANON_KEY=) thì app chạy như cũ:
// đọc clips.json và video trong assets (nếu có đóng gói).

// Project Supabase "disgret" (Free, Singapore) của nhóm.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://iizwtjqcmtewppkzbopz.supabase.co');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: 'sb_publishable_3-E7r5MDAeHxsrjI1vMVMg_bNvGL9xr');

/// Tên bucket Storage chứa file video.
const supabaseClipBucket = 'clips';
