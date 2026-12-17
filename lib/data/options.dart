// Mọi lựa chọn trong 11 câu hỏi mở đầu, kèm nhãn clip mà mỗi lựa chọn sinh ra.
import 'package:flutter/material.dart';

class Opt {
  const Opt(this.id, this.label, [this.sub = '', this.icon = Icons.circle_outlined]);
  final String id;
  final String label;
  final String sub;
  final IconData icon;
}

String labelOf(List<Opt> opts, String id) => opts.firstWhere((o) => o.id == id, orElse: () => Opt(id, id)).label;

const sources = [
  Opt('youtube', 'YouTube', '', Icons.smart_display_outlined),
  Opt('tiktok', 'TikTok', '', Icons.music_note_outlined),
  Opt('fb_ig', 'Facebook, Instagram', '', Icons.photo_camera_outlined),
  Opt('friend', 'Bạn bè giới thiệu', '', Icons.people_outline),
  Opt('teacher', 'Thầy cô, lớp học', '', Icons.school_outlined),
  Opt('other', 'Khác', '', Icons.more_horiz),
];

// Câu 1
const moments = [
  Opt('start', 'Lúc bắt đầu', 'Biết phải học mà mãi không ngồi vào được', Icons.play_circle_outline),
  Opt('back', 'Lúc quay lại', 'Lướt xong rồi khó quay về bàn học', Icons.u_turn_left),
  Opt('during', 'Lúc đang học', 'Ngồi được nhưng dễ bị kéo đi giữa chừng', Icons.timelapse),
  Opt('all', 'Cả ba', '', Icons.all_inclusive),
];

// Câu 2 → nhãn motive
const motives = [
  Opt('family', 'Gia đình', 'Bố mẹ, người thân', Icons.family_restroom),
  Opt('money_tuition', 'Tiền và học phí', 'Tự lo được cho mình', Icons.payments_outlined),
  Opt('career', 'Sự nghiệp', 'Công việc mơ ước', Icons.work_outline),
  Opt('prove_self', 'Chứng minh bản thân', 'Cho người khác và cho chính mình thấy', Icons.track_changes),
  Opt('health', 'Sức khoẻ và tinh thần', 'Sống cân bằng hơn', Icons.spa_outlined),
  Opt('passion', 'Đam mê', 'Vì mình thích thứ mình học', Icons.favorite_border),
  Opt('peers', 'Bạn bè cùng cố gắng', 'Không muốn bị bỏ lại', Icons.groups_outlined),
];

// Câu 3 → nhãn theme (+ sport)
const themes = [
  Opt('study', 'Học tập', 'Học đêm, study with me', Icons.menu_book_outlined),
  Opt('family', 'Gia đình', 'Vì bố mẹ', Icons.home_outlined),
  Opt('sport', 'Thể thao', 'Gym, bóng đá, võ…', Icons.sports_soccer_outlined),
  Opt('discipline', 'Kỷ luật', 'Tự giác mỗi ngày', Icons.checklist),
  Opt('never_give_up', 'Không bỏ cuộc', 'Ngã rồi đứng dậy', Icons.trending_up),
  Opt('talk', 'Bài nói hay', 'Người thật nói, bài học', Icons.record_voice_over_outlined),
  Opt('money', 'Kiếm tiền', 'Kinh doanh, tự lập', Icons.storefront_outlined),
  Opt('stoic', 'Triết lý', 'Khắc kỷ, sống chậm', Icons.self_improvement),
  Opt('gentle', 'Tông sáng', 'Chữa lành, tích cực', Icons.wb_sunny_outlined),
  Opt('anime', 'Anime', 'Nhân vật không bỏ cuộc', Icons.auto_awesome_outlined),
];

const sports = [Opt('gym', 'Gym'), Opt('football', 'Bóng đá'), Opt('boxing', 'Võ thuật'), Opt('running', 'Chạy bộ'), Opt('basketball', 'Bóng rổ')];

// Câu 4 → nhãn format, lang, length
const formats = [
  Opt('speech', 'Người thật nói', 'Bài nói, phỏng vấn', Icons.mic_none),
  Opt('edit', 'Edit nhạc và chữ', 'Cảnh đẹp, nhạc, câu ngắn', Icons.movie_filter_outlined),
  Opt('study_with', 'Study with me', 'Người khác đang học cùng', Icons.laptop_mac),
  Opt('story', 'Câu chuyện', 'Chuyện thật, hoạt hình', Icons.auto_stories_outlined),
  Opt('quote', 'Câu chữ', 'Một câu trên nền tĩnh', Icons.format_quote),
];
const formatAny = Opt('any', 'Gì cũng được', 'Để Dizzy tự thử', Icons.shuffle);

const langs = [Opt('vi', 'Chỉ tiếng Việt'), Opt('vi_en', 'Việt và Anh'), Opt('any', 'Gì cũng được')];
const lengths = [Opt('30', 'Dưới 30 giây'), Opt('60', 'Dưới 1 phút'), Opt('999', 'Dài cũng được')];

// Câu 5 → nhãn energy và flags
const energies = [
  Opt('calm', 'Nhẹ nhàng', 'Nhạc êm, học đêm, câu chữ dịu', Icons.nightlight_outlined),
  Opt('warm', 'Ấm áp, tích cực', 'Truyền cảm hứng, không quá gắt', Icons.wb_twilight),
  Opt('intense', 'Hừng hực', 'Nhạc mạnh, thể thao, giọng dứt khoát', Icons.local_fire_department_outlined),
  Opt('mood', 'Tuỳ tâm trạng hôm đó', 'Dizzy dựa vào câu hỏi buổi sáng để chọn', Icons.wb_cloudy_outlined),
];
const nevers = [
  Opt('wealth', 'Khoe xe, tiền, nhà sang'),
  Opt('heavy_sad', 'Cảnh buồn về bố mẹ'),
  Opt('loud', 'La hét, chửi thề'),
  Opt('fast_cuts', 'Cắt cảnh quá nhanh'),
];

// Câu 6, 7
const tones = [
  Opt('gentle', 'Nhẹ nhàng', '“Không sao đâu, mình làm 10 phút thôi nhé.”'),
  Opt('direct', 'Thẳng thắn', '“40 phút rồi đó. Quay lại học thôi.”'),
  Opt('funny', 'Hài hước', '“Video mèo vẫn ở đó, mai xem tiếp được mà.”'),
];
const levels = [
  Opt('light', 'Nhẹ', 'Cách nhau 60 phút · tối đa 3 lần một ngày', Icons.signal_cellular_alt_1_bar),
  Opt('mid', 'Vừa', 'Cách nhau 30 phút · tối đa 6 lần một ngày', Icons.signal_cellular_alt_2_bar),
  Opt('hard', 'Gắt', 'Cách nhau 15 phút · tối đa 10 lần một ngày', Icons.signal_cellular_alt),
];
const levelGap = {'light': 60, 'mid': 30, 'hard': 15};
const levelMax = {'light': 3, 'mid': 6, 'hard': 10};

/// Cách kiếm ngọc trai. Focus tính theo ngày: cộng phút của mọi phiên, kể cả phiên dừng sớm.
const pearlFocusGoal = 60;
const pearlFocusDay = 5.0;
const pearlTick = 0.2;
const pearlPerfect = 0.2;

/// 3 → "3", 3.2 → "3,2".
String pearlText(double n) {
  final s = n.toStringAsFixed(1);
  return (s.endsWith('.0') ? s.substring(0, s.length - 2) : s).replaceAll('.', ',');
}

/// Biểu tượng thói quen. Tên dùng chung với bản web; trên máy này lưu bằng mã số của IconData.
const habitIconNames = <String, IconData>{
  'check': Icons.check_circle_outline,
  'timer': Icons.timer_outlined,
  'book': Icons.menu_book_outlined,
  'water': Icons.water_drop_outlined,
  'gym': Icons.fitness_center,
  'run': Icons.directions_run,
  'bed': Icons.bedtime_outlined,
  'calm': Icons.self_improvement,
  'skill': Icons.edit_note,
  'lang': Icons.language,
  'music': Icons.music_note_outlined,
  'clean': Icons.cleaning_services_outlined,
};
// Biểu tượng riêng của thói quen gợi ý, web dùng hình gần nhất.
const _presetIconNames = <String, IconData>{'book': Icons.crop_portrait, 'skill': Icons.extension_outlined, 'bed': Icons.bed_outlined};

String iconName(String code) {
  if (habitIconNames.containsKey(code)) return code;
  for (final e in [...habitIconNames.entries, ..._presetIconNames.entries]) {
    if (e.value.codePoint.toString() == code) return e.key;
  }
  return 'check';
}

String iconCode(String name) => (habitIconNames[name] ?? Icons.check_circle_outline).codePoint.toString();

// Câu 8: thói quen gợi ý
class HabitPreset {
  const HabitPreset(this.group, this.name, this.anchor, this.icon, {this.autoFocus = false, this.goal = 1, this.unit = ''});
  final String group;
  final String name;
  final String anchor;
  final IconData icon;
  final bool autoFocus;
  final int goal;
  final String unit;
}

const habitPresets = [
  HabitPreset('Học tập', 'Ôn bài 25 phút', 'Tự tick khi xong 1 phiên Focus', Icons.timer_outlined, autoFocus: true),
  HabitPreset('Học tập', 'Đọc sách 20 phút', 'Sau khi ăn trưa', Icons.crop_portrait),
  HabitPreset('Học tập', 'Luyện một kỹ năng', 'Sau giờ học', Icons.extension_outlined),
  HabitPreset('Thể chất', 'Tập thể dục 30 phút', 'Sau giờ học', Icons.directions_run),
  HabitPreset('Thể chất', 'Uống 8 ly nước', 'Bấm mỗi lần uống 1 ly', Icons.water_drop_outlined, goal: 8, unit: 'ly'),
  HabitPreset('Tinh thần', 'Ngủ trước 23:00', 'Sau 22:00 Dizzy không nhắc', Icons.bed_outlined),
  HabitPreset('Tinh thần', 'Thiền 10 phút', 'Sau khi thức dậy', Icons.self_improvement),
];

// Câu 10
const scrollBands = [Opt('0', 'Dưới 2 giờ'), Opt('1', '2 đến 4 giờ'), Opt('2', '4 đến 6 giờ'), Opt('3', '6 đến 8 giờ'), Opt('4', 'Trên 8 giờ')];
const scrollMid = [1.5, 3.0, 5.0, 7.0, 9.0];

// Câu 11 → nhãn need
const feels = [
  Opt('guilty', 'Áy náy', '', Icons.sentiment_dissatisfied_outlined),
  Opt('empty', 'Trống rỗng', '', Icons.circle_outlined),
  Opt('anxious', 'Lo lắng', '', Icons.bolt_outlined),
  Opt('wasted', 'Như đang phí đời', '', Icons.hourglass_bottom),
  Opt('drained', 'Uể oải, hết năng lượng', '', Icons.battery_1_bar),
  Opt('foggy', 'Đầu óc mù mờ', '', Icons.cloud_outlined),
  Opt('regret', 'Hối tiếc', '', Icons.history),
  Opt('nothing', 'Chẳng làm được gì', '', Icons.do_not_disturb_on_outlined),
];
const comfortFeels = {'guilty', 'empty', 'anxious', 'drained'};

/// Cảm giác sau khi lướt quyết định clip cần vỗ về (comfort) hay cần thúc (push).
String needFromFeels(Iterable<String> picked) {
  if (picked.isEmpty) return 'comfort';
  final comfort = picked.where(comfortFeels.contains).length;
  return comfort * 2 >= picked.length ? 'comfort' : 'push';
}

// App bị dừng 10 giây trong giờ Focus (tên gói Android).
class BlockApp {
  const BlockApp(this.id, this.name, this.packages, this.color);
  final String id;
  final String name;
  final List<String> packages;
  final Color color;
}

const blockApps = [
  BlockApp('youtube', 'YouTube', ['com.google.android.youtube'], Color(0xFFE53935)),
  BlockApp('tiktok', 'TikTok', ['com.zhiliaoapp.musically', 'com.ss.android.ugc.trill'], Color(0xFF111111)),
  BlockApp('facebook', 'Facebook', ['com.facebook.katana', 'com.facebook.lite'], Color(0xFF1877F2)),
  BlockApp('instagram', 'Instagram', ['com.instagram.android'], Color(0xFFD62976)),
  BlockApp('threads', 'Threads', ['com.instagram.barcelona'], Color(0xFF222222)),
  BlockApp('netflix', 'Netflix', ['com.netflix.mediaclient'], Color(0xFFB20710)),
  BlockApp('lienquan', 'Liên Quân', ['com.garena.game.kgvn'], Color(0xFF3949AB)),
  BlockApp('comics', 'Truyện tranh', ['com.webtoon.android', 'com.naver.linewebtoon'], Color(0xFF00A86B)),
];

const moodLabels = ['Rất tệ', 'Tệ', 'Bình thường', 'Tốt', 'Rất tốt'];
const moodReasonsLow = ['Thi cử', 'Ngủ ít', 'Học không vào', 'Gia đình', 'Bạn bè', 'Mệt trong người', 'Khác'];
const moodReasonsMid = ['Học bình thường', 'Hơi chán', 'Bận việc nhà', 'Không có gì đặc biệt'];
const moodReasonsHigh = ['Học xong bài', 'Gặp bạn bè', 'Ngủ đủ', 'Tập thể dục', 'Được khen', 'Khác'];

const themeLabel = {
  'study': 'Học tập',
  'family': 'Gia đình',
  'sport': 'Thể thao',
  'discipline': 'Kỷ luật',
  'never_give_up': 'Không bỏ cuộc',
  'talk': 'Bài nói hay',
  'money': 'Kiếm tiền',
  'stoic': 'Triết lý',
  'gentle': 'Tông sáng',
  'anime': 'Anime',
};
const formatLabel = {'speech': 'Người thật nói', 'edit': 'Edit nhạc và chữ', 'study_with': 'Study with me', 'story': 'Câu chuyện', 'quote': 'Câu chữ'};
const energyLabel = {'calm': 'Nhẹ nhàng', 'warm': 'Ấm áp', 'intense': 'Hừng hực'};
