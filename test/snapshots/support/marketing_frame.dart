import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:memory_palace/theme/app_palette.dart';

import 'app_device.dart';
import 'snapshot_fonts.dart';

/// Marketing chrome around the real app UI: backdrop, copy and device bezels.
///
/// Sizes here are logical pixels of the *slide canvas* (360×640 for phones,
/// 960×600 for tablets, 512×250 for the feature graphic); the generator
/// rasterises them at 3×/2×/2× to hit the exact Play Console pixel sizes.

const _family = SnapshotFonts.marketingFamily;

/// Phone screen the app lays out at — 412dp, the most common Android phone
/// width, at a 19.5:9 aspect (e.g. a 1080×2340 panel).
const phoneScreen = Size(412, 892);

/// Tablet screen the app lays out at — 16:10 landscape, above the app's
/// 900dp "desktop" breakpoint so wide-layout code paths are exercised.
const tabletScreen = Size(960, 600);

/// Copy and colour for one slide.
class SlideCopy {
  final IconData icon;
  final String category;
  final String line1;
  final String line2;
  final String subtitle;
  final Color accent;
  final Color secondary;

  const SlideCopy({
    required this.icon,
    required this.category,
    required this.line1,
    required this.line2,
    required this.subtitle,
    this.accent = AppPalette.indigo,
    this.secondary = AppPalette.fuchsia,
  });
}

// ─── Backdrop ──────────────────────────────────────────────────────────────

/// Deep, brand-harmonised gradient with two radial glows and faint orbit
/// lines for depth.
class SlideBackdrop extends StatelessWidget {
  final Color accent;
  final Color secondary;

  /// Where the main glow sits (behind the device), in alignment units.
  final Alignment glowAt;

  const SlideBackdrop({
    super.key,
    required this.accent,
    required this.secondary,
    this.glowAt = const Alignment(0, 0.35),
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BackdropPainter(accent, secondary, glowAt),
      size: Size.infinite,
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final Color accent;
  final Color secondary;
  final Alignment glowAt;

  _BackdropPainter(this.accent, this.secondary, this.glowAt);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF060918),
            Color.lerp(const Color(0xFF0B0F2A), accent, 0.22)!,
            Color.lerp(const Color(0xFF12081F), secondary, 0.18)!,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    void glow(Offset c, double r, Color color, double alpha) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final main = glowAt.alongSize(size);
    glow(main, size.shortestSide * 0.75, accent, 0.55);
    glow(Offset(size.width * 0.95, size.height * 0.04),
        size.shortestSide * 0.55, secondary, 0.35);
    glow(Offset(size.width * 0.02, size.height * 0.98),
        size.shortestSide * 0.45, secondary, 0.22);

    // Faint orbit lines around the device.
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 1; i <= 4; i++) {
      orbit.color = Colors.white.withValues(alpha: 0.055 - i * 0.008);
      canvas.drawCircle(main, size.shortestSide * (0.32 + i * 0.16), orbit);
    }

    // A sprinkle of tiny "stars" for texture.
    final rnd = math.Random(accent.toARGB32());
    final dot = Paint();
    for (var i = 0; i < 60; i++) {
      dot.color = Colors.white.withValues(alpha: 0.05 + rnd.nextDouble() * 0.12);
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        0.4 + rnd.nextDouble() * 0.7,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => false;
}

// ─── Copy ──────────────────────────────────────────────────────────────────

class CategoryPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final double scale;

  const CategoryPill({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11 * scale, vertical: 5.5 * scale),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        color: Color.lerp(const Color(0xFF0B0F2A), accent, 0.28),
        border: Border.all(color: accent.withValues(alpha: 0.7), width: 0.8),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 14 * scale),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12 * scale, color: Colors.white),
          SizedBox(width: 6 * scale),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: _family,
              color: Colors.white,
              fontSize: 9.5 * scale,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6 * scale,
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-line headline; the second line carries the accent gradient.
class Headline extends StatelessWidget {
  final String line1;
  final String line2;
  final Color accent;
  final Color secondary;
  final double fontSize;
  final TextAlign align;

  const Headline({
    super.key,
    required this.line1,
    required this.line2,
    required this.accent,
    required this.secondary,
    this.fontSize = 29,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    TextStyle style(Color c) => TextStyle(
          fontFamily: _family,
          color: c,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.08,
          letterSpacing: -0.6,
        );
    final cross = align == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: cross,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(line1, textAlign: align, maxLines: 1, style: style(Colors.white)),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => LinearGradient(
            colors: [
              Color.lerp(accent, Colors.white, 0.45)!,
              Color.lerp(secondary, Colors.white, 0.4)!,
            ],
          ).createShader(r),
          child: Text(line2, textAlign: align, maxLines: 1, style: style(Colors.white)),
        ),
      ],
    );
  }
}

class Subtitle extends StatelessWidget {
  final String text;
  final double fontSize;
  final TextAlign align;

  const Subtitle(
    this.text, {
    super.key,
    this.fontSize = 13,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: TextStyle(
        fontFamily: _family,
        color: Colors.white.withValues(alpha: 0.82),
        fontSize: fontSize,
        fontWeight: FontWeight.w400,
        height: 1.35,
      ),
    );
  }
}

// ─── Device bezels ─────────────────────────────────────────────────────────

/// A modern, slim-bezel phone with a punch-hole camera and side keys.
class PhoneBezel extends StatelessWidget {
  final double width;
  final Widget device;
  final Size screen;
  final Color glow;

  const PhoneBezel({
    super.key,
    required this.width,
    required this.device,
    this.screen = phoneScreen,
    this.glow = AppPalette.indigo,
  });

  static double heightFor(double width, [Size screen = phoneScreen]) {
    final pad = width * 0.028;
    return (width - pad * 2) * screen.height / screen.width + pad * 2;
  }

  static double widthFor(double height, [Size screen = phoneScreen]) {
    // Inverse of heightFor: h = w(1 - .056)·r + .056w.
    final r = screen.height / screen.width;
    return height / (0.944 * r + 0.056);
  }

  @override
  Widget build(BuildContext context) {
    final pad = width * 0.028;
    final outerR = width * 0.125;
    final innerW = width - pad * 2;
    final innerH = innerW * screen.height / screen.width;
    final scale = innerW / screen.width;

    return SizedBox(
      width: width + 4,
      height: innerH + pad * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Side keys.
          Positioned(
            right: 0,
            top: innerH * 0.2,
            child: _key(width * 0.012, innerH * 0.1),
          ),
          Positioned(
            right: 0,
            top: innerH * 0.34,
            child: _key(width * 0.012, innerH * 0.06),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: width,
              height: innerH + pad * 2,
              padding: EdgeInsets.all(pad),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(outerR),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3A3F4D), Color(0xFF0D1017), Color(0xFF262A35)],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: glow.withValues(alpha: 0.45),
                    blurRadius: width * 0.22,
                    spreadRadius: width * 0.01,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: width * 0.08,
                    offset: Offset(0, width * 0.05),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(outerR - pad),
                child: Stack(
                  children: [
                    // FittedBox (rather than Transform + OverflowBox) so hit
                    // testing maps into the full-size screen too — taps in
                    // interactions must land where they are drawn.
                    SizedBox(
                      width: innerW,
                      height: innerH,
                      child: FittedBox(
                        alignment: Alignment.topLeft,
                        child: SizedBox.fromSize(size: screen, child: device),
                      ),
                    ),
                    // Punch-hole camera, centred in the status bar.
                    Positioned(
                      top: AppDevice.statusBarHeight / 2 * scale - 4 * scale,
                      left: innerW / 2 - 4 * scale,
                      child: Container(
                        width: 8 * scale,
                        height: 8 * scale,
                        decoration: const BoxDecoration(
                          color: Color(0xFF05060A),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(double w, double h) => Container(
        width: w + 4,
        height: h,
        decoration: BoxDecoration(
          color: const Color(0xFF2A2E38),
          borderRadius: BorderRadius.circular(w),
        ),
      );
}

/// A landscape tablet with an even bezel and a front camera on the long edge.
class TabletBezel extends StatelessWidget {
  final double width;
  final Widget device;
  final Color glow;

  const TabletBezel({
    super.key,
    required this.width,
    required this.device,
    this.glow = AppPalette.indigo,
  });

  @override
  Widget build(BuildContext context) {
    final pad = width * 0.022;
    final innerW = width - pad * 2;
    final scale = innerW / tabletScreen.width;
    final innerH = tabletScreen.height * scale;
    final r = width * 0.04;

    return Container(
      width: width,
      height: innerH + pad * 2,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A3F4D), Color(0xFF0D1017), Color(0xFF262A35)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: 0.4),
            blurRadius: width * 0.1,
            spreadRadius: width * 0.005,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: width * 0.04,
            offset: Offset(0, width * 0.02),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(r - pad),
            child: SizedBox(
              width: innerW,
              height: innerH,
              child: FittedBox(
                alignment: Alignment.topLeft,
                child: SizedBox.fromSize(size: tabletScreen, child: device),
              ),
            ),
          ),
          Positioned(
            top: -pad / 2 - 2,
            left: innerW / 2 - 2,
            child: Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: Color(0xFF05060A),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Slide layouts ─────────────────────────────────────────────────────────

/// 360×640 portrait slide: copy in the top band, one phone below.
class PhoneSlide extends StatelessWidget {
  final SlideCopy copy;
  final Widget device;

  const PhoneSlide({super.key, required this.copy, required this.device});

  static const _phoneTop = 160.0;
  static const _bottomGap = 10.0;

  @override
  Widget build(BuildContext context) {
    const phoneH = 640 - _phoneTop - _bottomGap;
    final phoneW = PhoneBezel.widthFor(phoneH);
    return SizedBox(
      width: 360,
      height: 640,
      child: Stack(
        children: [
          Positioned.fill(
            child: SlideBackdrop(accent: copy.accent, secondary: copy.secondary),
          ),
          Positioned(
            top: 30,
            left: 16,
            right: 16,
            child: Column(
              children: [
                CategoryPill(icon: copy.icon, label: copy.category, accent: copy.accent),
                const SizedBox(height: 12),
                Headline(
                  line1: copy.line1,
                  line2: copy.line2,
                  accent: copy.accent,
                  secondary: copy.secondary,
                ),
                const SizedBox(height: 8),
                Subtitle(copy.subtitle),
              ],
            ),
          ),
          Positioned(
            top: _phoneTop,
            left: (360 - phoneW) / 2,
            child: PhoneBezel(width: phoneW, device: device, glow: copy.accent),
          ),
        ],
      ),
    );
  }
}

/// 360×640 portrait slide with two phones, tilted apart (dark vs light).
class DuoPhoneSlide extends StatelessWidget {
  final SlideCopy copy;
  final Widget left;
  final Widget right;
  final String leftLabel;
  final String rightLabel;

  const DuoPhoneSlide({
    super.key,
    required this.copy,
    required this.left,
    required this.right,
    required this.leftLabel,
    required this.rightLabel,
  });

  @override
  Widget build(BuildContext context) {
    const w = 182.0;
    final h = PhoneBezel.heightFor(w);
    return SizedBox(
      width: 360,
      height: 640,
      child: Stack(
        children: [
          Positioned.fill(
            child: SlideBackdrop(accent: copy.accent, secondary: copy.secondary),
          ),
          Positioned(
            top: 30,
            left: 16,
            right: 16,
            child: Column(
              children: [
                CategoryPill(icon: copy.icon, label: copy.category, accent: copy.accent),
                const SizedBox(height: 12),
                Headline(
                  line1: copy.line1,
                  line2: copy.line2,
                  accent: copy.accent,
                  secondary: copy.secondary,
                ),
                const SizedBox(height: 8),
                Subtitle(copy.subtitle),
              ],
            ),
          ),
          Positioned(
            top: 196,
            left: 20,
            child: Transform.rotate(
              angle: -0.07,
              child: Column(
                children: [
                  PhoneBezel(width: w, device: left, glow: copy.accent),
                ],
              ),
            ),
          ),
          Positioned(
            top: 196 + 34,
            left: 360 - w - 20,
            child: Transform.rotate(
              angle: 0.07,
              child: PhoneBezel(width: w, device: right, glow: copy.secondary),
            ),
          ),
          Positioned(
            top: 196 + h - 6,
            left: 20 + w / 2 - 30,
            child: _ModeChip(label: leftLabel, icon: Icons.dark_mode_outlined),
          ),
          Positioned(
            top: 196 + 34 + h - 26,
            left: 360 - w - 20 + w / 2 - 30,
            child: _ModeChip(label: rightLabel, icon: Icons.light_mode_outlined),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _ModeChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 10, color: AppPalette.slate900),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontFamily: _family,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppPalette.slate900,
            ),
          ),
        ],
      ),
    );
  }
}

/// 960×600 landscape slide: copy column on the left, tablet on the right.
class TabletSlide extends StatelessWidget {
  final SlideCopy copy;
  final Widget device;
  final List<(IconData, String)> bullets;

  const TabletSlide({
    super.key,
    required this.copy,
    required this.device,
    this.bullets = const [],
  });

  @override
  Widget build(BuildContext context) {
    const tabletW = 628.0;
    return SizedBox(
      width: 960,
      height: 600,
      child: Stack(
        children: [
          Positioned.fill(
            child: SlideBackdrop(
              accent: copy.accent,
              secondary: copy.secondary,
              glowAt: const Alignment(0.42, 0),
            ),
          ),
          Positioned(
            left: 44,
            top: 0,
            bottom: 0,
            width: 250,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryPill(icon: copy.icon, label: copy.category, accent: copy.accent),
                const SizedBox(height: 16),
                Headline(
                  line1: copy.line1,
                  line2: copy.line2,
                  accent: copy.accent,
                  secondary: copy.secondary,
                  fontSize: 31,
                  align: TextAlign.left,
                ),
                const SizedBox(height: 12),
                Subtitle(copy.subtitle, fontSize: 14, align: TextAlign.left),
                const SizedBox(height: 22),
                for (final b in bullets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: copy.accent.withValues(alpha: 0.25),
                            border: Border.all(
                              color: copy.accent.withValues(alpha: 0.7),
                              width: 0.8,
                            ),
                          ),
                          child: Icon(b.$1, size: 13, color: Colors.white),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            b.$2,
                            style: TextStyle(
                              fontFamily: _family,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 30,
            top: 0,
            bottom: 0,
            child: Center(
              child: TabletBezel(width: tabletW, device: device, glow: copy.accent),
            ),
          ),
        ],
      ),
    );
  }
}

/// The app mark: a gradient tile holding an open journal with a keyhole.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppPalette.indigo, AppPalette.fuchsia],
        ),
        boxShadow: [
          BoxShadow(
            color: AppPalette.fuchsia.withValues(alpha: 0.45),
            blurRadius: size * 0.5,
          ),
        ],
      ),
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final white = Paint()..color = Colors.white;
    // Two pages of an open book.
    final left = Path()
      ..moveTo(s * 0.5, s * 0.32)
      ..quadraticBezierTo(s * 0.36, s * 0.24, s * 0.2, s * 0.27)
      ..lineTo(s * 0.2, s * 0.72)
      ..quadraticBezierTo(s * 0.36, s * 0.69, s * 0.5, s * 0.77)
      ..close();
    final right = Path()
      ..moveTo(s * 0.5, s * 0.32)
      ..quadraticBezierTo(s * 0.64, s * 0.24, s * 0.8, s * 0.27)
      ..lineTo(s * 0.8, s * 0.72)
      ..quadraticBezierTo(s * 0.64, s * 0.69, s * 0.5, s * 0.77)
      ..close();
    canvas.drawPath(left, white..color = Colors.white.withValues(alpha: 0.95));
    canvas.drawPath(right, white..color = Colors.white.withValues(alpha: 0.8));
    // Keyhole on the spine.
    final ink = Paint()..color = const Color(0xFF7C3AED);
    canvas.drawCircle(Offset(s * 0.5, s * 0.47), s * 0.055, ink);
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.475, s * 0.48)
        ..lineTo(s * 0.525, s * 0.48)
        ..lineTo(s * 0.54, s * 0.6)
        ..lineTo(s * 0.46, s * 0.6)
        ..close(),
      ink,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 512×250 feature graphic: logo lockup, promise and badges on the left, two
/// tilted phone previews on the right.
class FeatureGraphic extends StatelessWidget {
  final Widget leftPhone;
  final Widget rightPhone;

  const FeatureGraphic({
    super.key,
    required this.leftPhone,
    required this.rightPhone,
  });

  @override
  Widget build(BuildContext context) {
    const badges = [
      (Icons.wifi_off_rounded, 'Offline-first'),
      (Icons.fingerprint, 'PIN & biometrics'),
      (Icons.trending_up_rounded, 'Preference drift'),
      (Icons.auto_awesome, 'Vision boards'),
    ];
    return SizedBox(
      width: 512,
      height: 250,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(
            child: SlideBackdrop(
              accent: AppPalette.indigo,
              secondary: AppPalette.fuchsia,
              glowAt: Alignment(0.55, 0.2),
            ),
          ),
          Positioned(
            left: 28,
            top: 0,
            bottom: 0,
            width: 262,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    LogoMark(size: 30),
                    SizedBox(width: 9),
                    Text(
                      'DayVault',
                      style: TextStyle(
                        fontFamily: _family,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Headline(
                  line1: 'Your private journal,',
                  line2: 'your evolving self',
                  accent: AppPalette.indigo,
                  secondary: AppPalette.fuchsia,
                  fontSize: 21,
                  align: TextAlign.left,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final b in badges)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Colors.white.withValues(alpha: 0.1),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                            width: 0.6,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(b.$1, size: 9, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              b.$2,
                              style: const TextStyle(
                                fontFamily: _family,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 292,
            top: 34,
            child: Transform.rotate(
              angle: -0.1,
              child: PhoneBezel(width: 112, device: leftPhone),
            ),
          ),
          Positioned(
            left: 384,
            top: 18,
            child: Transform.rotate(
              angle: 0.08,
              child: PhoneBezel(
                width: 112,
                device: rightPhone,
                glow: AppPalette.fuchsia,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
