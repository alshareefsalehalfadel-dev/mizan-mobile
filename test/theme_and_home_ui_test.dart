import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';

class _OfflineFakeApi extends MizanApiClient {
  _OfflineFakeApi()
      : super(baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev');

  @override
  Future<List<Map<String, dynamic>>> searchFoods(String q) async => const [];

  @override
  Future<List<Map<String, dynamic>>> discoverProducts({
    String? query,
    String? barcode,
  }) async =>
      const [];
}

Widget _wrapApp(AppState state, Size size) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        locale: state.locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildMizanTheme(state.locale),
        darkTheme: buildMizanDarkTheme(state.locale),
        themeMode: state.themeMode,
        home: AppShell(appState: state),
      ),
    ),
  );
}

void main() {
  testWidgets(
      'HomeScreen matches redesigned layout and navigates across 4 tabs + dark mode',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState(apiClient: _OfflineFakeApi());
    expect(state.themeMode, ThemeMode.light);

    await tester.pumpWidget(_wrapApp(state, const Size(390, 844)));
    await tester.pumpAndSettle();

    // Verify key Home screen visual elements
    expect(find.text('صباح الخير'), findsOneWidget);
    expect(find.text('خلينا نبدأ يومك بتوازن'), findsOneWidget);
    expect(find.text('742'), findsOneWidget);
    expect(find.text('سعرة حرارية'), findsOneWidget);
    expect(find.text('من 2200'), findsOneWidget);
    expect(find.text('البروتين'), findsOneWidget);
    expect(find.text('الكربوهيدرات'), findsOneWidget);
    expect(find.text('الدهون'), findsOneWidget);
    expect(find.text('وجبات اليوم'), findsOneWidget);
    expect(find.text('الغداء'), findsOneWidget);
    expect(find.text('547 سعرة حرارية'), findsOneWidget);
    expect(find.text('إضافة وجبة جديدة'), findsOneWidget);

    // Verify 4 bottom navigation tabs and confirm the dock sits at the bottom (not top)
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('إحصائياتي'), findsOneWidget);
    expect(find.text('خططي'), findsOneWidget);
    expect(find.text('حسابي'), findsOneWidget);
    expect(tester.getTopLeft(find.text('الرئيسية')).dy, greaterThan(700));

    // Switch to Profile tab and toggle optional Dark Mode
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('mizan_theme_dark_btn')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mizan_theme_dark_btn')));
    await tester.pumpAndSettle();
    expect(state.themeMode, ThemeMode.dark);
    expect(state.isDarkMode, isTrue);

    // Switch back to Home in Dark Mode and confirm zero layout errors
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('صباح الخير'), findsOneWidget);
  });

  testWidgets('AppShell renders cleanly on desktop viewport without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState(apiClient: _OfflineFakeApi());
    await tester.pumpWidget(_wrapApp(state, const Size(1280, 800)));
    await tester.pumpAndSettle();

    expect(find.text('صباح الخير'), findsOneWidget);
    expect(find.text('إضافة وجبة جديدة'), findsOneWidget);
  });
}
