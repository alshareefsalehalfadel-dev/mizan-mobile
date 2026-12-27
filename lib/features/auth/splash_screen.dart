import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/auth/auth_screen.dart';
import 'package:mizan_mobile/features/onboarding/onboarding_screen.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final isAr = appState.isArabic;
    return Scaffold(
      backgroundColor: MizanColors.forest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset(
                    'assets/brand/Milan logo.png',
                    height: 44,
                    fit: BoxFit.contain,
                  ),
                  PressableScale(
                    onTap: appState.toggleLocale,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: MizanColors.softMint.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        isAr ? 'EN' : 'عربي',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    color: MizanColors.background,
                    padding: const EdgeInsetsDirectional.all(8),
                    child: Image.asset(
                      'assets/brand/Milan visual identity_.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isAr ? 'توازن أفضل .. لحياة أصح' : 'Better balance, healthier life',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'رفيقك الذكي للتغذية الصحية'
                    : 'Your Personal AI Nutrition Companion',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: MizanColors.softMint,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              PressableScale(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OnboardingScreen(appState: appState),
                  ),
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: MizanColors.mizanGreen,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: MizanColors.softMint.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    isAr ? 'ابدأ الآن' : 'Get Started',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: PressableScale(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AuthScreen(appState: appState),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isAr ? 'تسجيل الدخول' : 'Sign In',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PressableScale(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AppShell(appState: appState),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: MizanColors.softMint.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isAr ? 'معاينة التطبيق' : 'Preview App',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: MizanColors.softMint,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
