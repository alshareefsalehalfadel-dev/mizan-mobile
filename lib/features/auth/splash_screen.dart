import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/auth/auth_screen.dart';
import 'package:mizan_mobile/features/onboarding/onboarding_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final isAr = appState.isArabic;
    final isDark = appState.isDarkMode;

    return Scaffold(
      backgroundColor: MizanColors.forest,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF082D21),
              MizanColors.forest,
              Color(0xFF07251B),
            ],
          ),
        ),
        child: SafeArea(
          child: MizanResponsiveBody(
            maxWidth: 460,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const MizanBrandLogo(
                        markHeight: 28,
                        showArabic: false,
                        forceDark: true,
                      ),
                      Row(
                        children: [
                          PressableScale(
                            onTap: appState.toggleThemeMode,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: MizanColors.softMint.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Icon(
                                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                color: MizanColors.softMint,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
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
                    ],
                  ),
                  const Spacer(),
                  // Uploaded Mizan App Icon Hero Badge
                  Container(
                    width: 144,
                    height: 144,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 36,
                          offset: const Offset(0, 16),
                        ),
                        BoxShadow(
                          color: MizanColors.softMint.withValues(alpha: 0.16),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(36),
                      child: Image.asset(
                        'assets/brand/mizan_app_icon.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const MizanBrandLogo(
                    markHeight: 38,
                    showWordmark: true,
                    showArabic: true,
                    forceDark: true,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    isAr ? 'توازن أفضل .. لحياة أصح' : 'Nutrition, in Balance.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: MizanColors.background,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'رفيقك الذكي للتغذية الصحية بتوازن ودقة'
                        : 'Your Personal AI Nutrition Companion',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: MizanColors.softMint,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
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
                        gradient: const LinearGradient(
                          colors: [MizanColors.ringEmerald, MizanColors.mizanGreen],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: MizanColors.softMint.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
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
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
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
                              builder: (_) => OnboardingScreen(appState: appState),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: MizanColors.softMint.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: MizanColors.softMint.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              isAr ? 'معاينة (18+)' : 'Preview (18+)',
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
        ),
      ),
    );
  }
}
