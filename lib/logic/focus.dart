// Phiên Focus đang chạy. Một phiên có thể nhiều vòng, nghỉ giữa các vòng.
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../data/day.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'native.dart';
import 'reminders.dart';

enum FocusPhase { idle, work, rest, done }

class FocusSession extends ChangeNotifier {
  FocusSession._();
  static final instance = FocusSession._();

  AppState? app;
  FocusPhase phase = FocusPhase.idle;
  String label = '';
  int minutes = 25;
  int rounds = 1;
  int breakMin = 5;
  int round = 1;
  String sound = 'sea';
  DateTime? phaseEnds;
  Duration? pausedLeft;
  DateTime? startedAt;
  int studiedSec = 0;
  int pauses = 0;
  DateTime? allowUntil;
  Timer? _timer;
  final _player = AudioPlayer();

  bool get active => phase == FocusPhase.work || phase == FocusPhase.rest;
  bool get paused => pausedLeft != null;

  Duration get left {
    if (pausedLeft != null) return pausedLeft!;
    if (phaseEnds == null) return Duration.zero;
    final d = phaseEnds!.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  int get minutesLeftInSession {
    var m = left.inMinutes + (phase == FocusPhase.work ? 0 : minutes);
    m += (rounds - round) * minutes;
    return m;
  }

  void start(AppState a, {required String label, required int minutes, required int rounds, required int breakMin, required String sound}) {
    app = a;
    this.label = label;
    this.minutes = minutes;
    this.rounds = rounds;
    this.breakMin = breakMin;
    this.sound = sound;
    round = 1;
    studiedSec = 0;
    pauses = 0;
    allowUntil = null;
    startedAt = DateTime.now();
    _enter(FocusPhase.work);
    Reminders.reschedule(a, inFocus: true);
  }

  void _enter(FocusPhase p) {
    phase = p;
    pausedLeft = null;
    phaseEnds = DateTime.now().add(Duration(minutes: p == FocusPhase.work ? minutes : breakMin));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _sound(p == FocusPhase.work);
    _native();
    notifyListeners();
  }

  void _native() {
    final a = app;
    if (a == null) return;
    final blocking = phase == FocusPhase.work && a.profile.focusPause && !paused;
    NativeBridge.setFocus(
      active: blocking,
      packages: a.blockedPackages,
      endsAtMs: phaseEnds?.millisecondsSinceEpoch ?? 0,
      allowUntilMs: allowUntil?.millisecondsSinceEpoch ?? 0,
    );
  }

  Future<void> _sound(bool on) async {
    try {
      if (!on || sound == 'none') {
        await _player.stop();
        return;
      }
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource('sounds/$sound.wav'), volume: .5);
    } catch (_) {}
  }

  void _tick() {
    if (allowUntil != null && DateTime.now().isAfter(allowUntil!)) {
      allowUntil = null;
      _native();
      Reminders.show('Dizzy', 'Hết giờ nghỉ rồi. Quay lại phiên $label nhé.', payload: 'focus');
    }
    if (paused) return;
    if (phase == FocusPhase.work) studiedSec++;
    if (left == Duration.zero) {
      if (phase == FocusPhase.work) {
        if (round >= rounds) {
          finish(completed: true);
          return;
        }
        _enter(FocusPhase.rest);
        if (app?.profile.focusWater ?? false) {
          Reminders.show('Dizzy', 'Nghỉ $breakMin phút. Uống vài ngụm nước nhé 💧');
        }
      } else {
        round++;
        _enter(FocusPhase.work);
      }
    }
    notifyListeners();
  }

  void togglePause() {
    if (paused) {
      phaseEnds = DateTime.now().add(pausedLeft!);
      pausedLeft = null;
      _sound(phase == FocusPhase.work);
    } else {
      pausedLeft = left;
      _sound(false);
    }
    _native();
    notifyListeners();
  }

  /// Rời app bị chặn [m] phút rồi quay lại; phiên tạm dừng trong lúc đó.
  void allowFor(int m) {
    pauses++;
    allowUntil = DateTime.now().add(Duration(minutes: m));
    _native();
    notifyListeners();
  }

  void countPause() {
    pauses++;
    notifyListeners();
  }

  List<Habit> finish({required bool completed}) {
    _timer?.cancel();
    _sound(false);
    final a = app;
    var ticked = <Habit>[];
    lastPearls = 0;
    lastDayMinutes = 0;
    if (a != null && startedAt != null) {
      final before = a.pearls;
      ticked = a.finishFocus(
        FocusLog(start: startedAt!, planned: minutes * rounds, done: (studiedSec / 60).round(), label: label, pauses: pauses),
        completed: completed,
      );
      lastPearls = a.pearls - before;
      lastDayMinutes = a.focusMinutesOn(keyOf(dayOf(startedAt!)));
    }
    lastTicked = ticked;
    lastCompleted = completed;
    lastMinutes = (studiedSec / 60).round();
    phase = FocusPhase.done;
    NativeBridge.setFocus(active: false, packages: const [], endsAtMs: 0);
    if (a != null) Reminders.reschedule(a);
    notifyListeners();
    return ticked;
  }

  List<Habit> lastTicked = [];
  bool lastCompleted = false;
  int lastMinutes = 0;
  double lastPearls = 0;
  int lastDayMinutes = 0; // tổng phút Focus của ngày, gồm phiên vừa xong

  void reset() {
    phase = FocusPhase.idle;
    notifyListeners();
  }
}
