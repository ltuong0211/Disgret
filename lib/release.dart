/// Bản phát hành đầu tiên chưa có tài khoản: dữ liệu chỉ nằm trên máy, clip vẫn tải từ Firebase.
/// Build với --dart-define=ACCOUNTS=true để bật lại đăng nhập và đồng bộ với bản web.
bool accountsOn = const bool.fromEnvironment('ACCOUNTS');
