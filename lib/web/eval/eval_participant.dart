// 8.3 Taking part in the evaluation (spec 039, ADR-0027). Off until the student turns it on in
// Cài đặt. While on, Dizzy's return screen asks "Lúc này bạn muốn học cỡ nào?" before and after a
// clip, and the student can download the anonymised evaluation file. The code is random and is
// the only name the file carries. Kept in this browser's profile box; never synced.
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../data/hive_boxes.dart';
import '../../providers/app_providers.dart';

class EvalParticipant {
  const EvalParticipant({required this.code, required this.joinedAt});

  final String code;
  final DateTime joinedAt;
}

class EvalParticipantRepository {
  static const String key = 'eval_participant';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  EvalParticipant? read() {
    final value = _box.get(key);
    if (value is! Map) return null;
    final code = value['code'];
    final joined = DateTime.tryParse('${value['joinedAt']}');
    if (code is! String || joined == null) return null;
    return EvalParticipant(code: code, joinedAt: joined);
  }

  Future<void> save(EvalParticipant p) =>
      _box.put(key, {'code': p.code, 'joinedAt': p.joinedAt.toIso8601String()});

  Future<void> clear() => _box.delete(key);
}

/// P- and four letters or digits without look-alikes (no 0, O, 1, I).
String newParticipantCode(Random random) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return 'P-${List.generate(4, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
}

class EvalParticipantNotifier extends Notifier<EvalParticipant?> {
  final EvalParticipantRepository _repository = EvalParticipantRepository();

  @override
  EvalParticipant? build() => _repository.read();

  Future<void> join() async {
    if (state != null) return;
    final p = EvalParticipant(
      code: newParticipantCode(Random.secure()),
      joinedAt: ref.read(clockProvider)(),
    );
    state = p;
    await _repository.save(p);
  }

  /// Stops the questions. The local records stay, as every other study record.
  Future<void> leave() async {
    state = null;
    await _repository.clear();
  }
}

final evalParticipantProvider = NotifierProvider<EvalParticipantNotifier, EvalParticipant?>(
  EvalParticipantNotifier.new,
);
