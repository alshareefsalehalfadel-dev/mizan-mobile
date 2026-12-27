import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';

Widget _buildTestApp({
  required Locale locale,
  required Widget home,
  bool disableAnimations = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 844),
      disableAnimations: disableAnimations,
    ),
    child: MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildMizanTheme(locale),
      home: home,
    ),
  );
}

void main() {
  testWidgets('Arabic RTL date wheel picker scrolls and confirms updated date',
      (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      _buildTestApp(
        locale: const Locale('ar'),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                picked = await showMizanDateWheelPicker(
                  context,
                  initialDate: DateTime(1999, 5, 15),
                  minDate: DateTime(1920, 1, 1),
                  maxDate: DateTime(2030, 12, 31),
                  isArabic: true,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('تأكيد'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
    expect(find.byKey(const ValueKey('mizan_date_day_wheel')), findsOneWidget);
    expect(find.byKey(const ValueKey('mizan_date_month_wheel')), findsOneWidget);
    expect(find.byKey(const ValueKey('mizan_date_year_wheel')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('mizan_date_year_wheel')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked!.year, greaterThan(1999));
  });

  testWidgets(
      'English LTR datetime wheel picker shows Today, confirms, and cancel returns null',
      (tester) async {
    final now = DateTime.now();
    final initial = DateTime(now.year, now.month, now.day, 9, 15);
    DateTime? picked = initial;
    await tester.pumpWidget(
      _buildTestApp(
        locale: const Locale('en'),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                picked = await showMizanDateTimeWheelPicker(
                  context,
                  initialDateTime: initial,
                  isArabic: false,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    // Open and cancel -> returns null
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(picked, isNull);

    // Open, scroll hour wheel, and confirm -> returns updated DateTime
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('mizan_dt_hour_wheel')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked!.hour, isNot(9));
  });

  testWidgets(
      'Arabic RTL time wheel picker keeps clock digits LTR and confirms TimeOfDay',
      (tester) async {
    TimeOfDay? picked;
    await tester.pumpWidget(
      _buildTestApp(
        locale: const Locale('ar'),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                picked = await showMizanTimeWheelPicker(
                  context,
                  initialTime: const TimeOfDay(hour: 9, minute: 30),
                  isArabic: true,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final clockGroupFinder =
        find.byKey(const ValueKey('mizan_time_clock_ltr_group'));
    expect(clockGroupFinder, findsOneWidget);
    final dirWidget = tester.widget<Directionality>(
      find.ancestor(
        of: clockGroupFinder,
        matching: find.byType(Directionality),
      ).first,
    );
    expect(dirWidget.textDirection, TextDirection.ltr);
    expect(find.text('ص'), findsWidgets);
    expect(find.text('م'), findsWidgets);

    await tester.drag(
      find.byKey(const ValueKey('mizan_time_minute_wheel')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked!.minute, greaterThan(30));
  });

  testWidgets('Date wheel picker works cleanly with disableAnimations enabled',
      (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      _buildTestApp(
        locale: const Locale('ar'),
        disableAnimations: true,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                picked = await showMizanDateWheelPicker(
                  context,
                  initialDate: DateTime(2000, 2, 29),
                  minDate: DateTime(1920, 1, 1),
                  maxDate: DateTime(2030, 12, 31),
                  isArabic: true,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();

    expect(picked, DateTime(2000, 2, 29));
  });
}
