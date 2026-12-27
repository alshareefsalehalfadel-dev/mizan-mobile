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

  @override
  Widget build(BuildContext context) {
    final isAr = widget.appState.isArabic;
    final pages = [
      HomeScreen(appState: widget.appState, onOpenVision: _goToFoodVision),
      FoodScreen(
        appState: widget.appState,
        autoOpenVision: _openVisionOnFood,
        onVisionOpened: () => _openVisionOnFood = false,
      ),
      CoachScreen(appState: widget.appState),
      DiscoverScreen(appState: widget.appState),
      ProfileScreen(appState: widget.appState),
    ];

    final tabs = [
      (icon: Icons.home_rounded, label: isAr ? 'الرئيسية' : 'Home'),
      (icon: Icons.restaurant_rounded, label: isAr ? 'الطعام' : 'Food'),
      (icon: Icons.auto_awesome_rounded, label: isAr ? 'المدرب' : 'Coach'),
      (icon: Icons.explore_rounded, label: isAr ? 'اكتشف' : 'Discover'),
      (icon: Icons.person_rounded, label: isAr ? 'حسابي' : 'Profile'),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 12),
          child: GlassCard(
            borderRadius: 999,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (i) {
                final active = _index == i;
                final tab = tabs[i];
                return Expanded(
                  child: PressableScale(
                    onTap: () => setState(() => _index = i),
                    child: AnimatedContainer(
                      duration: MizanMotion.fastDuration,
                      curve: MizanMotion.easeOut,
                      padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? MizanColors.softMint.withValues(alpha: 0.45)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tab.icon,
                            size: 22,
                            color: active ? MizanColors.forest : MizanColors.muted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tab.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              color: active ? MizanColors.forest : MizanColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
