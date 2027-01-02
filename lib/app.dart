import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/auth/splash_screen.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';
import 'package:mizan_mobile/l10n/generated/app_localizations.dart';

class MizanApp extends StatefulWidget {
  const MizanApp({super.key, required this.appState});

  final AppState appState;

  @override
  State<MizanApp> createState() => _MizanAppState();
}

class _MizanAppState extends State<MizanApp> {
  bool _precached = false;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_onAppStateChanged);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onAppStateChanged);
    super.dispose();
  }

  void _onAppStateChanged() {
    final notice = widget.appState.consumeSessionExpiredNotice();
    if (notice == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(notice),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      for (final asset in const [
        'assets/brand/mizan_logo_mark.png',
        'assets/brand/mizan_logo_mark_dark.png',
        'assets/brand/mizan_app_icon.png',
        'assets/brand/meal_lunch.jpg',
      ]) {
        precacheImage(AssetImage(asset), context).catchError((_) {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          scaffoldMessengerKey: _messengerKey,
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
          darkTheme: buildMizanDarkTheme(appState.locale),
          themeMode: appState.themeMode,
          home: appState.isAuthenticated
              ? AppShell(appState: appState)
              : SplashScreen(appState: appState),
        );
      },
    );
  }
}
