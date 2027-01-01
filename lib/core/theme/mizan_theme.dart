import 'dart:ui';
import 'package:flutter/material.dart';

class MizanColors {
  static const Color forest = Color(0xFF0B3D2E);
  static const Color mizanGreen = Color(0xFF006B50);
  static const Color softMint = Color(0xFFA8D8C1);
  static const Color background = Color(0xFFF5F7F4);
  static const Color card = Color(0xFFFFFFFF);
  static const Color heading = Color(0xFF202522);
  static const Color text = Color(0xFF1F1F1F);
  static const Color muted = Color(0xFF5D6A64);
  static const Color protein = Color(0xFF5796C8);
  static const Color carbs = Color(0xFFE8A44A);
  static const Color fat = Color(0xFF9A83C7);
  static const Color warning = Color(0xFFB77019);
  static const Color danger = Color(0xFFC23A3A);
}

class MizanMotion {
  static const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);
  static const Curve easeDrawer = Cubic(0.32, 0.72, 0.0, 1.0);
  static const Duration pressDuration = Duration(milliseconds: 150);
  static const Duration fastDuration = Duration(milliseconds: 220);
}

ThemeData buildMizanTheme(Locale locale) {
  final isArabic = locale.languageCode == 'ar';
  final fontFamily = isArabic ? 'Tajawal' : 'Satoshi';

  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: MizanColors.background,
    colorScheme: const ColorScheme.light(
      primary: MizanColors.mizanGreen,
      onPrimary: Colors.white,
      secondary: MizanColors.softMint,
      onSecondary: MizanColors.forest,
      surface: MizanColors.card,
      onSurface: MizanColors.text,
      error: MizanColors.danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: MizanColors.heading,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.85),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: MizanColors.forest.withValues(alpha: 0.12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: MizanColors.forest.withValues(alpha: 0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MizanColors.mizanGreen, width: 1.5),
      ),
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
    ),
  );
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(16),
    this.borderRadius = 24,
    this.dark = false,
    this.blur = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool dark;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final bg = dark
        ? const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [
              Color(0xF00B3D2E),
              Color(0xE0006B50),
            ],
          )
        : LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [
              Colors.white.withValues(alpha: 0.84),
              Colors.white.withValues(alpha: 0.68),
            ],
          );

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: bg,
            borderRadius: radius,
            border: Border.all(
              color: dark
                  ? MizanColors.softMint.withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.72),
            ),
            boxShadow: [
              BoxShadow(
                color: MizanColors.forest.withValues(alpha: dark ? 0.22 : 0.06),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleDown = 0.97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && !reduce) ? widget.scaleDown : 1.0,
        duration: reduce ? Duration.zero : MizanMotion.pressDuration,
        curve: MizanMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

class LtrNumber extends StatelessWidget {
  const LtrNumber(
    this.text, {
    super.key,
    this.style,
  });

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        text,
        style: (style ?? const TextStyle()).copyWith(
          fontFamily: 'Satoshi',
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
