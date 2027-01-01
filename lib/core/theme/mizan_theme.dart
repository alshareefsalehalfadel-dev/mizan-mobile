import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class MizanColors {
  static const Color forest = Color(0xFF0B3D2E);
  static const Color mizanGreen = Color(0xFF006B50);
  static const Color ringEmerald = Color(0xFF1A9670);
  static const Color ringMint = Color(0xFF2CB589);
  static const Color softMint = Color(0xFFA8D8C1);
  static const Color background = Color(0xFFF5F7F4);
  static const Color card = Color(0xFFFFFFFF);
  static const Color heading = Color(0xFF0B3D2E);
  static const Color text = Color(0xFF1F1F1F);
  static const Color muted = Color(0xFF566B63);
  static const Color protein = Color(0xFF28B5E8);
  static const Color carbs = Color(0xFFF3A233);
  static const Color fat = Color(0xFF8C6CC7);
  static const Color warning = Color(0xFFB77019);
  static const Color danger = Color(0xFFC23A3A);

  // Dark identity palette derived from Mizan Visual Identity (#0B3D2E, #006B50, #A8D8C1, #F5F7F4)
  static const Color darkCanvasTop = Color(0xFF061B14);
  static const Color darkCanvasMid = Color(0xFF0B2D22);
  static const Color darkCanvasBottom = Color(0xFF082119);
  static const Color darkSurface = Color(0xFF103428);
  static const Color darkSurfaceElevated = Color(0xFF154032);
  static const Color darkMuted = Color(0xFF9AB8AC);
}

@immutable
class MizanPalette extends ThemeExtension<MizanPalette> {
  const MizanPalette({
    required this.isDark,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.leafDark,
    required this.leafMid,
    required this.leafLight,
    required this.leafLine,
    required this.glassTop,
    required this.glassBottom,
    required this.glassBorder,
    required this.glassShadow,
    required this.surfaceElevated,
    required this.inputFill,
    required this.heading,
    required this.body,
    required this.muted,
    required this.accent,
    required this.accentSoftBg,
    required this.ringStart,
    required this.ringEnd,
    required this.ringTrack,
    required this.flameIcon,
    required this.protein,
    required this.proteinBg,
    required this.carbs,
    required this.carbsBg,
    required this.fat,
    required this.fatBg,
    required this.ctaStart,
    required this.ctaMid,
    required this.ctaEnd,
    required this.ctaText,
    required this.ctaIconBg,
    required this.ctaBorder,
    required this.navGlassTop,
    required this.navGlassBottom,
    required this.navActivePill,
    required this.navActiveFg,
    required this.navInactiveFg,
    required this.divider,
  });

  final bool isDark;
  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color leafDark;
  final Color leafMid;
  final Color leafLight;
  final Color leafLine;
  final Color glassTop;
  final Color glassBottom;
  final Color glassBorder;
  final Color glassShadow;
  final Color surfaceElevated;
  final Color inputFill;
  final Color heading;
  final Color body;
  final Color muted;
  final Color accent;
  final Color accentSoftBg;
  final Color ringStart;
  final Color ringEnd;
  final Color ringTrack;
  final Color flameIcon;
  final Color protein;
  final Color proteinBg;
  final Color carbs;
  final Color carbsBg;
  final Color fat;
  final Color fatBg;
  final Color ctaStart;
  final Color ctaMid;
  final Color ctaEnd;
  final Color ctaText;
  final Color ctaIconBg;
  final Color ctaBorder;
  final Color navGlassTop;
  final Color navGlassBottom;
  final Color navActivePill;
  final Color navActiveFg;
  final Color navInactiveFg;
  final Color divider;

  static const MizanPalette light = MizanPalette(
    isDark: false,
    bgTop: Color(0xFFF3F7F4),
    bgMid: Color(0xFFE7F2EC),
    bgBottom: Color(0xFFD5E9DF),
    leafDark: Color(0xFF1F6F54),
    leafMid: Color(0xFF72B59A),
    leafLight: Color(0xFFA8D8C1),
    leafLine: Color(0xFF006B50),
    glassTop: Color(0xC2FFFFFF),
    glassBottom: Color(0x99EFF6F2),
    glassBorder: Color(0xD9FFFFFF),
    glassShadow: Color(0x140B3D2E),
    surfaceElevated: Color(0xFFF7FAF8),
    inputFill: Color(0xDBFFFFFF),
    heading: Color(0xFF0B3D2E),
    body: Color(0xFF1F1F1F),
    muted: Color(0xFF566B63),
    accent: Color(0xFF006B50),
    accentSoftBg: Color(0x47A8D8C1),
    ringStart: Color(0xFF28AA81),
    ringEnd: Color(0xFF0F7F5E),
    ringTrack: Color(0x45A8D8C1),
    flameIcon: Color(0xFF6BA690),
    protein: Color(0xFF28B5E8),
    proteinBg: Color(0xFFE2F4FC),
    carbs: Color(0xFFF2A435),
    carbsBg: Color(0xFFFCF1DF),
    fat: Color(0xFF8C6BC7),
    fatBg: Color(0xFFEFEAF8),
    ctaStart: Color(0xFF1F5A45),
    ctaMid: Color(0xFF174A38),
    ctaEnd: Color(0xFF23634D),
    ctaText: Color(0xFFF5F7F4),
    ctaIconBg: Color(0x66082C20),
    ctaBorder: Color(0x4DA8D8C1),
    navGlassTop: Color(0xC7F7FBF9),
    navGlassBottom: Color(0xA6E6F2EC),
    navActivePill: Color(0xF5FFFFFF),
    navActiveFg: Color(0xFF0B3D2E),
    navInactiveFg: Color(0xFF475E55),
    divider: Color(0x160B3D2E),
  );

  static const MizanPalette dark = MizanPalette(
    isDark: true,
    bgTop: Color(0xFF061B14),
    bgMid: Color(0xFF0B2E22),
    bgBottom: Color(0xFF082018),
    leafDark: Color(0xFF006B50),
    leafMid: Color(0xFF125A43),
    leafLight: Color(0xFF247A5D),
    leafLine: Color(0xFFA8D8C1),
    glassTop: Color(0xB8143F31),
    glassBottom: Color(0x9E0D2D22),
    glassBorder: Color(0x2EA8D8C1),
    glassShadow: Color(0x52000000),
    surfaceElevated: Color(0xFF103528),
    inputFill: Color(0xB812382B),
    heading: Color(0xFFF5F7F4),
    body: Color(0xFFE8EFEA),
    muted: Color(0xFF9AB8AC),
    accent: Color(0xFFA8D8C1),
    accentSoftBg: Color(0x2AA8D8C1),
    ringStart: Color(0xFF46D3A3),
    ringEnd: Color(0xFF008F6A),
    ringTrack: Color(0x26A8D8C1),
    flameIcon: Color(0xFFA8D8C1),
    protein: Color(0xFF4FD1FF),
    proteinBg: Color(0x294FD1FF),
    carbs: Color(0xFFFFB94D),
    carbsBg: Color(0x29FFB94D),
    fat: Color(0xFFB394EE),
    fatBg: Color(0x29B394EE),
    ctaStart: Color(0xFF007B5B),
    ctaMid: Color(0xFF006B50),
    ctaEnd: Color(0xFF0A5741),
    ctaText: Color(0xFFF5F7F4),
    ctaIconBg: Color(0x59061D15),
    ctaBorder: Color(0x52A8D8C1),
    navGlassTop: Color(0xCC133A2D),
    navGlassBottom: Color(0xB80C2B20),
    navActivePill: Color(0x2EA8D8C1),
    navActiveFg: Color(0xFFF5F7F4),
    navInactiveFg: Color(0xFF8AA89C),
    divider: Color(0x24A8D8C1),
  );

  static MizanPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<MizanPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  MizanPalette copyWith({bool? isDark}) => this;

  @override
  MizanPalette lerp(ThemeExtension<MizanPalette>? other, double t) {
    if (other is! MizanPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension MizanThemeContext on BuildContext {
  MizanPalette get mizan => MizanPalette.of(this);
}

class MizanMotion {
  static const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);
  static const Curve easeDrawer = Cubic(0.32, 0.72, 0.0, 1.0);
  static const Duration pressDuration = Duration(milliseconds: 140);
  static const Duration fastDuration = Duration(milliseconds: 220);
  static const Duration mediumDuration = Duration(milliseconds: 340);
}

ThemeData buildMizanTheme(Locale locale) {
  return _buildThemeForPalette(locale, MizanPalette.light);
}

ThemeData buildMizanDarkTheme(Locale locale) {
  return _buildThemeForPalette(locale, MizanPalette.dark);
}

ThemeData _buildThemeForPalette(Locale locale, MizanPalette p) {
  final isArabic = locale.languageCode == 'ar';
  final fontFamily = isArabic ? 'Tajawal' : 'Satoshi';
  final isDark = p.isDark;

  final colorScheme = isDark
      ? ColorScheme.dark(
          primary: MizanColors.softMint,
          onPrimary: MizanColors.forest,
          secondary: MizanColors.mizanGreen,
          onSecondary: MizanColors.background,
          surface: p.surfaceElevated,
          onSurface: p.body,
          error: const Color(0xFFFF6B6B),
        )
      : const ColorScheme.light(
          primary: MizanColors.mizanGreen,
          onPrimary: Colors.white,
          secondary: MizanColors.softMint,
          onSecondary: MizanColors.forest,
          surface: MizanColors.card,
          onSurface: MizanColors.text,
          error: MizanColors.danger,
        );

  return ThemeData(
    useMaterial3: true,
    brightness: isDark ? Brightness.dark : Brightness.light,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: p.bgTop,
    colorScheme: colorScheme,
    extensions: [p],
    textTheme: ThemeData(brightness: isDark ? Brightness.dark : Brightness.light)
        .textTheme
        .apply(
          fontFamily: fontFamily,
          bodyColor: p.body,
          displayColor: p.heading,
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: p.heading,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: p.heading,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surfaceElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: p.heading,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.accentSoftBg,
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        color: p.heading,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      side: BorderSide(color: p.glassBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? MizanColors.mizanGreen : MizanColors.forest;
          }
          return p.inputFill;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return p.heading;
        }),
        side: WidgetStatePropertyAll(BorderSide(color: p.divider)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.heading,
        side: BorderSide(color: p.divider),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsetsDirectional.symmetric(vertical: 13, horizontal: 18),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.inputFill,
      hintStyle: TextStyle(color: p.muted),
      labelStyle: TextStyle(color: p.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: p.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: p.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: isDark ? MizanColors.softMint : MizanColors.mizanGreen,
          width: 1.5,
        ),
      ),
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
    ),
  );
}

/// Atmospheric botanical backdrop matching the Mizan visual identity in both Light & Dark themes.
class MizanAmbientBackground extends StatelessWidget {
  const MizanAmbientBackground({
    super.key,
    required this.child,
    this.showBotanicalLeaves = true,
  });

  final Widget child;
  final bool showBotanicalLeaves;

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.52, 1.0],
          colors: [p.bgTop, p.bgMid, p.bgBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showBotanicalLeaves)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BotanicalBackdropPainter(palette: p),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _BotanicalBackdropPainter extends CustomPainter {
  _BotanicalBackdropPainter({required this.palette});

  final MizanPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft top-left misty radial orb (matches top-left atmospheric glow in screenshot)
    final topOrb = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.78, -0.78),
        radius: 0.95,
        colors: [
          palette.leafLight.withValues(alpha: palette.isDark ? 0.16 : 0.42),
          palette.leafMid.withValues(alpha: palette.isDark ? 0.08 : 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), topOrb);

    // 2. Sweeping large organic leaf silhouette in top-left (like the target screenshot!)
    canvas.save();
    final outerLeafPath = Path()
      ..moveTo(-w * 0.16, h * 0.22)
      ..cubicTo(
        w * 0.18,
        h * 0.14,
        w * 0.46,
        h * 0.13,
        w * 0.42,
        h * 0.22,
      )
      ..cubicTo(
        w * 0.36,
        h * 0.30,
        w * 0.10,
        h * 0.37,
        -w * 0.14,
        h * 0.36,
      )
      ..close();

    final outerLeafPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.leafMid.withValues(alpha: palette.isDark ? 0.22 : 0.42),
          palette.leafLight.withValues(alpha: palette.isDark ? 0.10 : 0.24),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.10, w * 0.55, h * 0.30))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(outerLeafPath, outerLeafPaint);

    // Darker foreground layered leaf overlapping top-left corner
    final innerLeafPath = Path()
      ..moveTo(-w * 0.10, h * 0.19)
      ..cubicTo(
        w * 0.05,
        h * 0.175,
        w * 0.17,
        h * 0.18,
        w * 0.19,
        h * 0.195,
      )
      ..cubicTo(
        w * 0.15,
        h * 0.27,
        w * 0.04,
        h * 0.32,
        -w * 0.10,
        h * 0.34,
      )
      ..close();

    final innerLeafPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.leafDark.withValues(alpha: palette.isDark ? 0.42 : 0.56),
          palette.leafMid.withValues(alpha: palette.isDark ? 0.18 : 0.32),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.16, w * 0.28, h * 0.20))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(innerLeafPath, innerLeafPaint);
    canvas.restore();

    // 3. Soft sweeping ambient dome behind top-left to mid-top
    final softArcPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.45, -0.82),
        radius: 0.72,
        colors: [
          palette.leafLight.withValues(alpha: palette.isDark ? 0.12 : 0.32),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.65));
    canvas.drawCircle(Offset(w * 0.08, h * 0.08), w * 0.52, softArcPaint);

    // 4. Lower-right & lower-left soft mist orbs (anchors the floating dock)
    final bottomGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, 0.92),
        radius: 0.78,
        colors: [
          palette.leafMid.withValues(alpha: palette.isDark ? 0.18 : 0.26),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bottomGlow);

    // 5. Subtle organic leaf-line pattern from the Brand Identity sheet (especially rich in Dark Mode)
    final linePaint = Paint()
      ..color = palette.leafLine.withValues(alpha: palette.isDark ? 0.08 : 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final ribbon1 = Path()
      ..moveTo(-20, h * 0.62)
      ..cubicTo(w * 0.25, h * 0.52, w * 0.65, h * 0.72, w + 20, h * 0.58);
    final ribbon2 = Path()
      ..moveTo(-20, h * 0.82)
      ..cubicTo(w * 0.35, h * 0.70, w * 0.72, h * 0.90, w + 20, h * 0.76);
    canvas.drawPath(ribbon1, linePaint);
    canvas.drawPath(ribbon2, linePaint);

    if (palette.isDark) {
      // Extra delicate botanical loop motifs matching the dark pattern swatch in the brand identity
      final motifPaint = Paint()
        ..color = MizanColors.softMint.withValues(alpha: 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      for (var i = 0; i < 2; i++) {
        final cx = i == 0 ? w * 0.88 : w * 0.12;
        final cy = i == 0 ? h * 0.24 : h * 0.78;
        final r = math.min(w, h) * 0.22;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: r * 1.4, height: r * 0.75),
          motifPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BotanicalBackdropPainter oldDelegate) =>
      oldDelegate.palette.isDark != palette.isDark;
}

/// Centers mobile-first content gracefully on desktop/tablet viewports without distorting layouts.
class MizanResponsiveBody extends StatelessWidget {
  const MizanResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = 480,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Official MIZAN brand logo widget using the uploaded transparent mark & brand typography.
class MizanBrandLogo extends StatelessWidget {
  const MizanBrandLogo({
    super.key,
    this.markHeight = 32,
    this.showWordmark = true,
    this.showArabic = true,
    this.forceDark = false,
  });

  final double markHeight;
  final bool showWordmark;
  final bool showArabic;
  final bool forceDark;

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark || context.mizan.isDark;
    final markAsset = isDark
        ? 'assets/brand/mizan_logo_mark_dark.png'
        : 'assets/brand/mizan_logo_mark.png';
    final wordColor = isDark ? MizanColors.background : MizanColors.forest;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          markAsset,
          height: markHeight,
          fit: BoxFit.contain,
        ),
        if (showWordmark) ...[
          const SizedBox(height: 2),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              'MIZAN',
              style: TextStyle(
                fontFamily: 'Satoshi',
                fontSize: markHeight * 0.42,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
                height: 1.08,
                color: wordColor,
              ),
            ),
          ),
        ],
        if (showArabic) ...[
          Text(
            'ميزان',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: markHeight * 0.40,
              fontWeight: FontWeight.w700,
              height: 1.05,
              color: wordColor,
            ),
          ),
        ],
      ],
    );
  }
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(16),
    this.borderRadius = 26,
    this.dark = false,
    this.blur = 18,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool dark;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final radius = BorderRadius.circular(borderRadius);
    final bg = dark
        ? LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: p.isDark
                ? const [Color(0xF00F4836), Color(0xE6006B50)]
                : const [Color(0xF20B3D2E), Color(0xE6006B50)],
          )
        : LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [p.glassTop, p.glassBottom],
          );

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: dark
                ? MizanColors.forest.withValues(alpha: p.isDark ? 0.38 : 0.22)
                : p.glassShadow,
            blurRadius: 26,
            spreadRadius: -2,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: bg,
              borderRadius: radius,
              border: Border.all(
                width: 1.1,
                color: dark
                    ? MizanColors.softMint.withValues(alpha: 0.28)
                    : p.glassBorder,
              ),
            ),
            child: child,
          ),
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
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onTap != null;
    final targetScale = (_pressed && !reduce)
        ? widget.scaleDown
        : (_hovered && enabled && !reduce ? 1.012 : 1.0);

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
      onExit: enabled ? (_) => setState(() => _hovered = false) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: !enabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: !enabled ? null : (_) => setState(() => _pressed = false),
        onTapCancel: !enabled ? null : () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: targetScale,
          duration: reduce ? Duration.zero : MizanMotion.pressDuration,
          curve: MizanMotion.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

class LtrNumber extends StatelessWidget {
  const LtrNumber(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        text,
        textAlign: textAlign,
        style: (style ?? const TextStyle()).copyWith(
          fontFamily: 'Satoshi',
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
