// Cấu hình database Supabase (kho clip).
//
// Điền URL và khoá công khai (anon / publishable) của project Supabase vào đây,
// hoặc truyền lúc chạy: flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
//
// Khoá anon/publishable được thiết kế để nằm trong app (ai cài app cũng thấy). Bảng và kho video
// chỉ cho đọc nhờ chính sách RLS trong supabase/setup.sql, nên khoá này không ghi hay xoá được gì.
// TUYỆT ĐỐI không dán khoá service_role (khoá bí mật) vào đây.
//
// Để trống cả hai thì app chạy như cũ: đọc clips.json và video trong assets (nếu có đóng gói).

const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

/// Tên bucket Storage chứa file video.
const supabaseClipBucket = 'clips';
