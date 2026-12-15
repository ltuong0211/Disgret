// Mọi lựa chọn trong bộ câu hỏi mở đầu, kèm nhãn clip mà mỗi lựa chọn sinh ra.
export interface Opt {
  id: string;
  label: string;
  sub?: string;
}
const o = (id: string, label: string, sub?: string): Opt => ({ id, label, sub });
export const labelOf = (opts: Opt[], id: string) => opts.find((x) => x.id === id)?.label ?? id;

export const sources = [
  o('youtube', 'YouTube'), o('tiktok', 'TikTok'), o('fb_ig', 'Facebook, Instagram'),
  o('friend', 'Bạn bè giới thiệu'), o('teacher', 'Thầy cô, lớp học'), o('other', 'Khác'),
];
export const moments = [
  o('start', 'Lúc bắt đầu', 'Biết phải học mà mãi không ngồi vào được'),
  o('back', 'Lúc quay lại', 'Lướt xong rồi khó quay về bàn học'),
  o('during', 'Lúc đang học', 'Ngồi được nhưng dễ bị kéo đi giữa chừng'),
  o('all', 'Cả ba'),
];
export const motives = [
  o('family', 'Gia đình', 'Bố mẹ, người thân'),
  o('money_tuition', 'Tiền và học phí', 'Tự lo được cho mình'),
  o('career', 'Sự nghiệp', 'Công việc mơ ước'),
  o('prove_self', 'Chứng minh bản thân', 'Cho người khác và cho chính mình thấy'),
  o('health', 'Sức khoẻ và tinh thần', 'Sống cân bằng hơn'),
  o('passion', 'Đam mê', 'Vì mình thích thứ mình học'),
  o('peers', 'Bạn bè cùng cố gắng', 'Không muốn bị bỏ lại'),
];
export const themes = [
  o('study', 'Học tập', 'Học đêm, study with me'),
  o('family', 'Gia đình', 'Vì bố mẹ'),
  o('sport', 'Thể thao', 'Gym, bóng đá, võ…'),
  o('discipline', 'Kỷ luật', 'Tự giác mỗi ngày'),
  o('never_give_up', 'Không bỏ cuộc', 'Ngã rồi đứng dậy'),
  o('talk', 'Bài nói hay', 'Người thật nói, bài học'),
  o('money', 'Kiếm tiền', 'Kinh doanh, tự lập'),
  o('stoic', 'Triết lý', 'Khắc kỷ, sống chậm'),
  o('gentle', 'Tông sáng', 'Chữa lành, tích cực'),
  o('anime', 'Anime', 'Nhân vật không bỏ cuộc'),
];
export const sports = [o('gym', 'Gym'), o('football', 'Bóng đá'), o('boxing', 'Võ thuật'), o('running', 'Chạy bộ'), o('basketball', 'Bóng rổ')];
export const formats = [
  o('speech', 'Người thật nói', 'Bài nói, phỏng vấn'),
  o('edit', 'Edit nhạc và chữ', 'Cảnh đẹp, nhạc, câu ngắn'),
  o('study_with', 'Study with me', 'Người khác đang học cùng'),
  o('story', 'Câu chuyện', 'Chuyện thật, hoạt hình'),
  o('quote', 'Câu chữ', 'Một câu trên nền tĩnh'),
];
export const formatAny = o('any', 'Gì cũng được', 'Để Dizzy tự thử');
export const langs = [o('vi', 'Chỉ tiếng Việt'), o('vi_en', 'Việt và Anh'), o('any', 'Gì cũng được')];
export const lengths = [o('30', 'Dưới 30 giây'), o('60', 'Dưới 1 phút'), o('999', 'Dài cũng được')];
export const energies = [
  o('calm', 'Nhẹ nhàng', 'Nhạc êm, học đêm, câu chữ dịu'),
  o('warm', 'Ấm áp, tích cực', 'Truyền cảm hứng, không quá gắt'),
  o('intense', 'Hừng hực', 'Nhạc mạnh, thể thao, giọng dứt khoát'),
  o('mood', 'Tuỳ tâm trạng hôm đó', 'Dizzy dựa vào câu hỏi buổi sáng để chọn'),
];
export const nevers = [
  o('wealth', 'Khoe xe, tiền, nhà sang'), o('heavy_sad', 'Cảnh buồn về bố mẹ'), o('loud', 'La hét, chửi thề'), o('fast_cuts', 'Cắt cảnh quá nhanh'),
];
export const needs = [o('comfort', 'Được vỗ về'), o('push', 'Được thúc')];
export const tones = [
  o('gentle', 'Nhẹ nhàng', '“Không sao đâu, mình làm 10 phút thôi nhé.”'),
  o('direct', 'Thẳng thắn', '“40 phút rồi đó. Quay lại học thôi.”'),
  o('funny', 'Hài hước', '“Video mèo vẫn ở đó, mai xem tiếp được mà.”'),
];
export const levels = [
  o('light', 'Nhẹ', 'Cách nhau 60 phút · tối đa 3 lần một ngày'),
  o('mid', 'Vừa', 'Cách nhau 30 phút · tối đa 6 lần một ngày'),
  o('hard', 'Gắt', 'Cách nhau 15 phút · tối đa 10 lần một ngày'),
];
export const levelGap: Record<string, number> = { light: 60, mid: 30, hard: 15 };
export const levelMax: Record<string, number> = { light: 3, mid: 6, hard: 10 };

/** Cách kiếm ngọc trai. Focus tính theo ngày: cộng phút của mọi phiên, kể cả phiên dừng sớm. */
export const pearlRule = { focusGoal: 60, focusDay: 5, tick: 0.2, perfect: 0.2 };
export const pearlText = (n: number) => n.toLocaleString('vi-VN', { maximumFractionDigits: 1 });

export const habitPresets = [
  { group: 'Học tập', name: 'Ôn bài 25 phút', anchor: 'Tự tick khi xong 1 phiên Focus', icon: 'timer', autoFocus: true },
  { group: 'Học tập', name: 'Đọc sách 20 phút', anchor: 'Sau khi ăn trưa', icon: 'book' },
  { group: 'Học tập', name: 'Luyện một kỹ năng', anchor: 'Sau giờ học', icon: 'skill' },
  { group: 'Thể chất', name: 'Tập thể dục 30 phút', anchor: 'Sau giờ học', icon: 'run' },
  { group: 'Thể chất', name: 'Uống 8 ly nước', anchor: 'Bấm mỗi lần uống 1 ly', icon: 'water', goal: 8, unit: 'ly' },
  { group: 'Tinh thần', name: 'Ngủ trước 23:00', anchor: 'Sau 22:00 Dizzy không nhắc', icon: 'bed' },
  { group: 'Tinh thần', name: 'Thiền 10 phút', anchor: 'Sau khi thức dậy', icon: 'calm' },
];

export const scrollBands = [o('0', 'Dưới 2 giờ'), o('1', '2 đến 4 giờ'), o('2', '4 đến 6 giờ'), o('3', '6 đến 8 giờ'), o('4', 'Trên 8 giờ')];
export const scrollMid = [1.5, 3, 5, 7, 9];

export const feels = [
  o('guilty', 'Áy náy'), o('empty', 'Trống rỗng'), o('anxious', 'Lo lắng'), o('wasted', 'Như đang phí đời'),
  o('drained', 'Uể oải, hết năng lượng'), o('foggy', 'Đầu óc mù mờ'), o('regret', 'Hối tiếc'), o('nothing', 'Chẳng làm được gì'),
];
const comfortFeels = ['guilty', 'empty', 'anxious', 'drained'];
/** Cảm giác sau khi lướt quyết định clip cần vỗ về (comfort) hay cần thúc (push). */
export const needFromFeels = (picked: string[]) =>
  !picked.length || picked.filter((f) => comfortFeels.includes(f)).length * 2 >= picked.length ? 'comfort' : 'push';

/** Trang giải trí: mở từ DisGret trong phiên Focus sẽ gặp khoảng dừng trước. */
export const blockSites = [
  { id: 'youtube', name: 'YouTube', short: 'YT', host: 'youtube.com' },
  { id: 'tiktok', name: 'TikTok', short: 'TT', host: 'tiktok.com' },
  { id: 'facebook', name: 'Facebook', short: 'FB', host: 'facebook.com' },
  { id: 'instagram', name: 'Instagram', short: 'IG', host: 'instagram.com' },
  { id: 'threads', name: 'Threads', short: 'TH', host: 'threads.net' },
  { id: 'netflix', name: 'Netflix', short: 'NF', host: 'netflix.com' },
  { id: 'lienquan', name: 'Liên Quân', short: 'LQ', host: 'lienquan.garena.vn' },
  { id: 'comics', name: 'Truyện tranh', short: 'TR', host: 'webtoons.com' },
];
export type Site = (typeof blockSites)[number];

export const moodLabels = ['Rất tệ', 'Tệ', 'Bình thường', 'Tốt', 'Rất tốt'];
export const moodReasons = (score: number) =>
  score <= 2
    ? ['Thi cử', 'Ngủ ít', 'Học không vào', 'Gia đình', 'Bạn bè', 'Mệt trong người', 'Khác']
    : score === 3
      ? ['Học bình thường', 'Hơi chán', 'Bận việc nhà', 'Không có gì đặc biệt']
      : ['Học xong bài', 'Gặp bạn bè', 'Ngủ đủ', 'Tập thể dục', 'Được khen', 'Khác'];

export const sounds = [o('none', 'Im lặng'), o('sea', 'Sóng biển'), o('rain', 'Mưa')];
export const kinds = [o('study', 'Lịch học'), o('teach', 'Lịch dạy'), o('sport', 'Tập luyện'), o('task', 'Việc lẻ')];
