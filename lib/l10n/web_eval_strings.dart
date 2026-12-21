// 8.3 Words of the evaluation (spec 039).
class WebEval {
  WebEval._();

  static const String cardTitle = 'Tham gia đánh giá DisGret';
  static const String cardBody =
      'Nhóm đang đo xem DisGret có giúp bạn bắt đầu và quay lại học không. Khi bật, Dizzy hỏi '
      'nhanh bạn muốn học cỡ nào trước và sau một clip. Số liệu chỉ nằm trên máy này cho tới khi '
      'bạn tự tải file và gửi cho nhóm.';
  static const String join = 'Tham gia đánh giá';
  static const String leave = 'Thôi tham gia';
  static String code(String code) => 'Mã của bạn: $code';
  static String since(String date) => 'Tham gia từ $date';
  static const String download = 'Tải file đánh giá (.json)';
  static const String downloaded = 'Đã tải file. Gửi file này cho nhóm là xong.';
  static const String cannotDownload = 'Trình duyệt này không tải được file.';
  static const String privacy =
      'File chỉ có giờ học, số phút, lựa chọn của bạn trên màn Dizzy và điểm 1–5. Không có tên, '
      'email, tên thói quen hay ghi chú. Bạn có thể mở file ra xem trước khi gửi.';

  static const String askBefore = 'Lúc này bạn muốn học cỡ nào?';
  static const String askAfter = 'Còn bây giờ thì sao?';
  static const String askHelp = '1 là chẳng muốn chút nào, 5 là muốn học ngay';
  static const String askSkip = 'Bỏ qua';
  static String scoreLabel(int n) => 'Mức $n trên 5';
}
