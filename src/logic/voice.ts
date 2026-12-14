// Câu chữ của Dizzy theo giọng người dùng chọn. Lời nhắc không bao giờ nhắc tên trang giải trí
// hay nội dung người dùng xem, và không bao giờ nhắc lại lý do tâm trạng người dùng viết.
const by = (tone: string, direct: string, funny: string, gentle: string) => (tone === 'direct' ? direct : tone === 'funny' ? funny : gentle);

export const step1 = (tone: string, left: number, names: string[], until: string) =>
  by(
    tone,
    `Còn ${left} việc: ${names.slice(0, 2).join(', ')}. Bạn rảnh tới ${until}. Bắt đầu thôi.`,
    `${names[0] ?? 'Việc hôm nay'} đang nhìn bạn bằng ánh mắt hờn dỗi. Còn ${left} việc, bạn rảnh tới ${until} đó.`,
    `Hôm nay bạn còn ${left} việc nè: ${names.slice(0, 2).join(' và ')}. Giờ này bạn đang rảnh, thử 10 phút nhé?`,
  );

export const step2 = (tone: string, pledge: string) => {
  const p = pledge.trim();
  return by(
    tone,
    p ? `“${p}” Câu của bạn đó. 1 clip rồi vào học.` : '1 clip rồi vào học.',
    'Clip mèo để mai xem tiếp được. Còn clip này thì dành riêng cho bạn hôm nay.',
    p ? `Nhớ câu bạn viết: “${p}” Mình có 1 clip cho bạn, xem rồi vào học nha.` : 'Mình có 1 clip cho bạn, xem rồi vào học nha.',
  );
};

export const step3 = (tone: string, task: string, later: string) =>
  by(
    tone,
    `${task}: dời sang ${later} hay làm bản nhỏ 10 phút? Chọn một.`,
    `${task} hỏi nhỏ: dời ${later}, hay làm bản mini 10 phút cho đỡ ngại?`,
    `${task} hôm nay: dời sang ${later} hay làm bản nhỏ 10 phút cũng được nè?`,
  );

export const summary = (tone: string, done: number, total: number) =>
  done === 0
    ? by(tone, 'Hôm nay chưa xong việc nào. Mai làm một bản nhỏ trước nhé.', 'Hôm nay 0 việc. Dizzy cũng có ngày nằm im dưới đáy biển. Mai bơi tiếp.', 'Hôm nay chưa xong việc nào, không sao đâu. Nghỉ nhé, mai mình bắt đầu bằng 10 phút.')
    : by(
    tone,
    `${done}/${total} việc xong. Việc còn lại để mai làm bản nhỏ nhé.`,
    `${done}/${total} việc. Dizzy tự hào tới mức đèn sáng thêm 2 độ.`,
    `Hôm nay bạn xong ${done}/${total} việc. Giỏi lắm. Chọn việc cho mai rồi nghỉ nhé.`,
  );

export const pauseLine = (tone: string, left: number) =>
  by(tone, `Đang giữa phiên. Còn ${left} phút thôi.`, 'Trang đó không chạy mất đâu. Phiên học thì sắp xong rồi.', 'Hít một hơi nhé. Bạn đang làm tốt mà.');

export const toneSample = (tone: string) =>
  by(tone, '40 phút rồi đó. Quay lại học thôi.', 'Video mèo vẫn ở đó, mai xem tiếp được mà.', 'Không sao đâu, mình làm 10 phút thôi nhé.');

export const moodFollowUp = (s: number) =>
  ['Hôm qua nặng nề ha. Mình ở đây nè.', 'Hôm qua hơi nặng nề ha. Mình ở đây nè.', 'Một ngày bình thường. Ổn mà.', 'Ồ, hôm qua vui ha! Kể mình nghe với!', 'Tuyệt quá! Kể mình nghe điều hay nhất hôm qua với!'][s - 1];

export const moodQuestion = (s: number) =>
  s <= 2 ? 'Điều gì làm bạn thấy vậy? Chọn nhanh hoặc tự viết.' : s === 3 ? 'Có điều gì nhỏ muốn ghi lại không?' : 'Điều gì làm nên ngày tốt đó vậy?';

/** Câu dưới đồng hồ khoảng dừng: lựa chọn tiếp theo nên có chủ đích, không theo thói quen tay. */
export const intentionLine = (pledge: string, left: number, seed: number) => {
  const lines = [
    'Mười giây này là của bạn. Dù chọn gì, hãy chọn vì mình muốn, không phải vì tay quen.',
    'Người làm chủ thời gian là người dừng lại một nhịp trước khi chọn.',
    `Bạn đã hẹn với chính mình còn ${left} phút. Giữ lời với bản thân cũng là một kiểu tự trọng.`,
    'Không ai bắt bạn cả. Chỉ cần lựa chọn tiếp theo là lựa chọn có ý thức.',
    'Lướt thêm thì dễ. Quay lại mới là việc của người mạnh mẽ.',
    ...(pledge ? [`Bạn từng viết: “${pledge}”. Lựa chọn tiếp theo có xứng với câu đó không?`] : []),
  ];
  return lines[seed % lines.length];
};
