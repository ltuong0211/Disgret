// 1.5 Tâm trạng buổi sáng (spec 026): a card on Hôm nay that asks once a day how the student
// feels. The answer only changes which clips the motivation step picks.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daily_mood.dart';
import '../data/mascot_mood.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'mascot/mascot_look.dart';

class MoodCheckCard extends ConsumerStatefulWidget {
  const MoodCheckCard({super.key});

  @override
  ConsumerState<MoodCheckCard> createState() => _MoodCheckCardState();
}

class _MoodCheckCardState extends ConsumerState<MoodCheckCard> {
  bool _changing = false;

  Future<void> _answer(DailyMood mood) async {
    await ref.read(todayMoodProvider.notifier).answer(mood);
    if (mounted) setState(() => _changing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mood = ref.watch(todayMoodProvider);

    if (mood != null && !_changing) {
      return Card(
        key: const ValueKey('mood-answered'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.moodAnswered(mood.label), style: theme.textTheme.titleSmall),
                    if (mood.isLow) Text(AppStrings.moodLowNote, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _changing = true),
                child: const Text(AppStrings.moodChange),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      key: const ValueKey('mood-check'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // A still drawing: Hôm nay's own animated Dizzy stays the only MascotView.
                ExcludeSemantics(
                  child: SvgPicture.asset(
                    MascotLook.dizzy(MascotMood.neutral),
                    width: AppMood.mascotSize,
                    height: AppMood.mascotSize,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.moodQuestion, style: theme.textTheme.titleMedium),
                      Text(AppStrings.moodHint, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final option in DailyMood.values)
                  ChoiceChip(
                    key: ValueKey('mood-${option.name}'),
                    label: Text(option.label),
                    selected: option == mood,
                    onSelected: (_) => _answer(option),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
