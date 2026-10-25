import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Just Echo brand colours.
class Brand {
  static const teal = Color(0xFF0F766E);
  static const tealBright = Color(0xFF14B8A6);
  static const tealDeep = Color(0xFF0B524D);
  static const mint = Color(0xFF99F6E4);
  static const ink = Color(0xFF0F1417);
  static const paper = Color(0xFFF7F7F3);

  static const iconGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [tealBright, teal, tealDeep],
    stops: [0, 0.55, 1],
  );
}

/// Outline of the app icon behind the glyph.
enum BrandShape {
  /// Full-bleed square (iOS, Android legacy, PWA maskable): the OS masks it.
  square,

  /// Rounded square with a small margin (Windows, web, in-app).
  rounded,

  /// macOS Big Sur grid: 824px rounded square on a 1024 canvas, with shadow.
  macos,
}

/// The logo: a speech bubble with voice bars cut out of it, and an offset
/// outline bubble behind it, the "echo". Geometry is defined on a 1000-unit
/// box so it scales to any size.
class BrandArt {
  /// Glyph size as a fraction of the canvas, per use.
  static const appIconGlyph = 0.60;
  static const adaptiveGlyph = 0.50; // fits the Android 66dp safe circle
  static const macosGlyph = 0.47;
  static const roundedGlyph = 0.56;

  /// Paints the glyph into [box]. Bars are holes, so whatever is behind
  /// (the icon background) shows through them.
  static void paintGlyph(
    Canvas canvas,
    Rect box, {
    Color color = Colors.white,
    Color? echoColor,
  }) {
    final g = _Geometry(box);
    canvas.drawPath(g.echo, Paint()..color = echoColor ?? color.withValues(alpha: color.a * 0.55));
    canvas.drawPath(g.bubbleWithBars, Paint()..color = color);
  }

  /// Paints a complete app icon filling [size].
  static void paintAppIcon(
    Canvas canvas,
    Size size, {
    BrandShape shape = BrandShape.square,
    double? glyphScale,
  }) {
    final full = Offset.zero & size;
    final w = size.width;

    late final RRect plate;
    switch (shape) {
      case BrandShape.square:
        plate = RRect.fromRectAndRadius(full, Radius.zero);
      case BrandShape.rounded:
        plate = RRect.fromRectAndRadius(full.deflate(w * 0.04), Radius.circular(w * 0.22));
      case BrandShape.macos:
        plate = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 100 / 1024, w * 100 / 1024, w * 824 / 1024, w * 824 / 1024),
          Radius.circular(w * 185 / 1024),
        );
        canvas.drawRRect(
          plate.shift(Offset(0, w * 0.012)),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.32)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.018),
        );
    }

    canvas.save();
    canvas.clipRRect(plate);
    canvas.drawRect(plate.outerRect, Paint()..shader = Brand.iconGradient.createShader(plate.outerRect));
    // Soft light from the top-left keeps the gradient from looking flat.
    canvas.drawCircle(
      plate.outerRect.topLeft + Offset(plate.width * 0.18, plate.height * 0.12),
      plate.width * 0.75,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(
          center: plate.outerRect.topLeft + Offset(plate.width * 0.18, plate.height * 0.12),
          radius: plate.width * 0.75,
        )),
    );
    canvas.restore();

    final scale = glyphScale ??
        switch (shape) {
          BrandShape.square => appIconGlyph,
          BrandShape.rounded => roundedGlyph,
          BrandShape.macos => macosGlyph,
        };
    paintGlyph(canvas, glyphBox(plate.outerRect, scale));
  }

  /// A square box of [scale] x the area's width, optically centred.
  static Rect glyphBox(Rect area, double scale) {
    final side = area.width * scale;
    // The solid bubble sits low-left and the lighter echo high-right, so the
    // visual weight is left of the geometric centre. Shift to balance it.
    final c = area.center + Offset(side * 0.045, -side * 0.012);
    return Rect.fromCenter(center: c, width: side, height: side);
  }
}

class _Geometry {
  _Geometry(this.box);

  final Rect box;

  Offset p(double x, double y) => Offset(box.left + x / 1000 * box.width, box.top + y / 1000 * box.height);
  double s(double v) => v / 1000 * box.width;

  RRect _rrect(double l, double t, double r, double b, double radius) =>
      RRect.fromLTRBR(p(l, t).dx, p(l, t).dy, p(r, b).dx, p(r, b).dy, Radius.circular(s(radius)));

  // Main bubble body.
  static const _bl = 60.0, _bt = 250.0, _br = 760.0, _bb = 840.0, _bRadius = 210.0;

  Path get _bubble {
    final body = Path()..addRRect(_rrect(_bl, _bt, _br, _bb, _bRadius));
    final tail = Path()
      ..moveTo(p(170, 760).dx, p(170, 760).dy)
      ..lineTo(p(360, 836).dx, p(360, 836).dy)
      ..quadraticBezierTo(p(240, 925).dx, p(240, 925).dy, p(95, 962).dx, p(95, 962).dy)
      ..quadraticBezierTo(p(165, 880).dx, p(165, 880).dy, p(170, 760).dx, p(170, 760).dy)
      ..close();
    return Path.combine(PathOperation.union, body, tail);
  }

  /// Five voice bars, tallest in the middle.
  Path get _bars {
    const heights = [150.0, 290.0, 390.0, 270.0, 140.0];
    const barW = 62.0, gap = 44.0;
    const total = 5 * barW + 4 * gap;
    final cx = (_bl + _br) / 2, cy = (_bt + _bb) / 2;
    var x = cx - total / 2;
    final bars = Path();
    for (final h in heights) {
      bars.addRRect(_rrect(x, cy - h / 2, x + barW, cy + h / 2, barW / 2));
      x += barW + gap;
    }
    return bars;
  }

  Path get bubbleWithBars => Path.combine(PathOperation.difference, _bubble, _bars);

  /// The echo: the same bubble shape as an outline, shifted up-right, with a
  /// clean gap where it passes behind the main bubble.
  Path get echo {
    const dx = 180.0, dy = -190.0, stroke = 58.0, gapPad = 46.0;
    final outer = _rrect(_bl + dx, _bt + dy, _br + dx, _bb + dy, _bRadius);
    final ring = Path.combine(
      PathOperation.difference,
      Path()..addRRect(outer),
      Path()..addRRect(outer.deflate(s(stroke))),
    );
    final keepOut = Path()
      ..addRRect(_rrect(_bl - gapPad, _bt - gapPad, _br + gapPad, _bb + gapPad, _bRadius + gapPad));
    return Path.combine(PathOperation.difference, ring, keepOut);
  }
}

/// The app icon as a widget (rounded square), for in-app branding.
class BrandIcon extends StatelessWidget {
  const BrandIcon({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _IconPainter()),
  );
}

class _IconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      BrandArt.paintAppIcon(canvas, size, shape: BrandShape.rounded);

  @override
  bool shouldRepaint(_IconPainter old) => false;
}

/// Just the glyph, in one colour (bars show what's behind).
class BrandGlyph extends StatelessWidget {
  const BrandGlyph({super.key, this.size = 48, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _GlyphPainter(color ?? Colors.white)),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      BrandArt.paintGlyph(canvas, Offset.zero & Size.square(math.min(size.width, size.height)), color: color);

  @override
  bool shouldRepaint(_GlyphPainter old) => old.color != color;
}
