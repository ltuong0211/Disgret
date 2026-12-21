// Spec 039: joining the evaluation from Cài đặt, the code, and leaving again.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/l10n/web_eval_strings.dart';
import 'package:focus_app/web/eval/eval_participant.dart';
import 'package:focus_app/web/shell/web_shell.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  testWidgets('join gives a code and the download; leaving takes them away', (tester) async {
    await pumpWeb(tester);
    GoRouter.of(tester.element(find.byType(WebShell))).go(WebRoutes.settings);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(WebEval.cardTitle), findsOneWidget);
    expect(find.text(WebEval.download), findsNothing);
    await tester.ensureVisible(find.text(WebEval.join));
    await tester.tap(find.text(WebEval.join));
    await tester.pump(const Duration(milliseconds: 300));

    final saved = EvalParticipantRepository().read();
    expect(saved, isNotNull);
    expect(saved!.code, matches(RegExp(r'^P-[A-HJ-NP-Z2-9]{4}$')));
    expect(find.text(WebEval.code(saved.code)), findsOneWidget);

    // Tests have no browser download.
    await tester.tap(find.text(WebEval.download));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(WebEval.cannotDownload), findsOneWidget);

    await tester.tap(find.text(WebEval.leave));
    await tester.pump(const Duration(milliseconds: 300));
    expect(EvalParticipantRepository().read(), isNull);
    expect(find.text(WebEval.join), findsOneWidget);
  });
}
