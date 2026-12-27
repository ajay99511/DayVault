import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:memory_palace/theme/app_palette.dart';

/// Visual families for procedurally generated artwork.
///
/// Every image that appears in a snapshot — journal photos, ranking covers,
/// vision-board pins — is drawn by [ProceduralArtPainter]. Nothing is
/// downloaded and no photograph, poster or album sleeve is reproduced, so the
/// screenshots are free of third-party copyright by construction.
enum ArtStyle {
  /// Gradient sky, glowing sun and layered mountain ridges.
  landscape,

  /// Gradient sky over layered, filled sea swells.
  waves,

  /// Dusk skyline with lit windows and a water reflection.
  skyline,

  /// Soft overlapping colour fields with flowing ribbons.
  aurora,

  /// Concentric rings and arcs around a glowing core — poster-like.
  rings,

  /// Radial petals of translucent ellipses — a geometric bloom.
  bloom,
}

/// Accent pairings drawn from the app's own brand palette, plus a couple of
/// warm/cool extensions so neighbouring images do not look identical.
class ArtPalettes {
  ArtPalettes._();

  static const List<List<Color>> all = [
    [Color(0xFF0B1030), AppPalette.indigo, AppPalette.fuchsia, Color(0xFFFFC6A8)],
    [Color(0xFF04201C), AppPalette.emerald, AppPalette.indigo, Color(0xFFB8F5E0)],
    [Color(0xFF2A0F14), AppPalette.rose, AppPalette.amber, Color(0xFFFFE3B0)],
    [Color(0xFF1A0B2E), AppPalette.fuchsia, AppPalette.amber, Color(0xFFFFD1F5)],
    [Color(0xFF071A2E), Color(0xFF38BDF8), AppPalette.indigo, Color(0xFFE0F2FE)],
    [Color(0xFF1F1405), AppPalette.amber, AppPalette.rose, Color(0xFFFFF1C2)],
  ];
}

class ProceduralArtPainter extends CustomPainter {
  final ArtStyle style;
  final int seed;

  /// `[base, accentA, accentB, highlight]`.
  final List<Color> palette;

  const ProceduralArtPainter({
    required this.style,
    required this.seed,
    required this.palette,
  });

  Color get _base => palette[0];
  Color get _a => palette[1];
  Color get _b => palette[2];
  Color get _hi => palette[3];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    canvas.clipRect(Offset.zero & size);
    switch (style) {
      case ArtStyle.landscape:
        _landscape(canvas, size, rnd);
      case ArtStyle.waves:
        _waves(canvas, size, rnd);
      case ArtStyle.skyline:
        _skyline(canvas, size, rnd);
      case ArtStyle.aurora:
        _aurora(canvas, size, rnd);
      case ArtStyle.rings:
        _rings(canvas, size, rnd);
      case ArtStyle.bloom:
        _bloom(canvas, size, rnd);
    }
    _grain(canvas, size, rnd);
    _vignette(canvas, size);
  }

  // ─── Shared pieces ──────────────────────────────────────────────────────

  void _sky(Canvas canvas, Size size, {double horizon = 0.7}) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(_base, Colors.black, 0.2)!,
            Color.lerp(_base, _a, 0.55)!,
            Color.lerp(_b, _hi, 0.35)!,
            _hi,
          ],
          stops: [0, horizon * 0.55, horizon * 0.92, 1],
        ).createShader(rect),
    );
  }

  void _glowOrb(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawCircle(
      c,
      r * 3.2,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 3.2)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, Color.lerp(color, Colors.white, 0.45)!],
          stops: const [0.15, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _stars(Canvas canvas, Size size, math.Random rnd, {double band = 0.45}) {
    final p = Paint()..color = Colors.white;
    for (var i = 0; i < 40; i++) {
      final o = Offset(
        rnd.nextDouble() * size.width,
        rnd.nextDouble() * size.height * band,
      );
      p.color = Colors.white.withValues(alpha: 0.25 + rnd.nextDouble() * 0.6);
      canvas.drawCircle(o, 0.4 + rnd.nextDouble() * 1.1, p);
    }
  }

  /// A smooth ridge line built from a few summed sines.
  Path _ridge(Size size, math.Random rnd, double baseY, double amp) {
    final f1 = 1.2 + rnd.nextDouble() * 1.8;
    final f2 = 3 + rnd.nextDouble() * 4;
    final p1 = rnd.nextDouble() * math.pi * 2;
    final p2 = rnd.nextDouble() * math.pi * 2;
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += size.width / 80) {
      final t = x / size.width;
      final y = baseY -
          amp * (math.sin(t * math.pi * f1 + p1) * 0.7 +
              math.sin(t * math.pi * f2 + p2) * 0.3);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    return path;
  }

  void _grain(Canvas canvas, Size size, math.Random rnd) {
    final p = Paint();
    final n = (size.width * size.height / 260).clamp(200, 2600).toInt();
    for (var i = 0; i < n; i++) {
      p.color = (rnd.nextBool() ? Colors.white : Colors.black)
          .withValues(alpha: 0.035);
      canvas.drawRect(
        Rect.fromLTWH(
          rnd.nextDouble() * size.width,
          rnd.nextDouble() * size.height,
          1.2,
          1.2,
        ),
        p,
      );
    }
  }

  void _vignette(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.35)],
          stops: const [0.6, 1],
        ).createShader(rect),
    );
  }

  // ─── Styles ─────────────────────────────────────────────────────────────

  void _landscape(Canvas canvas, Size size, math.Random rnd) {
    _sky(canvas, size, horizon: 0.72);
    _stars(canvas, size, rnd, band: 0.35);
    _glowOrb(
      canvas,
      Offset(size.width * (0.25 + rnd.nextDouble() * 0.5), size.height * 0.5),
      size.shortestSide * 0.09,
      _hi,
    );
    const layers = 4;
    for (var i = 0; i < layers; i++) {
      final t = i / (layers - 1);
      final color = Color.lerp(
        Color.lerp(_a, _hi, 0.25)!,
        Color.lerp(_base, Colors.black, 0.45)!,
        t,
      )!;
      canvas.drawPath(
        _ridge(
          size,
          rnd,
          size.height * (0.56 + t * 0.15),
          size.height * (0.13 - t * 0.02),
        ),
        Paint()..color = color.withValues(alpha: 0.92),
      );
    }
    // Low mist band between the ridges.
    final mist = Rect.fromLTWH(0, size.height * 0.62, size.width, size.height * 0.12);
    canvas.drawRect(
      mist,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _hi.withValues(alpha: 0),
            _hi.withValues(alpha: 0.18),
            _hi.withValues(alpha: 0),
          ],
        ).createShader(mist),
    );
  }

  void _waves(Canvas canvas, Size size, math.Random rnd) {
    _sky(canvas, size, horizon: 0.55);
    final sun = Offset(size.width * (0.3 + rnd.nextDouble() * 0.4), size.height * 0.46);
    _glowOrb(canvas, sun, size.shortestSide * 0.11, _hi);
    // Sun glitter on the water.
    final glitter = Paint()..color = _hi.withValues(alpha: 0.5);
    for (var i = 0; i < 26; i++) {
      final y = size.height * (0.56 + rnd.nextDouble() * 0.3);
      final w = size.width * (0.02 + rnd.nextDouble() * 0.08) * (1 - (y / size.height - 0.5));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(sun.dx + (rnd.nextDouble() - 0.5) * size.width * 0.25, y),
            width: w,
            height: 1.6,
          ),
          const Radius.circular(1),
        ),
        glitter,
      );
    }
    const swells = 5;
    for (var i = 0; i < swells; i++) {
      final t = i / (swells - 1);
      final baseY = size.height * (0.6 + t * 0.12);
      final path = Path()..moveTo(0, size.height);
      final f = 2 + rnd.nextDouble() * 3;
      final ph = rnd.nextDouble() * math.pi * 2;
      for (var x = 0.0; x <= size.width; x += size.width / 60) {
        path.lineTo(
          x,
          baseY + math.sin(x / size.width * math.pi * f + ph) * size.height * 0.018,
        );
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      final top = Color.lerp(_a, _b, t)!;
      final rect = Rect.fromLTWH(0, baseY - 10, size.width, size.height - baseY + 10);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(top, _base, 0.35 + t * 0.4)!.withValues(alpha: 0.85),
              Color.lerp(_base, Colors.black, 0.4)!,
            ],
          ).createShader(rect),
      );
    }
  }

  void _skyline(Canvas canvas, Size size, math.Random rnd) {
    _sky(canvas, size, horizon: 0.78);
    _stars(canvas, size, rnd, band: 0.3);
    _glowOrb(
      canvas,
      Offset(size.width * (0.65 + rnd.nextDouble() * 0.2), size.height * 0.2),
      size.shortestSide * 0.06,
      _hi,
    );
    final ground = size.height * 0.74;
    var x = -size.width * 0.02;
    final buildingColor = Color.lerp(_base, Colors.black, 0.35)!;
    final window = Paint();
    while (x < size.width) {
      final w = size.width * (0.06 + rnd.nextDouble() * 0.09);
      final h = size.height * (0.16 + rnd.nextDouble() * 0.4);
      final rect = Rect.fromLTWH(x, ground - h, w, h);
      canvas.drawRect(rect, Paint()..color = buildingColor);
      // Lit windows.
      for (var wy = rect.top + 5; wy < ground - 6; wy += 7) {
        for (var wx = rect.left + 3; wx < rect.right - 4; wx += 6) {
          if (rnd.nextDouble() < 0.32) {
            window.color = Color.lerp(_hi, _b, rnd.nextDouble() * 0.4)!
                .withValues(alpha: 0.55 + rnd.nextDouble() * 0.4);
            canvas.drawRect(Rect.fromLTWH(wx, wy, 2.4, 3.2), window);
          }
        }
      }
      x += w + size.width * 0.008;
    }
    // Water with a soft reflection.
    final water = Rect.fromLTWH(0, ground, size.width, size.height - ground);
    canvas.drawRect(
      water,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(_a, _base, 0.55)!,
            Color.lerp(_base, Colors.black, 0.5)!,
          ],
        ).createShader(water),
    );
    final streak = Paint()..color = _hi.withValues(alpha: 0.22);
    for (var i = 0; i < 30; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          rnd.nextDouble() * size.width,
          ground + rnd.nextDouble() * (size.height - ground),
          4 + rnd.nextDouble() * 18,
          1.2,
        ),
        streak,
      );
    }
  }

  void _aurora(Canvas canvas, Size size, math.Random rnd) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = Color.lerp(_base, Colors.black, 0.2)!);
    final colors = [_a, _b, _hi, _a];
    for (var i = 0; i < 5; i++) {
      final c = Offset(
        size.width * rnd.nextDouble(),
        size.height * rnd.nextDouble(),
      );
      final r = size.longestSide * (0.35 + rnd.nextDouble() * 0.35);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              colors[i % colors.length].withValues(alpha: 0.55),
              colors[i % colors.length].withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    // Flowing ribbons.
    for (var i = 0; i < 7; i++) {
      final path = Path();
      final y0 = size.height * (0.15 + rnd.nextDouble() * 0.7);
      final amp = size.height * (0.05 + rnd.nextDouble() * 0.12);
      final f = 1 + rnd.nextDouble() * 2;
      final ph = rnd.nextDouble() * math.pi * 2;
      for (var x = 0.0; x <= size.width; x += size.width / 60) {
        final y = y0 + math.sin(x / size.width * math.pi * f + ph) * amp;
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 + rnd.nextDouble() * 2.5
          ..color = Colors.white.withValues(alpha: 0.08 + rnd.nextDouble() * 0.14),
      );
    }
  }

  void _rings(Canvas canvas, Size size, math.Random rnd) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(_base, Colors.black, 0.25)!,
            Color.lerp(_base, _a, 0.35)!,
          ],
        ).createShader(rect),
    );
    final c = Offset(
      size.width * (0.35 + rnd.nextDouble() * 0.3),
      size.height * (0.35 + rnd.nextDouble() * 0.3),
    );
    _glowOrb(canvas, c, size.shortestSide * 0.08, _hi);
    for (var i = 1; i <= 9; i++) {
      final r = size.shortestSide * 0.1 * i;
      final arcRect = Rect.fromCircle(center: c, radius: r);
      final start = rnd.nextDouble() * math.pi * 2;
      final sweep = math.pi * (0.6 + rnd.nextDouble() * 1.3);
      canvas.drawArc(
        arcRect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.5 + rnd.nextDouble() * 4
          ..shader = SweepGradient(
            startAngle: start,
            endAngle: start + sweep,
            colors: [
              _a.withValues(alpha: 0.1),
              Color.lerp(_b, _hi, i / 9)!.withValues(alpha: 0.85),
            ],
          ).createShader(arcRect),
      );
    }
  }

  void _bloom(Canvas canvas, Size size, math.Random rnd) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(_base, _a, 0.3)!,
            Color.lerp(_base, Colors.black, 0.3)!,
          ],
        ).createShader(rect),
    );
    final c = Offset(size.width / 2, size.height / 2);
    final petals = 8 + rnd.nextInt(6);
    final len = size.shortestSide * (0.34 + rnd.nextDouble() * 0.1);
    for (var ring = 0; ring < 2; ring++) {
      for (var i = 0; i < petals; i++) {
        final angle = (i / petals) * math.pi * 2 + ring * math.pi / petals;
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(angle);
        final petal = Rect.fromLTWH(0, -len * 0.14, len * (1 - ring * 0.35), len * 0.28);
        canvas.drawOval(
          petal,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = LinearGradient(
              colors: [
                (ring == 0 ? _a : _b).withValues(alpha: 0.15),
                Color.lerp(ring == 0 ? _b : _hi, Colors.white, 0.1)!
                    .withValues(alpha: 0.7),
              ],
            ).createShader(petal),
        );
        canvas.restore();
      }
    }
    _glowOrb(canvas, c, size.shortestSide * 0.05, _hi);
  }

  @override
  bool shouldRepaint(covariant ProceduralArtPainter old) =>
      old.style != style || old.seed != seed || old.palette != palette;
}

/// Rasterise one artwork to PNG bytes. Must run in a real async zone.
Future<Uint8List> renderArtPng({
  required ArtStyle style,
  required int seed,
  required List<Color> palette,
  int width = 960,
  int height = 640,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = Size(width.toDouble(), height.toDouble());
  ProceduralArtPainter(style: style, seed: seed, palette: palette)
      .paint(canvas, size);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
