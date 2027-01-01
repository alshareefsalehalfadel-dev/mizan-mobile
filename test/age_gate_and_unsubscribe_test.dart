import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/widgets/cancel_subscription_sheet.dart';
import 'package:mizan_mobile/features/auth/auth_screen.dart';
import 'package:mizan_mobile/features/onboarding/onboarding_screen.dart';
import 'package:mizan_mobile/features/profile/subscribe_screen.dart';

class _FakeApiClient extends MizanApiClient {
  _FakeApiClient() : super(baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev');

  int cancelCalls = 0;

  @override
  Future<Map<String, dynamic>> cancelSubscription() async {
    cancelCalls += 1;
    return {
      'ok': true,
      'accessUntil': '2027-02-01T00:00:00.000Z',
      'subscription': {
        'planId': 'syria_monthly',
        'status': 'cancelled',
        'currentPeriodEnd': '2027-02-01T00:00:00.000Z',
      },
    };
  }
}

void main() {
  testWidgets('AuthScreen signup shows 18+ gate and Under 18 triggers child-safety screen with Close App', (tester) async {
    final state = AppState(apiClient: _FakeApiClient());
    var closePressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AuthScreen(
            appState: state,
            initialSignUp: true,
            onCloseApp: () => closePressed = true,
          ),
        ),
      ),
    );

    expect(find.text('أؤكد أن عمري 18 سنة أو أكثر'), findsOneWidget);
    expect(find.text('أقل من 18 سنة'), findsOneWidget);

    await tester.tap(find.text('أقل من 18 سنة'));
    await tester.pumpAndSettle();

    expect(find.text('مخصص للبالغين فقط (18+)'), findsOneWidget);
    expect(find.text('إغلاق التطبيق'), findsOneWidget);

    await tester.tap(find.text('إغلاق التطبيق'));
    await tester.pump();
    expect(closePressed, isTrue);
  });

  testWidgets('OnboardingScreen blocks Under 18 and shows Close App button', (tester) async {
    final state = AppState(apiClient: _FakeApiClient());
    var closePressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: OnboardingScreen(
            appState: state,
            onCloseApp: () => closePressed = true,
          ),
        ),
      ),
    );

    expect(find.text('أؤكد أن عمري 18 سنة أو أكثر'), findsOneWidget);
    await tester.tap(find.text('أقل من 18 سنة'));
    await tester.pumpAndSettle();

    expect(find.text('مخصص للبالغين فقط (18+)'), findsOneWidget);
    await tester.tap(find.text('إغلاق التطبيق'));
    await tester.pump();
    expect(closePressed, isTrue);
  });

  testWidgets('1-tap Unsubscribe sheet displays end-of-access date and cancels immediately', (tester) async {
    final fakeApi = _FakeApiClient();
    final state = AppState(apiClient: fakeApi);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showMizanCancelSubscriptionSheet(
                    context,
                    isArabic: true,
                    planName: 'syria_monthly',
                    expiresAt: '2027-02-01T00:00:00.000Z',
                    onConfirmCancel: () async {
                      await state.cancelActiveSubscription();
                    },
                  );
                },
                child: const Text('فتح الإلغاء'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('فتح الإلغاء'));
    await tester.pumpAndSettle();

    expect(find.textContaining('2027-02-01'), findsOneWidget);
    expect(find.text('تأكيد الإلغاء'), findsOneWidget);

    await tester.tap(find.text('تأكيد الإلغاء'));
    await tester.pumpAndSettle();

    expect(fakeApi.cancelCalls, 1);
  });

  testWidgets('SubscribeScreen exposes prominent Unsubscribe button', (tester) async {
    final fakeApi = _FakeApiClient();
    final state = AppState(apiClient: fakeApi);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SubscribeScreen(appState: state),
        ),
      ),
    );

    expect(find.text('إلغاء الاشتراك'), findsWidgets);
  });
}
