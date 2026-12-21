// 8.3 R2.1 (spec 039): "Lúc này bạn muốn học cỡ nào?" on Dizzy's return screen, just before and
// just after the clip, only while the student takes part in the evaluation. One press answers;
// "Bỏ qua" is always there and Escape does the same.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/event.dart';
import '../../l10n/web_eval_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_button.dart';

enum MotivationPhase { before, after }

/// Writes one answer. Both answers around one clip share [pair].
Future<void> logMotivationRating(
  WidgetRef ref, {
  required String pair,
  required MotivationPhase phase,
  required int score,
}) {
  final events = ref.read(eventRepositoryProvider);
  return events.save(
    Event(
      id: '$pair-${phase.name}',
      type: EventType.motivationRating,
      time: ref.read(clockProvider)(),
      meta: {
        MotivationRatingMeta.pair: pair,
        MotivationRatingMeta.phase: phase.name,
        MotivationRatingMeta.score: score,
      },
    ),
  );
}

class WebMotivationAsk extends StatelessWidget {
  const WebMotivationAsk({required this.phase, required this.onAnswer, super.key});

  final MotivationPhase phase;

  /// Null when skipped.
  final ValueChanged<int?> onAnswer;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            phase == MotivationPhase.before ? WebEval.askBefore : WebEval.askAfter,
            textAlign: TextAlign.center,
            style: WebType.display(28, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          WebEval.askHelp,
          textAlign: TextAlign.center,
          style: WebType.body(15, color: p.onNight),
        ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var n = 1; n <= 5; n++)
              Semantics(
                label: WebEval.scoreLabel(n),
                excludeSemantics: true,
                child: WebButton(
                  key: ValueKey('motivation-$n'),
                  label: '$n',
                  kind: WebButtonKind.nightOutline,
                  onDimmedPage: true,
                  height: 52,
                  onPressed: () => onAnswer(n),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        WebButton(
          key: const ValueKey('motivation-skip'),
          label: WebEval.askSkip,
          kind: WebButtonKind.nightOutline,
          onDimmedPage: true,
          onPressed: () => onAnswer(null),
        ),
      ],
    );
  }
}
