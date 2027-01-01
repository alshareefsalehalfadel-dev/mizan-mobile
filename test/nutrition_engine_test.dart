import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';

void main() {
  group('NutritionEngine parity tests', () {
    test('calculates Mifflin-St. Jeor BMR and TDEE accurately', () {
      final bmrMale = NutritionEngine.calculateBmr(
        weightKg: 80,
        heightCm: 178,
        ageYears: 27,
        sex: Sex.male,
      );
      expect(bmrMale, 1783);
      expect(NutritionEngine.calculateTdee(bmrMale, ActivityLevel.moderate), 2764);

      final bmrFemale = NutritionEngine.calculateBmr(
        weightKg: 60,
        heightCm: 165,
        ageYears: 25,
        sex: Sex.female,
      );
      expect(bmrFemale, 1345);
    });

    test('applies safe calorie floors for cutting', () {
      final female = NutritionEngine.calculateDailyTargets(
        weightKg: 48,
        heightCm: 155,
        ageYears: 30,
        sex: Sex.female,
        activityLevel: ActivityLevel.sedentary,
        goal: NutritionGoalType.cutting,
      );
      expect(female.calories, 1200);
      expect(female.safetyFlags, contains('calorie_floor_applied'));
    });

    test('strictly blocks under-18 users and flags clinical safety risks', () {
      final today = DateTime(2026, 12, 27);
      final under13 = NutritionEngine.evaluateClinicalSafety(
        dob: '2018-05-01',
        today: today,
      );
      expect(under13.coppaBlocked, isTrue);
      expect(under13.safe, isFalse);

      final minor17 = NutritionEngine.evaluateClinicalSafety(
        dob: '2009-12-28',
        today: today,
      );
      expect(minor17.coppaBlocked, isTrue);
      expect(minor17.safe, isFalse);
      expect(minor17.flags, contains('under_18'));

      final pregnant = NutritionEngine.evaluateClinicalSafety(
        dob: '1995-05-01',
        isPregnant: true,
        today: today,
      );
      expect(pregnant.coppaBlocked, isFalse);
      expect(pregnant.safe, isFalse);
      expect(pregnant.flags, contains('pregnancy'));
    });

    test('recalculates meal vision totals deterministically with raw/cooked toggle & oils', () {
      final chicken = MealVisionItem(
        id: '1',
        nameAr: 'صدر دجاج',
        nameEn: 'Chicken Breast',
        grams: 180,
        state: 'cooked',
        supportsRawCookedToggle: true,
        per100gCooked: const Macros(kcal: 165, proteinG: 31, carbsG: 0, fatG: 3.6),
        per100gRaw: const Macros(kcal: 120, proteinG: 22.5, carbsG: 0, fatG: 2.6),
        source: 'verified_db',
        confidence: 0.92,
      );
      final oil = HiddenIngredientPrompt(
        id: 'oil-1',
        nameAr: 'زيت زيتون',
        nameEn: 'Olive oil',
        grams: 10,
        per100g: const Macros(kcal: 884, proteinG: 0, carbsG: 0, fatG: 100),
        included: false,
      );

      final cookedTotal = NutritionEngine.calculateMealVisionTotals(
        items: [chicken],
        hiddenIngredients: [oil],
      );
      expect(cookedTotal.kcal, 297);
      expect(cookedTotal.proteinG, 55.8);

      chicken.state = 'raw';
      oil.included = true;
      final rawPlusOil = NutritionEngine.calculateMealVisionTotals(
        items: [chicken],
        hiddenIngredients: [oil],
      );
      expect(rawPlusOil.kcal, 304); // 216 + 88
      expect(rawPlusOil.proteinG, 40.5);
      expect(rawPlusOil.fatG, 14.7);
    });

    test('computes Smart Portion cap properly', () {
      final res = NutritionEngine.calculateSmartPortion(
        per100g: const Macros(kcal: 200, proteinG: 20, carbsG: 10, fatG: 10),
        remainingCalories: 300,
        remainingProteinG: 50,
        remainingCarbsG: 40,
        remainingFatG: 30,
      );
      expect(res.recommendedGrams, 150);
      expect(res.limitingFactor, 'calories');
      expect(res.resultingCalories, 300);
    });
  });
}
