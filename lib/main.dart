import 'package:flutter/material.dart';

import 'app.dart';
import 'data/store.dart';
import 'logic/focus.dart';
import 'logic/reminders.dart';
import 'release.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  state.account.onReceive = () => Reminders.reschedule(state, inFocus: FocusSession.instance.active);
  String? payload;
  try {
    payload = await Reminders.init();
  } catch (_) {}
  if (accountsOn) await state.account.start();
  runApp(DisGretApp(state: state, launchPayload: payload));
}
