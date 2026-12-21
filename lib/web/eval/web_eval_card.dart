// 8.3 The evaluation card of Cài đặt (spec 039): join or leave, the participant code, and the
// download of the anonymised file.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_eval_strings.dart';
import '../../providers/app_providers.dart';
import '../../services/eval_export_builder.dart';
import '../../theme/web_theme.dart';
import '../account/web_account_cards.dart';
import '../data/web_dates.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import 'eval_download.dart';
import 'eval_participant.dart';

class WebEvalCard extends ConsumerStatefulWidget {
  const WebEvalCard({super.key});

  @override
  ConsumerState<WebEvalCard> createState() => _WebEvalCardState();
}

class _WebEvalCardState extends ConsumerState<WebEvalCard> {
  String? _status;
  bool _error = false;

  void _download(EvalParticipant p) {
    final export = EvalExportBuilder.build(
      participant: p.code,
      joinedAt: p.joinedAt,
      now: ref.read(clockProvider)(),
      sessions: ref.read(sessionRepositoryProvider).getAll(),
      events: ref.read(eventRepositoryProvider).getAll(),
      habits: ref.read(allHabitsProvider),
    );
    final text = const JsonEncoder.withIndent('  ').convert(export.toJson());
    final ok = downloadTextFile('disgret-eval-${p.code}.json', text);
    setState(() {
      _status = ok ? WebEval.downloaded : WebEval.cannotDownload;
      _error = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final participant = ref.watch(evalParticipantProvider);
    final notifier = ref.read(evalParticipantProvider.notifier);
    return WebSettingsCard(
      title: WebEval.cardTitle,
      children: [
        Text(WebEval.cardBody, style: WebType.body(15, color: p.ink2)),
        const SizedBox(height: 12),
        if (participant == null)
          WebButton(label: WebEval.join, onPressed: notifier.join)
        else ...[
          Text(
            WebEval.code(participant.code),
            style: WebType.body(16, weight: FontWeight.w700, color: p.ink),
          ),
          Text(
            WebEval.since(WebDates.longDate(participant.joinedAt)),
            style: WebType.body(14, color: p.ink2),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              WebButton(label: WebEval.download, onPressed: () => _download(participant)),
              WebButton(
                label: WebEval.leave,
                kind: WebButtonKind.outline,
                onPressed: () {
                  setState(() => _status = null);
                  notifier.leave();
                },
              ),
            ],
          ),
          if (_status != null) WebStatus(_status!, isError: _error),
        ],
        const SizedBox(height: 16),
        Text(WebEval.privacy, style: WebType.body(14, color: p.ink2)),
      ],
    );
  }
}
