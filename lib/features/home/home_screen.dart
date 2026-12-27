import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.appState,
    required this.onOpenVision,
  });

  final AppState appState;
  final VoidCallback onOpenVision;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isAr = appState.isArabic;
        final userName = (appState.user?['fullName'] ?? (isAr ? 'أحمد' : 'Ahmed')).toString();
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
                  'titleAr': 'الإفطار - شوفان بالموز والتوت',
                  'titleEn': 'Breakfast - Oats & Berries',
                  'totalCalories': 420,
                  'verificationStatus': 'verified',
                },
                {
                  'titleAr': 'الغداء - صدر دجاج مع أرز وخضار',
                  'titleEn': 'Lunch - Chicken, Rice & Veggies',
                  'totalCalories': 612,
                  'verificationStatus': 'ai_estimate',
                },
                {
                  'titleAr': 'وجبة خفيفة - حمص وزيتون ومكسرات',
                  'titleEn': 'Snack - Hummus, Olives & Nuts',
                  'totalCalories': 213,
                  'verificationStatus': 'verified',
                },
              ];

        return Scaffold(
          floatingActionButton: Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 76),
            child: PressableScale(
              onTap: onOpenVision,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: MizanColors.forest,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: MizanColors.forest.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 26),
              ),
            ),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: MizanColors.mizanGreen,
              onRefresh: appState.refreshDashboard,
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 118),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Image.asset('assets/brand/Milan logo.png', height: 38, fit: BoxFit.contain),
                      Row(
                        children: [
                          PressableScale(
                            onTap: appState.toggleLocale,
                            child: GlassCard(
                              borderRadius: 999,
                              padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 7),
                              child: Text(
                                isAr ? 'EN' : 'عربي',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.notifications_none_rounded, color: MizanColors.forest),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    isAr ? 'صباح الخير، $userName' : 'Good morning, $userName',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: MizanColors.heading,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 86,
                    height: 3.5,
                    decoration: BoxDecoration(
                      color: MizanColors.softMint,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr ? 'خلينا نكمل رحلتك نحو التوازن' : "Let's continue your journey to balance",
                    style: const TextStyle(color: MizanColors.muted, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: PressableScale(
                      onTap: () async {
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
                      },
                      child: GlassCard(
                        borderRadius: 999,
                        padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today_rounded, size: 15, color: MizanColors.mizanGreen),
                            const SizedBox(width: 8),
                            Text(
                              formatDisplayDate(
                                appState.selectedDate,
                                isArabic: isAr,
                                showRelativeToday: true,
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: MizanColors.forest,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: MizanColors.forest),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassCard(
                    padding: const EdgeInsetsDirectional.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? 'السعرات اليوم' : 'Calories Today',
                                style: const TextStyle(color: MizanColors.muted, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  LtrNumber(
                                    consumed.round().toString(),
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w800,
                                      color: MizanColors.heading,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text('kcal', style: TextStyle(color: MizanColors.muted)),
                                ],
                              ),
                              Text(
                                isAr
                                    ? 'من أصل ${target.round()} • متبقي ${math.max(0, (target - consumed).round())}'
                                    : 'of ${target.round()} • ${math.max(0, (target - consumed).round())} left',
                                style: const TextStyle(fontSize: 12, color: MizanColors.mizanGreen, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 8,
                                  backgroundColor: MizanColors.softMint.withValues(alpha: 0.35),
                                  color: MizanColors.mizanGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 96,
                          height: 96,
                          child: CustomPaint(
                            painter: _FlameRingPainter(progress: pct),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_fire_department_rounded,
                                      color: MizanColors.mizanGreen, size: 22),
                                  LtrNumber(
                                    '${(pct * 100).round()}%',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: MizanColors.forest,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _MacroTile(
                        label: isAr ? 'البروتين' : 'Protein',
                        value: protein,
                        target: appState.targetProteinG,
                        color: MizanColors.protein,
                        icon: Icons.fitness_center_rounded,
                      ),
                      const SizedBox(width: 10),
                      _MacroTile(
                        label: isAr ? 'الكربوهيدرات' : 'Carbs',
                        value: carbs,
                        target: appState.targetCarbsG,
                        color: MizanColors.carbs,
                        icon: Icons.grain_rounded,
                      ),
                      const SizedBox(width: 10),
                      _MacroTile(
                        label: isAr ? 'الدهون' : 'Fat',
                        value: fat,
                        target: appState.targetFatG,
                        color: MizanColors.fat,
                        icon: Icons.water_drop_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PressableScale(
                    onTap: onOpenVision,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        color: MizanColors.mizanGreen,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: MizanColors.mizanGreen.withValues(alpha: 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            isAr ? 'إضافة وجبة جديدة بالصور' : 'Add New Meal with AI Vision',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Builder(
                    builder: (_) {
                      final now = DateTime.now();
                      final isToday = appState.selectedDate.year == now.year &&
                          appState.selectedDate.month == now.month &&
                          appState.selectedDate.day == now.day;
                      final heading = isToday
                          ? (isAr ? 'وجبات اليوم' : "Today's Meals")
                          : (isAr
                              ? 'وجبات ${formatDisplayDate(appState.selectedDate, isArabic: true)}'
                              : 'Meals • ${formatDisplayDate(appState.selectedDate, isArabic: false)}');
                      return Text(
                        heading,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  ...meals.map((m) {
                    final verified = m['verificationStatus'] != 'ai_estimate';
                    final title = (isAr ? m['titleAr'] : m['titleEn'] ?? m['titleAr']).toString();
                    final kcal = (m['totalCalories'] ?? 0).toString();
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 10),
                      child: GlassCard(
                        borderRadius: 20,
                        padding: const EdgeInsetsDirectional.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: MizanColors.softMint.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.restaurant_menu_rounded, color: MizanColors.forest),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: (verified ? MizanColors.mizanGreen : MizanColors.carbs)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      verified
                                          ? (isAr ? 'معتمد' : 'Verified')
                                          : (isAr ? 'تقدير ذكي' : 'AI Estimate'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: verified ? MizanColors.mizanGreen : MizanColors.carbs,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            LtrNumber(
                              '$kcal kcal',
                              style: const TextStyle(fontWeight: FontWeight.w800, color: MizanColors.forest),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MacroTile extends StatelessWidget {
  const _MacroTile({
    required this.label,
    required this.value,
    required this.target,
    required this.color,
    required this.icon,
  });

  final String label;
  final double value;
  final double target;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final pct = target > 0 ? (value / target).clamp(0.0, 1.0) : 0.0;
    return Expanded(
      child: GlassCard(
        borderRadius: 20,
        padding: const EdgeInsetsDirectional.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 16, color: color),
                LtrNumber(
                  '${(pct * 100).round()}%',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, color: MizanColors.muted)),
            LtrNumber(
              '${value.round()} g',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: MizanColors.heading),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: color.withValues(alpha: 0.16),
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlameRingPainter extends CustomPainter {
  _FlameRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 7;
    final bgPaint = Paint()
      ..color = MizanColors.softMint.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..shader = const SweepGradient(
        colors: [MizanColors.forest, MizanColors.mizanGreen, MizanColors.softMint],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FlameRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
