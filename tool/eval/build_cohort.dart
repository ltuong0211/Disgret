// 8.3 Builds the dashboard's data (spec 039): reads every evaluation file under the given folders
// (real downloads and simulated ones), applies the rules of `lib/data/eval_metrics.dart` and writes
// `tools/eval_dashboard/cohort.js` with three reports: all, real only, simulated only.
//
//   dart run tool/eval/build_cohort.dart [folder ...]       (default: eval/exports)
import 'dart:convert';
import 'dart:io';

import 'package:focus_app/data/eval_metrics.dart';

void main(List<String> args) {
  final folders = args.isEmpty ? ['eval/exports'] : args;
  final exports = <EvalExport>[];
  final seen = <String>{};
  for (final folder in folders) {
    final dir = Directory(folder);
    if (!dir.existsSync()) continue;
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.json')) continue;
      try {
        final export = EvalExport.fromJson(
          Map<String, dynamic>.from(jsonDecode(file.readAsStringSync()) as Map),
        );
        // The same student may send the file twice: keep the latest.
        if (!seen.add(export.participant)) {
          final i = exports.indexWhere((e) => e.participant == export.participant);
          if (exports[i].exportedAt.isBefore(export.exportedAt)) exports[i] = export;
          continue;
        }
        exports.add(export);
      } on Object catch (error) {
        stderr.writeln('Skipped ${file.path}: $error');
      }
    }
  }
  exports.sort((a, b) => a.participant.compareTo(b.participant));

  final data = {
    'generatedAt': DateTime.now().toIso8601String(),
    'rules': {
      'r1StudyShare': EvalRules.r1StudyShare,
      'r21MinRise': EvalRules.r21MinRise,
      'r22SlotShare': EvalRules.r22SlotShare,
      'r31ReturnMinutes': EvalRules.r31Return.inMinutes,
      'r31ReturnShare': EvalRules.r31ReturnShare,
      'r32BreakMinutes': EvalRules.r32Break.inMinutes,
      'r32OnTimeShare': EvalRules.r32OnTimeShare,
      'r41CompleteShare': EvalRules.r41CompleteShare,
      'r42MinDays': EvalRules.r42MinDays,
    },
    'all': CohortReport.of(exports).toJson(),
    'real': CohortReport.of([
      for (final e in exports)
        if (e.source != 'sim') e,
    ]).toJson(),
    'sim': CohortReport.of([
      for (final e in exports)
        if (e.source == 'sim') e,
    ]).toJson(),
  };
  final out = File('tools/eval_dashboard/cohort.js')..createSync(recursive: true);
  out.writeAsStringSync('window.COHORT = ${jsonEncode(data)};\n');
  final sim = exports.where((e) => e.source == 'sim').length;
  stdout.writeln(
    'Read ${exports.length} files (${exports.length - sim} real, $sim simulated) -> ${out.path}',
  );
}
