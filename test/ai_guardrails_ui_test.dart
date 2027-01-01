import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/features/coach/coach_screen.dart';
import 'package:mizan_mobile/features/food/meal_vision_sheet.dart';

class _GuardrailFakeApi extends MizanApiClient {
  _GuardrailFakeApi()
      : super(baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev');

  @override
  Future<Map<String, dynamic>> sendCoachMessage(
    String content,
    String language,
  ) async {
    return {
      'ok': true,
      'guardrailTriggered': true,
      'category': 'medical_boundary',
      'reply': 'تطبيق ميزان هو رفيق تغذية وليس طبيباً.',
    };
  }
}

void main() {
  testWidgets('MealVisionSheet renders amber lowConfidenceWarning banner', (tester) async {
    final state = AppState(apiClient: _GuardrailFakeApi());
    final res = MealVisionResponse(
      mode: 'workers_ai',
      mealSuggestionAr: 'وجبة تجريبية',
      mealSuggestionEn: 'Test Meal',
      lowConfidenceWarning: true,
      items: [
        MealVisionItem(
          id: 'item-1',
          nameAr: 'دجاج مشوي',
          nameEn: 'Grilled Chicken',
          grams: 150,
          state: 'cooked',
          supportsRawCookedToggle: true,
          per100gCooked: const Macros(kcal: 165, proteinG: 31, carbsG: 0, fatG: 3.6),
          source: 'verified_db',
          confidence: 0.45,
        ),
      ],
      hiddenIngredients: const [],
      disclaimerAr: 'تقديري',
      disclaimerEn: 'Estimate',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MealVisionSheet(
              appState: state,
              response: res,
              onSaved: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('تقدير منخفض الدقة — يرجى التحقق من الوزن بدقة قبل الحفظ'),
      findsOneWidget,
    );
  });

  testWidgets('CoachScreen displays safety support card when guardrailTriggered is true', (tester) async {
    final state = AppState(apiClient: _GuardrailFakeApi());

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CoachScreen(appState: state),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'شخصلي أعراضي');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('تطبيق ميزان هو رفيق تغذية وليس طبيباً.'), findsOneWidget);
    expect(find.byIcon(Icons.health_and_safety_outlined), findsOneWidget);
  });

  test('NutritionEngine caps safe weekly weight loss at <=1.0 kg or <=1% body weight', () {
    expect(NutritionEngine.calculateMaxSafeWeeklyLossKg(60), 0.6);
    expect(NutritionEngine.calculateMaxSafeWeeklyLossKg(130), 1.0);
    final targets = NutritionEngine.calculateDailyTargets(
      weightKg: 80,
      heightCm: 180,
      ageYears: 28,
      sex: Sex.male,
      activityLevel: ActivityLevel.active,
      goal: NutritionGoalType.cutting,
      requestedWeeklyLossKg: 2.5,
    );
    expect(targets.safetyFlags, contains('weekly_loss_capped'));
    expect(targets.calories, greaterThanOrEqualTo(1500));
  });
}
