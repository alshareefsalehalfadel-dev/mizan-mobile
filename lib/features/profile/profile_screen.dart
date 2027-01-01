import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/services/app_update_service.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/cancel_subscription_sheet.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';
import 'package:mizan_mobile/core/widgets/update_available_sheet.dart';
import 'package:mizan_mobile/features/auth/splash_screen.dart';
import 'package:mizan_mobile/features/profile/subscribe_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _checkingUpdate = false;

  AppState get appState => widget.appState;

  Future<void> _manualCheckForUpdates() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    final isAr = appState.isArabic;
    try {
      final result = await AppUpdateService().checkForUpdate();
      if (!mounted) return;
      if (result != null && result.updateAvailable) {
        await showMizanUpdateSheet(
          context,
          result: result,
          isArabic: isAr,
        );
      } else {
        final info = await PackageInfo.fromPlatform();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: MizanColors.mizanGreen,
            content: Text(
              isAr
                  ? 'تطبيقك محدّث لآخر إصدار (v${info.version})'
                  : "You're on the latest version (v${info.version})",
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذّر التحقق من التحديثات حالياً'
                : 'Could not check for updates right now',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _openLogWeightSheet(BuildContext context) async {
    final isAr = appState.isArabic;
    final latestWeight = appState.weights.isNotEmpty
        ? (appState.weights.last['weightKg'] ?? 80).toString()
        : '80.0';
    final weightCtrl = TextEditingController(text: latestWeight);
    var selectedDate = DateTime.now();

    final result = await showDialog<({double weight, DateTime date})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: MizanColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            isAr ? 'تسجيل الوزن' : 'Log Weight',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: isAr ? 'الوزن (كغ)' : 'Weight (kg)',
                ),
              ),
              const SizedBox(height: 12),
              MizanPickerField(
                label: isAr ? 'تاريخ القياس' : 'Log Date',
                value: formatDisplayDate(
                  selectedDate,
                  isArabic: isAr,
                  showRelativeToday: true,
                ),
                icon: Icons.calendar_today_rounded,
                onTap: () async {
                  final picked = await showMizanDateWheelPicker(
                    ctx,
                    initialDate: selectedDate,
                    minDate: DateTime(2020, 1, 1),
                    maxDate: DateTime.now(),
                    title: isAr ? 'تاريخ تسجيل الوزن' : 'Weight Log Date',
                    isArabic: isAr,
                  );
                  if (picked != null) {
                    setDialogState(() => selectedDate = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: MizanColors.mizanGreen),
              onPressed: () {
                final val = double.tryParse(weightCtrl.text.trim());
                if (val == null || val < 25 || val > 350) return;
                Navigator.pop(ctx, (weight: val, date: selectedDate));
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    weightCtrl.dispose();

    if (result != null) {
      await appState.logWeightEntry(result.weight, result.date);
    }
  }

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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isAr ? 'تقدم الوزن (كغ)' : 'Weight Trend (kg)',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        PressableScale(
                          onTap: () => _openLogWeightSheet(context),
                          child: Container(
                            padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: MizanColors.softMint.withValues(alpha: 0.38),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.add_rounded, size: 15, color: MizanColors.forest),
                                const SizedBox(width: 4),
                                Text(
                                  isAr ? 'تسجيل وزن' : 'Log Weight',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: MizanColors.forest,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
              if (appState.hasActiveSubscription) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final cancelled = await showMizanCancelSubscriptionSheet(
                        context,
                        isArabic: isAr,
                        planName: appState.subscription?['planId']?.toString(),
                        expiresAt: appState.subscriptionExpiresAt,
                        onConfirmCancel: () async {
                          await appState.cancelActiveSubscription();
                        },
                      );
                      if (cancelled && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: MizanColors.mizanGreen,
                            content: Text(
                              isAr ? 'تم إلغاء الاشتراك بنجاح.' : 'Subscription cancelled.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel_outlined, color: MizanColors.danger, size: 18),
                    label: Text(
                      isAr ? 'إلغاء الاشتراك' : 'Unsubscribe',
                      style: const TextStyle(
                        color: MizanColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: MizanColors.danger.withValues(alpha: 0.55)),
                      padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                  ),
                ),
              ],
              if (MizanConfig.enableExternalSyriaPayments) ...[
                const SizedBox(height: 12),
                PressableScale(
                  onTap: _checkingUpdate ? null : _manualCheckForUpdates,
                  child: GlassCard(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: MizanColors.softMint.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.system_update_rounded,
                            color: MizanColors.forest,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? 'التحقق من التحديثات' : 'Check for Updates',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: MizanColors.heading,
                                ),
                              ),
                              Text(
                                isAr
                                    ? 'تثبيت آخر إصدار مباشرة بدون فقدان البيانات'
                                    : 'Install latest release in-place safely',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: MizanColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _checkingUpdate
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: MizanColors.mizanGreen,
                                ),
                              )
                            : const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: MizanColors.muted,
                                size: 15,
                              ),
                      ],
                    ),
                  ),
                ),
              ],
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
