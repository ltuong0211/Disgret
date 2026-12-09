// Hỏi tâm trạng hôm qua mỗi sáng. Câu trả lời chỉnh cách nhắc và chọn clip hôm nay.
import 'package:flutter/material.dart';

import '../../data/day.dart';
import '../../data/models.dart';
import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/reminders.dart';
import '../../logic/voice.dart';
import '../../theme.dart';
import '../widgets/common.dart';

Future<void> openMoodAsk(BuildContext context, {String? dayKey, int? preset}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => preset == null ? MoodAskScreen(dayKey: dayKey) : MoodDetailScreen(score: preset, dayKey: dayKey),
  ),
);

class MoodAskScreen extends StatelessWidget {
  const MoodAskScreen({super.key, this.dayKey});
  final String? dayKey;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final k = dayKey ?? app.yesterdayK;
    final d = parseKey(k);
    final isYesterday = k == app.yesterdayK;
    return StepScaffold(
      title: isYesterday ? 'Ngày hôm qua của bạn như thế nào?' : 'Ngày ${shortDate(d)} của bạn thế nào?',
      sub: app.profile.name.isEmpty ? 'Chào buổi sáng' : 'Chào buổi sáng, ${app.profile.name}',
      children: [
        Text('${weekdayLong[d.weekday - 1]}, ${shortDate(d)}. Chạm một mặt.', style: context.tx.bodyMedium),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var s = 1; s <= 5; s++)
              Semantics(
                button: true,
                label: moodLabels[s - 1],
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => MoodDetailScreen(score: s, dayKey: k),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      children: [
                        MoodFace(s, size: 54),
                        const SizedBox(height: 6),
                        Text(moodLabels[s - 1], style: context.tx.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 32),
        InfoLine(Icons.lock_outline, 'Dizzy dùng câu trả lời để chỉnh cách nhắc và chọn clip hôm nay. Chỉ lưu trên máy này.'),
      ],
    );
  }
}

class MoodDetailScreen extends StatefulWidget {
  const MoodDetailScreen({super.key, required this.score, this.dayKey});
  final int score;
  final String? dayKey;
  @override
  State<MoodDetailScreen> createState() => _MoodDetailScreenState();
}

class _MoodDetailScreenState extends State<MoodDetailScreen> {
  final picked = <String>{};
  final text = TextEditingController();

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void _save({bool skip = false}) {
    final app = context.appRead;
    final k = widget.dayKey ?? app.yesterdayK;
    app.setMood(k, Mood(score: widget.score, reasons: skip ? [] : picked.toList(), text: skip ? '' : text.text.trim()));
    Reminders.reschedule(app);
    if (k == app.yesterdayK) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const MoodAdaptScreen()));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = widget.score;
    final d = parseKey(widget.dayKey ?? app.yesterdayK);
    final reasons = s <= 2 ? moodReasonsLow : (s == 3 ? moodReasonsMid : moodReasonsHigh);
    final note = s <= 2
        ? 'Chỉ bạn xem được. Dizzy không gửi đi đâu.'
        : s == 3
        ? 'Hôm nay Dizzy giữ cách nhắc như bạn đã chọn.'
        : 'Hôm nay Dizzy giữ nhịp như bạn chọn và ưu tiên clip tiếp lửa.';
    return StepScaffold(
      title: moodFollowUp(s),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BigButton('Lưu', onPressed: _save),
          if (s <= 2) ...[const SizedBox(height: 6), TextButton(onPressed: () => _save(skip: true), child: const Text('Không muốn kể lúc này'))],
        ],
      ),
      children: [
        Row(
          children: [
            MoodFace(s, size: 28),
            const SizedBox(width: 8),
            Text('${moodLabels[s - 1]} · ${weekdayLong[d.weekday - 1]} ${shortDate(d)}', style: context.tx.titleSmall),
          ],
        ),
        const SizedBox(height: 8),
        Text(moodQuestion(s), style: context.tx.bodyMedium),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in reasons)
              ChoiceChipX(r, selected: picked.contains(r), onTap: () => setState(() => picked.contains(r) ? picked.remove(r) : picked.add(r))),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: text,
          maxLength: 200,
          maxLines: 3,
          minLines: 2,
          decoration: const InputDecoration(hintText: 'Bạn tự viết'),
        ),
        InfoLine(s <= 2 ? Icons.lock_outline : Icons.auto_awesome_outlined, note),
      ],
    );
  }
}

class MoodAdaptScreen extends StatelessWidget {
  const MoodAdaptScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.moodToday ?? 3;
    final low = s <= 2;
    final lv = app.levelToday;
    final lvName = labelOf(levels, lv);
    final chosen = labelOf(levels, app.profile.level);
    final rows = low
        ? [
            (
              Icons.notifications_paused_outlined,
              'Nhắc thưa hơn',
              'Mức $lvName hôm nay: cách ${levelGap[lv]} phút, tối đa ${levelMax[lv]} lần${lv == app.profile.level ? '' : ' (bạn chọn $chosen)'}',
            ),
            (Icons.favorite_border, 'Giọng Nhẹ nhàng cả ngày', 'Không nhắc dồn, không đùa về việc trễ'),
            (Icons.play_circle_outline, 'Clip trước Focus nhẹ nhàng hơn', 'Ưu tiên clip an ủi, bỏ clip quá mạnh'),
            (Icons.timer_outlined, 'Gợi ý bản nhỏ', 'Việc khó có lựa chọn làm 10 phút'),
          ]
        : s == 3
        ? [
            (Icons.notifications_none, 'Nhắc như bạn đã chọn', 'Mức $lvName: cách ${levelGap[lv]} phút, tối đa ${levelMax[lv]} lần'),
            (Icons.play_circle_outline, 'Clip theo sở thích của bạn', 'Đổi mới mỗi lần, hạn chế lặp lại'),
          ]
        : [
            (Icons.local_fire_department_outlined, 'Clip tiếp lửa', 'Ưu tiên clip mạnh, đẩy bạn vào việc'),
            (Icons.notifications_none, 'Giữ nhịp như bạn chọn', 'Mức $lvName: cách ${levelGap[lv]} phút, tối đa ${levelMax[lv]} lần'),
          ];
    return StepScaffold(
      onBack: () => Navigator.of(context).popUntil((r) => r.isFirst),
      title: 'Cảm ơn bạn đã kể với mình',
      sub: low ? 'Hôm nay mình đi chậm lại cùng bạn nha.' : 'Dizzy chỉnh hôm nay theo bạn.',
      bottom: BigButton('Về Trang chủ', icon: Icons.home_outlined, onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
      children: [
        Center(child: Dizzy(face: low ? DizzyFace.hug : DizzyFace.cheer, size: 120)),
        const SizedBox(height: 12),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CardBox(
              child: Row(
                children: [
                  IconBox(r.$1),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.$2, style: context.tx.titleSmall),
                        Text(r.$3, style: context.tx.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (app.lowStreak3)
          CardBox(
            color: context.tok.amberT,
            child: Text(
              'Mấy hôm nay có vẻ nặng nề. Nếu bạn thấy quá sức, hãy nói với người bạn tin, thầy cô, hoặc gọi Tổng đài 111 (miễn phí, 24/7) để được lắng nghe.',
              style: context.tx.bodyMedium,
            ),
          ),
        const SizedBox(height: 8),
        Text('Mai 07:00 mình hỏi lại. Muốn đổi cách nhắc thì vào Cài đặt › Nhắc nhở.', style: context.tx.bodySmall),
      ],
    );
  }
}
