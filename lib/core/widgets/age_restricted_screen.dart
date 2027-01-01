import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

class MizanAgeRestrictedView extends StatelessWidget {
  const MizanAgeRestrictedView({
    super.key,
    required this.isArabic,
    this.onCloseApp,
  });

  final bool isArabic;
  final VoidCallback? onCloseApp;

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MizanAmbientBackground(
        child: SafeArea(
          child: Center(
            child: MizanResponsiveBody(
              maxWidth: 460,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: GlassCard(
                  padding: const EdgeInsetsDirectional.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: p.accentSoftBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.accent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Icon(
                            Icons.shield_outlined,
                            color: p.heading,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        isArabic
                            ? 'مخصص للبالغين فقط (18+)'
                            : 'Strictly for Adults (18+)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: p.heading,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isArabic
                            ? 'تطبيق ميزان مخصص للبالغين بعمر 18 سنة أو أكثر فقط حمايةً لسلامة وخصوصية القاصرين. لم يتم حفظ أي بيانات شخصية.'
                            : 'MIZAN is strictly for adults aged 18 and older to protect minors. Zero personal data has been saved.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: p.muted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PressableScale(
                        onTap: () {
                          if (onCloseApp != null) {
                            onCloseApp!();
                          } else {
                            SystemNavigator.pop();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(vertical: 15),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [p.ctaStart, p.ctaEnd]),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isArabic ? 'إغلاق التطبيق' : 'Close App',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
    );
  }
}
