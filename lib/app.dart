import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/auth/splash_screen.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';
import 'package:mizan_mobile/l10n/generated/app_localizations.dart';

class MizanApp extends StatelessWidget {
  const MizanApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'MIZAN | ميزان',
          debugShowCheckedModeBanner: false,
          locale: appState.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildMizanTheme(appState.locale),
          home: appState.isAuthenticated
              ? AppShell(appState: appState)
              : SplashScreen(appState: appState),
        );
      },
    );
  }
}
