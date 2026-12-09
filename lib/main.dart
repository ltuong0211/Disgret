import 'package:flutter/material.dart';

import 'app.dart';
import 'data/store.dart';
import 'logic/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  String? payload;
  try {
    payload = await Reminders.init();
  } catch (_) {}
  runApp(DisGretApp(state: state, launchPayload: payload));
}
