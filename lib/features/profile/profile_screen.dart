import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/auth/splash_screen.dart';
import 'package:mizan_mobile/features/profile/subscribe_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isAr = appState.isArabic;
        final spots = <FlSpot>[];
        for (var i = 0; i < appState.weights.length; i++) {
          final w = (appState.weights[i]['weightKg'] ?? 80).toDouble();
          spots.add(FlSpot(i.toDouble(), w));
        }

        return Scaffold(
          appBar: AppBar(title: Text(isAr ? 'حسابي والتقدم' : 'Profile & Progress')),
          body: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 118),
            children: [
              GlassCard(
                padding: const EdgeInsetsDirectional.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: MizanColors.softMint.withValues(alpha: 0.45),
                      child: const Icon(Icons.person_rounded, color: MizanColors.forest, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (appState.user?['fullName'] ?? (isAr ? 'زائر معاينة' : 'Preview User')).toString(),
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            (appState.user?['email'] ?? 'mizan.sy').toString(),
                            style: const TextStyle(fontSize: 13, color: MizanColors.muted),
                          ),
                        ],
                      ),
                    ),
                    PressableScale(
                      onTap: appState.toggleLocale,
                      child: Chip(label: Text(isAr ? 'EN' : 'عربي')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                padding: const EdgeInsetsDirectional.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'تقدم الوزن (كغ)' : 'Weight Trend (kg)',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 180,
                      child: LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots.isEmpty ? [const FlSpot(0, 80)] : spots,
                              isCurved: true,
                              color: MizanColors.mizanGreen,
                              barWidth: 3.5,
                              belowBarData: BarAreaData(
                                show: true,
                                color: MizanColors.softMint.withValues(alpha: 0.35),
                              ),
                              dotData: const FlDotData(show: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              PressableScale(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SubscribeScreen(appState: appState)),
                ),
                child: GlassCard(
                  dark: true,
                  padding: const EdgeInsetsDirectional.all(18),
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium_rounded, color: MizanColors.softMint, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'الاشتراك وكود التفعيل' : 'Subscription & Gift Card',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            Text(
                              isAr ? 'سوريا \$5.99/شهرياً • دولي \$9.99/شهرياً' : 'Syria \$5.99/mo • Intl \$9.99/mo',
                              style: const TextStyle(color: MizanColors.softMint, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (appState.isAuthenticated) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    await appState.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => SplashScreen(appState: appState)),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(isAr ? 'تسجيل الخروج' : 'Sign Out'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(isAr ? 'حذف الحساب نهائياً؟' : 'Delete Account Permanently?'),
                        content: Text(
                          isAr
                              ? 'سيتم مسح جميع وجباتك وبياناتك نهائياً من قاعدة البيانات.'
                              : 'All your meals and personal records will be permanently purged.',
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isAr ? 'إلغاء' : 'Cancel')),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: MizanColors.danger),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(isAr ? 'حذف نهائياً' : 'Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await appState.api.deleteAccount();
                      await appState.signOut();
                    }
                  },
                  icon: const Icon(Icons.delete_forever_rounded, color: MizanColors.danger),
                  label: Text(
                    isAr ? 'حذف الحساب نهائياً' : 'Delete Account Permanently',
                    style: const TextStyle(color: MizanColors.danger),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
