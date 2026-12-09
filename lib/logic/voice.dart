// Câu chữ của Dizzy theo giọng người dùng chọn (Câu 6). Lời nhắc không bao giờ nhắc tên app giải trí
// hay nội dung người dùng xem, và không bao giờ nhắc lại lý do tâm trạng người dùng viết.
String _list(List<String> names) => names.take(2).join(' và ');

String step1(String tone, int left, List<String> names, String until) => switch (tone) {
  'direct' => 'Còn $left việc: ${names.take(2).join(', ')}. Bạn rảnh tới $until. Bắt đầu thôi.',
  'funny' => '${names.isEmpty ? 'Việc hôm nay' : names.first} đang nhìn bạn bằng ánh mắt hờn dỗi. Còn $left việc, bạn rảnh tới $until đó.',
  _ => 'Hôm nay bạn còn $left việc nè: ${_list(names)}. Giờ này bạn đang rảnh, thử 10 phút nhé?',
};

String step2(String tone, String pledge) {
  final p = pledge.trim();
  return switch (tone) {
    'direct' => p.isEmpty ? '1 clip rồi vào học.' : '“$p” Câu của bạn đó. 1 clip rồi vào học.',
    'funny' => 'Clip mèo để mai xem tiếp được. Còn clip này thì dành riêng cho bạn hôm nay.',
    _ => p.isEmpty ? 'Mình có 1 clip cho bạn, xem rồi vào học nha.' : 'Nhớ câu bạn viết: “$p” Mình có 1 clip cho bạn, xem rồi vào học nha.',
  };
}

String step3(String tone, String task, String later) => switch (tone) {
  'direct' => '$task: dời sang $later hay làm bản nhỏ 10 phút? Chọn một.',
  'funny' => '$task hỏi nhỏ: dời $later, hay làm bản mini 10 phút cho đỡ ngại?',
  _ => '$task hôm nay: dời sang $later hay làm bản nhỏ 10 phút cũng được nè?',
};

String summary(String tone, int done, int total) => switch (tone) {
  'direct' => '$done/$total việc xong. Việc còn lại để mai làm bản nhỏ nhé.',
  'funny' => '$done/$total việc. Dizzy tự hào tới mức đèn sáng thêm 2 độ.',
  _ => 'Hôm nay bạn xong $done/$total việc. Giỏi lắm. Chọn việc cho mai rồi nghỉ nhé.',
};

String pauseLine(String tone, int minutesLeft) => switch (tone) {
  'direct' => 'Đang giữa phiên. Còn $minutesLeft phút thôi.',
  'funny' => 'App đó không chạy mất đâu. Phiên học thì sắp xong rồi.',
  _ => 'Hít một hơi nhé. Bạn đang làm tốt mà.',
};

String toneSample(String tone) => switch (tone) {
  'direct' => '40 phút rồi đó. Quay lại học thôi.',
  'funny' => 'Video mèo vẫn ở đó, mai xem tiếp được mà.',
  _ => 'Không sao đâu, mình làm 10 phút thôi nhé.',
};

String moodFollowUp(int score) => switch (score) {
  1 => 'Hôm qua nặng nề ha. Mình ở đây nè.',
  2 => 'Hôm qua hơi nặng nề ha. Mình ở đây nè.',
  3 => 'Một ngày bình thường. Ổn mà.',
  4 => 'Ồ, hôm qua vui ha! Kể mình nghe với!',
  _ => 'Tuyệt quá! Kể mình nghe điều hay nhất hôm qua với!',
};

String moodQuestion(int score) => switch (score) {
  1 || 2 => 'Điều gì làm bạn thấy vậy? Chọn nhanh hoặc tự viết.',
  3 => 'Có điều gì nhỏ muốn ghi lại không?',
  _ => 'Điều gì làm nên ngày tốt đó vậy?',
};

/// Câu dưới đồng hồ khoảng dừng: nhắc rằng lựa chọn tiếp theo nên có chủ đích, không theo thói quen tay.
String intentionLine(String pledge, int minutesLeft, int seed) {
  final lines = [
    'Mười giây này là của bạn. Dù chọn gì, hãy chọn vì mình muốn, không phải vì tay quen.',
    'Người làm chủ thời gian là người dừng lại một nhịp trước khi chọn.',
    'Bạn đã hẹn với chính mình còn $minutesLeft phút. Giữ lời với bản thân cũng là một kiểu tự trọng.',
    'Không ai bắt bạn cả. Chỉ cần lựa chọn tiếp theo là lựa chọn có ý thức.',
    'Lướt thêm thì dễ. Quay lại mới là việc của người mạnh mẽ.',
    if (pledge.isNotEmpty) 'Bạn từng viết: “$pledge”. Lựa chọn tiếp theo có xứng với câu đó không?',
  ];
  return lines[seed % lines.length];
}
