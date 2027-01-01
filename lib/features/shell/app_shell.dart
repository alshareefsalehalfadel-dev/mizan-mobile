import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/services/app_update_service.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/update_available_sheet.dart';
import 'package:mizan_mobile/features/coach/coach_screen.dart';
import 'package:mizan_mobile/features/discover/discover_screen.dart';
import 'package:mizan_mobile/features/food/food_screen.dart';
import 'package:mizan_mobile/features/home/home_screen.dart';
import 'package:mizan_mobile/features/profile/profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.appState});

  final AppState appState;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _openVisionOnFood = false;
  int _plansSubIndex = 0; // 0 = AI Coach, 1 = Discover Products & Barcode

  @override
  void initState() {
    super.initState();
    if (MizanConfig.enableExternalSyriaPayments) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdateSilently());
    }
  }

  Future<void> _checkForUpdateSilently() async {
    try {
      final result = await AppUpdateService().checkForUpdate();
      if (result != null && result.updateAvailable && mounted) {
        await showMizanUpdateSheet(
          context,
          result: result,
          isArabic: widget.appState.isArabic,
        );
      }
    } catch (_) {
      // Silent on network/offline errors during startup
    }
  }

  void _goToFoodVision() {
    setState(() {
      _openVisionOnFood = true;
      _index = 1;
    });
  }

  void _goToStatsTab() {
    setState(() {
      _index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final isAr = widget.appState.isArabic;

    final pages = [
      HomeScreen(
        appState: widget.appState,
        onOpenVision: _goToFoodVision,
        onOpenMealsTab: _goToStatsTab,
      ),
      FoodScreen(
        appState: widget.appState,
        autoOpenVision: _openVisionOnFood,
        onVisionOpened: () => _openVisionOnFood = false,
      ),
      _PlansHubScreen(
        appState: widget.appState,
        subIndex: _plansSubIndex,
        onSubIndexChanged: (i) => setState(() => _plansSubIndex = i),
      ),
      ProfileScreen(appState: widget.appState),
    ];

    final tabs = [
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: isAr ? 'الرئيسية' : 'Home',
      ),
      (
        icon: Icons.insert_chart_outlined_rounded,
        activeIcon: Icons.bar_chart_rounded,
        label: isAr ? 'إحصائياتي' : 'Stats',
      ),
      (
        icon: Icons.star_outline_rounded,
        activeIcon: Icons.star_rounded,
        label: isAr ? 'خططي' : 'Plans',
      ),
      (
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: isAr ? 'حسابي' : 'Account',
      ),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: p.bgTop,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 12),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: p.glassShadow,
                      blurRadius: 28,
                      spreadRadius: -2,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [p.navGlassTop, p.navGlassBottom],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: p.glassBorder,
                          width: 1.1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(tabs.length, (i) {
                          final active = _index == i;
                          final tab = tabs[i];
                          return Expanded(
                            child: PressableScale(
                              onTap: () => setState(() => _index = i),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: MizanMotion.fastDuration,
                                    curve: MizanMotion.easeOut,
                                    width: 56,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? p.navActivePill
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: active
                                          ? [
                                              BoxShadow(
                                                color: p.isDark
                                                    ? MizanColors.softMint.withValues(alpha: 0.14)
                                                    : Colors.white.withValues(alpha: 0.85),
                                                blurRadius: 12,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Icon(
                                      active ? tab.activeIcon : tab.icon,
                                      size: 22,
                                      color: active
                                          ? p.navActiveFg
                                          : p.navInactiveFg,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    tab.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: active
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: active
                                          ? p.navActiveFg
                                          : p.navInactiveFg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hosts CoachScreen and DiscoverScreen inside the "خططي / Plans" tab so every
/// feature remains one tap away while preserving the 4-tab bottom navigation dock.
class _PlansHubScreen extends StatelessWidget {
  const _PlansHubScreen({
    required this.appState,
    required this.subIndex,
    required this.onSubIndexChanged,
  });

  final AppState appState;
  final int subIndex;
  final ValueChanged<int> onSubIndexChanged;

  @override
  Widget build(BuildContext context) {
    final isAr = appState.isArabic;

    return MizanAmbientBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MizanResponsiveBody(
              maxWidth: 520,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 6),
                child: GlassCard(
                  borderRadius: 999,
                  padding: const EdgeInsetsDirectional.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HubPill(
                          label: isAr ? 'المدرب الذكي' : 'AI Coach',
                          icon: Icons.auto_awesome_rounded,
                          active: subIndex == 0,
                          onTap: () => onSubIndexChanged(0),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _HubPill(
                          label: isAr ? 'اكتشف المنتجات' : 'Discover Products',
                          icon: Icons.qr_code_scanner_rounded,
                          active: subIndex == 1,
                          onTap: () => onSubIndexChanged(1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: subIndex,
                children: [
                  CoachScreen(appState: appState, embedded: true),
                  DiscoverScreen(appState: appState, embedded: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubPill extends StatelessWidget {
  const _HubPill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MizanMotion.fastDuration,
        curve: MizanMotion.easeOut,
        padding: const EdgeInsetsDirectional.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: active
              ? (p.isDark ? MizanColors.mizanGreen : MizanColors.forest)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : p.muted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : p.heading,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
