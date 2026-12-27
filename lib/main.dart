import 'package:flutter/material.dart';
import 'package:mizan_mobile/app.dart';
import 'package:mizan_mobile/core/state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  appState.bootstrap();
  runApp(MizanApp(appState: appState));
}
