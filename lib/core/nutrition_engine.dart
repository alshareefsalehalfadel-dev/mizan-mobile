import 'dart:math' as math;

enum Sex { male, female }

enum ActivityLevel { sedentary, light, moderate, active, veryActive }

enum NutritionGoalType { cutting, bulking, maintenance }

class Macros {
  const Macros({
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  factory Macros.fromJson(Map<String, dynamic> json) {
    return Macros(
      kcal: (json['kcal'] ?? json['calories'] ?? 0).toDouble(),
      proteinG: (json['protein_g'] ?? json['proteinG'] ?? 0).toDouble(),
      carbsG: (json['carbs_g'] ?? json['carbsG'] ?? 0).toDouble(),
      fatG: (json['fat_g'] ?? json['fatG'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'kcal': kcal.round(),
        'protein_g': _r1(proteinG),
        'carbs_g': _r1(carbsG),
        'fat_g': _r1(fatG),
      };
}

class DailyTargets {
  const DailyTargets({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.bmr,
    required this.tdee,
    required this.safetyFlags,
  });

  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final int bmr;
  final int tdee;
  final List<String> safetyFlags;
}

class ClinicalSafetyResult {
  const ClinicalSafetyResult({
    required this.safe,
    required this.coppaBlocked,
    required this.flags,
    required this.messageAr,
    required this.messageEn,
  });

  final bool safe;
  final bool coppaBlocked;
  final List<String> flags;
  final String messageAr;
  final String messageEn;
}

class MealVisionItem {
  MealVisionItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.grams,
    required this.state,
    required this.supportsRawCookedToggle,
    required this.per100gCooked,
    this.per100gRaw,
    required this.source,
    required this.confidence,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  double grams;
  String state; // 'cooked' | 'raw'
  final bool supportsRawCookedToggle;
  final Macros per100gCooked;
  final Macros? per100gRaw;
  final String source; // 'verified_db' | 'ai_estimate'
  final double confidence;

  Macros get activePer100g {
    if (state == 'raw' && per100gRaw != null) {
      return per100gRaw!;
    }
    return per100gCooked;
  }

  Macros get computedMacros => NutritionEngine.calculateItemMacros(activePer100g, grams);

  factory MealVisionItem.fromJson(Map<String, dynamic> json) {
    return MealVisionItem(
      id: (json['id'] ?? 'item-${DateTime.now().microsecondsSinceEpoch}').toString(),
      nameAr: (json['name_ar'] ?? json['nameAr'] ?? 'صنف غذائي').toString(),
      nameEn: (json['name_en'] ?? json['nameEn'] ?? 'Food item').toString(),
      grams: (json['estimated_grams'] ?? json['grams'] ?? 100).toDouble(),
      state: (json['state'] ?? 'cooked').toString() == 'raw' ? 'raw' : 'cooked',
      supportsRawCookedToggle: json['supports_raw_cooked_toggle'] == true,
      per100gCooked: Macros.fromJson(
        Map<String, dynamic>.from(json['per_100g_cooked'] as Map? ?? const {}),
      ),
      per100gRaw: json['per_100g_raw'] is Map
          ? Macros.fromJson(Map<String, dynamic>.from(json['per_100g_raw'] as Map))
          : null,
      source: (json['source'] ?? 'ai_estimate').toString(),
      confidence: (json['confidence'] ?? 0.72).toDouble(),
    );
  }
}

class HiddenIngredientPrompt {
  HiddenIngredientPrompt({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.grams,
    required this.per100g,
    this.included = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  double grams;
  final Macros per100g;
  bool included;

  Macros get computedMacros => NutritionEngine.calculateItemMacros(per100g, grams);

  factory HiddenIngredientPrompt.fromJson(Map<String, dynamic> json) {
    return HiddenIngredientPrompt(
      id: (json['id'] ?? 'oil-1').toString(),
      nameAr: (json['name_ar'] ?? 'زيت طبخ').toString(),
      nameEn: (json['name_en'] ?? 'Cooking oil').toString(),
      grams: (json['suggested_grams'] ?? 10).toDouble(),
      per100g: Macros.fromJson(
        Map<String, dynamic>.from(json['per_100g'] as Map? ?? const {}),
      ),
      included: json['included_by_default'] == true,
    );
  }
}

class SmartPortionResult {
  const SmartPortionResult({
    required this.recommendedGrams,
    required this.limitingFactor,
    required this.resultingCalories,
    required this.resultingProteinG,
    required this.resultingCarbsG,
    required this.resultingFatG,
  });

  final int recommendedGrams;
  final String limitingFactor;
  final int resultingCalories;
  final double resultingProteinG;
  final double resultingCarbsG;
  final double resultingFatG;
}

double _r1(double v) => (v * 10).round() / 10;

class NutritionEngine {
  static const Map<ActivityLevel, double> _activityMultipliers = {
    ActivityLevel.sedentary: 1.2,
    ActivityLevel.light: 1.375,
    ActivityLevel.moderate: 1.55,
    ActivityLevel.active: 1.725,
    ActivityLevel.veryActive: 1.9,
  };

  static int calculateAgeFromDob(String dob, {DateTime? today}) {
    final parsed = DateTime.tryParse(dob);
    if (parsed == null) {
      throw const FormatException('Invalid DOB format');
    }
    final now = today ?? DateTime.now();
    var age = now.year - parsed.year;
    final hasHadBirthday = now.month > parsed.month ||
        (now.month == parsed.month && now.day >= parsed.day);
    if (!hasHadBirthday) {
      age -= 1;
    }
    return age;
  }

  static ClinicalSafetyResult evaluateClinicalSafety({
    required String dob,
    bool isPregnant = false,
    bool hasMedicalConditions = false,
    bool hasEatingDisorderRisk = false,
    DateTime? today,
  }) {
    final age = calculateAgeFromDob(dob, today: today);
    if (age < 18) {
      return const ClinicalSafetyResult(
        safe: false,
        coppaBlocked: true,
        flags: ['under_18'],
        messageAr:
            'عذراً، تطبيق ميزان مخصص للبالغين بعمر 18 سنة أو أكثر فقط حمايةً لسلامة وخصوصية القاصرين.',
        messageEn:
            'Sorry, MIZAN is strictly for adults aged 18 and older to protect minors.',
      );
    }

    final flags = <String>[];
    if (isPregnant) flags.add('pregnancy');
    if (hasMedicalConditions) flags.add('medical_condition');
    if (hasEatingDisorderRisk) flags.add('eating_disorder_risk');

    if (flags.isNotEmpty) {
      return ClinicalSafetyResult(
        safe: false,
        coppaBlocked: false,
        flags: flags,
        messageAr:
            'لحمايتك، لن نطبق عجزاً حرارياً تلقائياً. يرجى استشارة طبيب أو أخصائي تغذية مرخص.',
        messageEn:
            'For your safety, automated calorie deficits are paused. Please consult a licensed clinician or dietitian.',
      );
    }

    return const ClinicalSafetyResult(
      safe: true,
      coppaBlocked: false,
      flags: ['none'],
      messageAr: '',
      messageEn: '',
    );
  }

  /// Mifflin-St. Jeor BMR formula matching `src/lib/nutrition-engine.ts` 1-to-1.
  static int calculateBmr({
    required double weightKg,
    required double heightCm,
    required int ageYears,
    required Sex sex,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * ageYears;
    final adjusted = sex == Sex.male ? base + 5 : base - 161;
    return adjusted.round();
  }

  static int calculateTdee(int bmr, ActivityLevel activityLevel) {
    return (bmr * (_activityMultipliers[activityLevel] ?? 1.55)).round();
  }

  static double calculateMaxSafeWeeklyLossKg(double weightKg) {
    if (weightKg <= 0) return 0.5;
    return ((weightKg * 0.01).clamp(0.25, 1.0) * 100).round() / 100;
  }

  static DailyTargets calculateDailyTargets({
    required double weightKg,
    required double heightCm,
    required int ageYears,
    required Sex sex,
    required ActivityLevel activityLevel,
    required NutritionGoalType goal,
    double? requestedWeeklyLossKg,
  }) {
    final bmr = calculateBmr(
      weightKg: weightKg,
      heightCm: heightCm,
      ageYears: ageYears,
      sex: sex,
    );
    final tdee = calculateTdee(bmr, activityLevel);
    final minFloor = sex == Sex.male ? 1500 : 1200;
    final flags = <String>[];

    final maxSafeDeficit = (calculateMaxSafeWeeklyLossKg(weightKg) * 1100).round();
    final requestedDeficit = (requestedWeeklyLossKg != null && requestedWeeklyLossKg > 0)
        ? (requestedWeeklyLossKg * 1100).round()
        : 450;
    final appliedDeficit = math.min(requestedDeficit, maxSafeDeficit);
    if (goal == NutritionGoalType.cutting && requestedDeficit > maxSafeDeficit) {
      flags.add('weekly_loss_capped');
    }

    var targetCalories = switch (goal) {
      NutritionGoalType.cutting => tdee - appliedDeficit,
      NutritionGoalType.bulking => tdee + 300,
      NutritionGoalType.maintenance => tdee,
    };

    if (targetCalories < minFloor) {
      targetCalories = minFloor;
      flags.add('calorie_floor_applied');
    }

    final proteinG = _r1((weightKg * (goal == NutritionGoalType.cutting ? 2.0 : 1.8)).clamp(60, 260));
    final fatG = _r1((targetCalories * 0.25) / 9);
    final carbsG = _r1(math.max(50, (targetCalories - proteinG * 4 - fatG * 9) / 4));

    return DailyTargets(
      calories: targetCalories.round(),
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      bmr: bmr,
      tdee: tdee,
      safetyFlags: flags.isEmpty ? const ['none'] : flags,
    );
  }

  static Macros calculateItemMacros(Macros per100g, double grams) {
    final safeGrams = math.max(0.0, grams);
    final factor = safeGrams / 100.0;
    return Macros(
      kcal: (per100g.kcal * factor).roundToDouble(),
      proteinG: _r1(per100g.proteinG * factor),
      carbsG: _r1(per100g.carbsG * factor),
      fatG: _r1(per100g.fatG * factor),
    );
  }

  static Macros calculateMealVisionTotals({
    required List<MealVisionItem> items,
    required List<HiddenIngredientPrompt> hiddenIngredients,
  }) {
    var kcal = 0.0;
    var p = 0.0;
    var c = 0.0;
    var f = 0.0;

    for (final item in items) {
      final m = item.computedMacros;
      kcal += m.kcal;
      p += m.proteinG;
      c += m.carbsG;
      f += m.fatG;
    }

    for (final h in hiddenIngredients) {
      if (!h.included || h.grams <= 0) continue;
      final m = h.computedMacros;
      kcal += m.kcal;
      p += m.proteinG;
      c += m.carbsG;
      f += m.fatG;
    }

    return Macros(
      kcal: kcal.roundToDouble(),
      proteinG: _r1(p),
      carbsG: _r1(c),
      fatG: _r1(f),
    );
  }

  static SmartPortionResult calculateSmartPortion({
    required Macros per100g,
    required double remainingCalories,
    required double remainingProteinG,
    required double remainingCarbsG,
    required double remainingFatG,
  }) {
    final remCal = math.max(0.0, remainingCalories);
    final candidates = <String, double>{};

    if (per100g.kcal > 0) candidates['calories'] = (remCal / per100g.kcal) * 100;
    if (per100g.proteinG > 0 && remainingProteinG > 0) {
      candidates['protein'] = (remainingProteinG / per100g.proteinG) * 100;
    }
    if (per100g.carbsG > 0 && remainingCarbsG > 0) {
      candidates['carbs'] = (remainingCarbsG / per100g.carbsG) * 100;
    }
    if (per100g.fatG > 0 && remainingFatG > 0) {
      candidates['fat'] = (remainingFatG / per100g.fatG) * 100;
    }

    var limiting = 'calories';
    var minG = double.infinity;
    candidates.forEach((k, v) {
      if (v < minG) {
        minG = v;
        limiting = k;
      }
    });

    final recommended = (minG.isFinite ? minG : 0.0).clamp(0.0, 1000.0).round();
    final resulting = calculateItemMacros(per100g, recommended.toDouble());
    return SmartPortionResult(
      recommendedGrams: recommended,
      limitingFactor: limiting,
      resultingCalories: resulting.kcal.round(),
      resultingProteinG: resulting.proteinG,
      resultingCarbsG: resulting.carbsG,
      resultingFatG: resulting.fatG,
    );
  }
}
