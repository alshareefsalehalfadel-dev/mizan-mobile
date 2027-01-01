import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.appState,
    required this.onOpenVision,
    this.onOpenMealsTab,
  });

  final AppState appState;
  final VoidCallback onOpenVision;
  final VoidCallback? onOpenMealsTab;

  Future<void> _pickDiaryDate(BuildContext context, bool isAr) async {
    final picked = await showMizanDateWheelPicker(
      context,
      initialDate: appState.selectedDate,
      minDate: DateTime(2024, 1, 1),
      maxDate: DateTime.now(),
      title: isAr ? 'اختر يوم اليوميات' : 'Select Diary Date',
      isArabic: isAr,
    );
    if (picked != null) {
      await appState.setSelectedDate(picked);
    }
  }

  void _openQuickMenuSheet(BuildContext context) {
    final isAr = appState.isArabic;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: appState,
        builder: (ctx, _) {
          final p = ctx.mizan;
          final ar = appState.isArabic;
          final isDark = appState.isDarkMode;
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                padding: EdgeInsetsDirectional.fromSTEB(
                  20,
                  12,
                  20,
                  MediaQuery.viewPaddingOf(ctx).bottom + 24,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      p.surfaceElevated.withValues(alpha: 0.96),
                      p.bgMid.withValues(alpha: 0.96),
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(top: BorderSide(color: p.glassBorder)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.divider,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.notifications_active_outlined, color: p.accent, size: 22),
                        const SizedBox(width: 10),
                        Text(
                          ar ? 'الإشعارات والإعدادات السريعة' : 'Alerts & Quick Settings',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: p.heading,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      borderRadius: 20,
                      padding: const EdgeInsetsDirectional.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: p.accentSoftBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.spa_outlined, color: p.heading, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ar ? 'تذكير التوازن اليومي' : 'Daily Balance Reminder',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: p.heading,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ar
                                      ? 'متبقي ${math.max(0, appState.targetCalories - (appState.summary['calories'] ?? 0).round())} سعرة حرارية لهدفك اليوم.'
                                      : '${math.max(0, appState.targetCalories - (appState.summary['calories'] ?? 0).round())} kcal remaining for your daily goal.',
                                  style: TextStyle(color: p.muted, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PressableScale(
                            onTap: appState.toggleThemeMode,
                            child: GlassCard(
                              borderRadius: 18,
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                    size: 18,
                                    color: p.accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      isDark
                                          ? (ar ? 'الوضع الفاتح' : 'Light Mode')
                                          : (ar ? 'الوضع الداكن' : 'Dark Mode'),
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: p.heading,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PressableScale(
                            onTap: appState.toggleLocale,
                            child: GlassCard(
                              borderRadius: 18,
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.translate_rounded, size: 18, color: p.accent),
                                  const SizedBox(width: 8),
                                  Text(
                                    ar ? 'English' : 'العربية',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: p.heading,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    PressableScale(
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        await _pickDiaryDate(context, isAr);
                      },
                      child: GlassCard(
                        borderRadius: 18,
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 18, color: p.accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${ar ? 'تاريخ اليوميات:' : 'Diary Date:'} ${formatDisplayDate(appState.selectedDate, isArabic: ar, showRelativeToday: true)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: p.heading,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Icon(Icons.unfold_more_rounded, size: 18, color: p.muted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final p = context.mizan;
        final isAr = appState.isArabic;
        final consumed = (appState.summary['calories'] ?? 0).toDouble();
        final target = appState.targetCalories.toDouble();
        final pct = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
        final protein = (appState.summary['proteinG'] ?? 0).toDouble();
        final carbs = (appState.summary['carbsG'] ?? 0).toDouble();
        final fat = (appState.summary['fatG'] ?? 0).toDouble();

        final meals = appState.meals.isNotEmpty
            ? appState.meals
            : [
                {
                  'slot': 'lunch',
                  'titleAr': 'الغداء',
                  'titleEn': 'Lunch',
                  'totalCalories': 547,
                  'verificationStatus': 'verified',
                  'assetImage': 'assets/brand/meal_lunch.jpg',
                },
              ];

        final now = DateTime.now();
        final isToday = appState.selectedDate.year == now.year &&
            appState.selectedDate.month == now.month &&
            appState.selectedDate.day == now.day;
        final mealsHeading = isToday
            ? (isAr ? 'وجبات اليوم' : "Today's Meals")
            : (isAr
                ? 'وجبات ${formatDisplayDate(appState.selectedDate, isArabic: true)}'
                : 'Meals • ${formatDisplayDate(appState.selectedDate, isArabic: false)}');

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: MizanAmbientBackground(
            child: SafeArea(
              bottom: false,
              child: MizanResponsiveBody(
                maxWidth: 460,
                child: RefreshIndicator(
                  color: p.accent,
                  backgroundColor: p.surfaceElevated,
                  onRefresh: appState.refreshDashboard,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 118),
                    children: [
                      // 1. Header Bar: MIZAN brand logo (start) & frosted Bell button (end)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsetsDirectional.only(top: 2),
                            child: MizanBrandLogo(markHeight: 34),
                          ),
                          PressableScale(
                            onTap: () => _openQuickMenuSheet(context),
                            child: ClipOval(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: p.glassTop.withValues(alpha: p.isDark ? 0.65 : 0.72),
                                    border: Border.all(
                                      color: p.glassBorder,
                                      width: 1.1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: p.glassShadow,
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.notifications_none_rounded,
                                    color: p.heading,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 2. Greeting Title + Balance Subtitle + Signature Brush Swoosh
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'صباح الخير' : 'Good Morning',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: p.heading,
                              height: 1.12,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isAr ? 'خلينا نبدأ يومك بتوازن' : "Let's start your day in balance",
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              color: p.muted,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: 96,
                            height: 6,
                            child: CustomPaint(
                              painter: _SwooshUnderlinePainter(
                                color: p.ringStart,
                                isRtl: isAr,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // 3. Unified Frosted Glass Calories + Macros Card
                      GlassCard(
                        borderRadius: 28,
                        blur: 22,
                        padding: const EdgeInsetsDirectional.fromSTEB(16, 22, 16, 22),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Macros Column (Right side in RTL, Left side in LTR)
                              Expanded(
                                flex: 10,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _MacroCompactRow(
                                      label: isAr ? 'البروتين' : 'Protein',
                                      value: protein,
                                      target: appState.targetProteinG,
                                      color: p.protein,
                                      badgeBg: p.proteinBg,
                                      icon: Icons.fitness_center_rounded,
                                    ),
                                    const SizedBox(height: 16),
                                    _MacroCompactRow(
                                      label: isAr ? 'الكربوهيدرات' : 'Carbs',
                                      value: carbs,
                                      target: appState.targetCarbsG,
                                      color: p.carbs,
                                      badgeBg: p.carbsBg,
                                      icon: Icons.eco_rounded,
                                    ),
                                    const SizedBox(height: 16),
                                    _MacroCompactRow(
                                      label: isAr ? 'الدهون' : 'Fats',
                                      value: fat,
                                      target: appState.targetFatG,
                                      color: p.fat,
                                      badgeBg: p.fatBg,
                                      icon: Icons.water_drop_rounded,
                                    ),
                                  ],
                                ),
                              ),

                              // Delicate vertical hairline divider
                              Container(
                                width: 1,
                                margin: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      p.divider,
                                      p.divider,
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),

                              // Calorie Progress Ring (Left side in RTL, Right side in LTR)
                              Expanded(
                                flex: 11,
                                child: Center(
                                  child: SizedBox(
                                    width: 158,
                                    height: 158,
                                    child: CustomPaint(
                                      painter: _CalorieRingPainter(
                                        progress: pct,
                                        startColor: p.ringStart,
                                        endColor: p.ringEnd,
                                        trackColor: p.ringTrack,
                                        isDark: p.isDark,
                                      ),
                                      child: Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 14),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.local_fire_department_rounded,
                                                color: p.flameIcon,
                                                size: 20,
                                              ),
                                              const SizedBox(height: 2),
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: LtrNumber(
                                                  consumed.round().toString(),
                                                  style: TextStyle(
                                                    fontSize: 34,
                                                    fontWeight: FontWeight.w800,
                                                    color: p.heading,
                                                    height: 1.05,
                                                    letterSpacing: -0.5,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                isAr ? 'سعرة حرارية' : 'Calories',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: p.body,
                                                ),
                                              ),
                                              const SizedBox(height: 1),
                                              Text(
                                                isAr
                                                    ? 'من ${target.round()}'
                                                    : 'of ${target.round()}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: p.muted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // 4. Today's Meals Section Header (tapping opens Date Wheel Picker)
                      PressableScale(
                        onTap: () => _pickDiaryDate(context, isAr),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mealsHeading,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: p.heading,
                                    ),
                                  ),
                                  if (!isToday) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 14,
                                      color: p.accent,
                                    ),
                                  ],
                                ],
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 22,
                                color: p.heading,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // 5. Meal Card(s)
                      ...meals.map((m) {
                        final title =
                            (isAr ? m['titleAr'] : (m['titleEn'] ?? m['titleAr'])).toString();
                        final kcal = (m['totalCalories'] ?? 0).toString();
                        final slot = (m['slot'] ?? 'lunch').toString().toLowerCase();
                        final assetImg = m['assetImage']?.toString();
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(bottom: 12),
                          child: PressableScale(
                            onTap: onOpenMealsTab ?? onOpenVision,
                            child: GlassCard(
                              borderRadius: 24,
                              blur: 20,
                              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
                              child: Row(
                                children: [
                                  // Circular meal-type icon badge
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: p.accentSoftBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _mealSlotIcon(slot, title),
                                      color: p.heading,
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w800,
                                            color: p.heading,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          isAr ? '$kcal سعرة حرارية' : '$kcal calories',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: p.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Rounded food thumbnail
                                  Container(
                                    width: 114,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      color: p.accentSoftBg,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: p.isDark ? 0.32 : 0.12,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(22),
                                      child: Image.asset(
                                        assetImg ?? 'assets/brand/meal_lunch.jpg',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Center(
                                          child: Icon(
                                            Icons.restaurant_rounded,
                                            color: p.heading,
                                            size: 28,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),

                      const SizedBox(height: 8),

                      // 6. Full-Width Deep Forest Emerald CTA Pill ("إضافة وجبة جديدة")
                      PressableScale(
                        onTap: onOpenVision,
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: AlignmentDirectional.centerStart,
                              end: AlignmentDirectional.centerEnd,
                              colors: [p.ctaStart, p.ctaMid, p.ctaEnd],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: p.ctaBorder,
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: MizanColors.forest.withValues(
                                  alpha: p.isDark ? 0.45 : 0.28,
                                ),
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(start: 8),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: p.ctaIconBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.camera_alt_rounded,
                                      color: p.ctaText,
                                      size: 21,
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 60),
                                child: Text(
                                  isAr ? 'إضافة وجبة جديدة' : 'Add New Meal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.ctaText,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _mealSlotIcon(String slot, String title) {
    final lower = '$slot $title'.toLowerCase();
    if (lower.contains('breakfast') || lower.contains('فطور') || lower.contains('إفطار')) {
      return Icons.wb_twilight_rounded;
    }
    if (lower.contains('dinner') || lower.contains('عشاء')) {
      return Icons.nights_stay_outlined;
    }
    if (lower.contains('snack') || lower.contains('خفيفة') || lower.contains('سناك')) {
      return Icons.eco_outlined;
    }
    return Icons.wb_sunny_outlined;
  }
}

class _MacroCompactRow extends StatelessWidget {
  const _MacroCompactRow({
    required this.label,
    required this.value,
    required this.target,
    required this.color,
    required this.badgeBg,
    required this.icon,
  });

  final String label;
  final double value;
  final double target;
  final Color color;
  final Color badgeBg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final pct = target > 0 ? (value / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: color),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.body,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1),
                  LtrNumber(
                    '${value.round()} g',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: p.heading,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 4,
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: p.divider,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
    required this.trackColor,
    required this.isDark,
  });

  final double progress;
  final Color startColor;
  final Color endColor;
  final Color trackColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 12.0;
    final radius = size.width / 2 - strokeWidth / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.005) return;

    final sweep = 2 * math.pi * progress.clamp(0.02, 1.0);

    // Subtle luminous glow behind active arc
    final glowPaint = Paint()
      ..color = startColor.withValues(alpha: isDark ? 0.28 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);

    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 1.5 * math.pi,
        colors: [startColor, endColor, startColor],
        stops: const [0.0, 0.55, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isDark != isDark ||
      oldDelegate.startColor != startColor;
}

class _SwooshUnderlinePainter extends CustomPainter {
  _SwooshUnderlinePainter({required this.color, required this.isRtl});

  final Color color;
  final bool isRtl;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (isRtl) {
      path.moveTo(size.width, size.height * 0.55);
      path.quadraticBezierTo(
        size.width * 0.45,
        0,
        0,
        size.height * 0.72,
      );
    } else {
      path.moveTo(0, size.height * 0.55);
      path.quadraticBezierTo(
        size.width * 0.55,
        0,
        size.width,
        size.height * 0.72,
      );
    }

    final paint = Paint()
      ..shader = LinearGradient(
        colors: isRtl
            ? [color.withValues(alpha: 0.08), color.withValues(alpha: 0.85)]
            : [color.withValues(alpha: 0.85), color.withValues(alpha: 0.08)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SwooshUnderlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isRtl != isRtl;
}
