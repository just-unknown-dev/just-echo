import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Just Echo brand colours.
class Brand {
  static const indigo = Color(0xFF3C3489);
  static const indigoBright = Color(0xFF6A62E0);
  static const indigoDeep = Color(0xFF221D57);

  /// Light lavender: the mark on dark backgrounds.
  static const lavender = Color(0xFFC9C5F7);
  static const ink = Color(0xFF101018);
  static const paper = Color(0xFFF8F7FB);

  static const iconGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigoBright, indigo, indigoDeep],
    stops: [0, 0.55, 1],
  );
}

/// Outline of the app icon behind the mark.
enum BrandShape {
  /// Full-bleed square (iOS, Android legacy, PWA maskable): the OS masks it.
  square,

  /// Rounded square with a small margin (Windows, web, in-app).
  rounded,

  /// macOS Big Sur grid: 824px rounded square on a 1024 canvas, with shadow.
  macos,
}

/// Level of detail for the mark. Seven bars blur together at tiny sizes,
/// so smaller renders use fewer, thicker bars.
enum BrandDetail {
  /// 7 bars: 48 px and up.
  full,

  /// 5 bars: about 20 to 40 px.
  small,

  /// 3 bars: 16 to 18 px (favicons, title bars).
  tiny;

  /// The right detail for an icon [size] pixels wide.
  static BrandDetail forSize(double size) => size <= 18 ? tiny : (size <= 40 ? small : full);
}

/// The "Mirror wave" mark: a voice wave above a softer, shorter reflection,
/// "hear how you really sound". Geometry is on a 1000-unit box.
class BrandArt {
  /// Mark size as a fraction of the canvas, per use.
  static const appIconGlyph = 0.60;
  static const roundedGlyph = 0.58;
  static const macosGlyph = 0.50;

  /// Android adaptive layer: 108dp canvas, launchers show the middle 72dp,
  /// so this fills about 60% of the visible shape.
  static const adaptiveGlyph = 0.42;

  static const _line = 590.0; // the "water line" between wave and reflection

  static ({List<double> heights, double barW, double gap, double halfGap, double echo}) _spec(BrandDetail d) =>
      switch (d) {
        BrandDetail.full => (heights: [150, 280, 420, 520, 380, 250, 130], barW: 72, gap: 46, halfGap: 16, echo: 0.38),
        BrandDetail.small => (heights: [260, 440, 560, 400, 230], barW: 110, gap: 62, halfGap: 22, echo: 0.42),
        BrandDetail.tiny => (heights: [380, 600, 380], barW: 190, gap: 110, halfGap: 40, echo: 0.5),
      };

  /// Paints the mark into [box]: solid bars in [color], the reflection in a
  /// fainter version of it.
  static void paintGlyph(
    Canvas canvas,
    Rect box, {
    Color color = Colors.white,
    BrandDetail detail = BrandDetail.full,
  }) {
    final s = _spec(detail);
    final u = box.width / 1000;
    final total = s.heights.length * s.barW + (s.heights.length - 1) * s.gap;
    final solid = Paint()..color = color;
    final echo = Paint()..color = color.withValues(alpha: color.a * s.echo);
    final r = Radius.circular(s.barW * u / 2);
    var x = (1000 - total) / 2;
    for (final h in s.heights) {
      final top = Rect.fromLTWH(box.left + x * u, box.top + (_line - s.halfGap - h) * u, s.barW * u, h * u);
      canvas.drawRRect(RRect.fromRectAndRadius(top, r), solid);
      final reflection = Rect.fromLTWH(box.left + x * u, box.top + (_line + s.halfGap) * u, s.barW * u, h * 0.55 * u);
      canvas.drawRRect(RRect.fromRectAndRadius(reflection, r), echo);
      x += s.barW + s.gap;
    }
  }

  /// Paints a complete app icon filling [size]. Detail follows the size
  /// unless [detail] is given.
  static void paintAppIcon(
    Canvas canvas,
    Size size, {
    BrandShape shape = BrandShape.square,
    double? glyphScale,
    BrandDetail? detail,
  }) {
    final full = Offset.zero & size;
    final w = size.width;
    final d = detail ?? BrandDetail.forSize(w);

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
    final o = plate.outerRect;
    canvas.drawRect(o, Paint()..shader = Brand.iconGradient.createShader(o));
    // Soft light from the top-left keeps the gradient from looking flat.
    final light = o.topLeft + Offset(o.width * 0.18, o.height * 0.12);
    canvas.drawCircle(
      light,
      o.width * 0.75,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: light, radius: o.width * 0.75)),
    );
    canvas.restore();

    final scale = glyphScale ??
        switch (shape) {
          BrandShape.square => appIconGlyph,
          BrandShape.rounded => switch (d) {
            BrandDetail.tiny => 0.74,
            BrandDetail.small => 0.66,
            BrandDetail.full => roundedGlyph,
          },
          BrandShape.macos => macosGlyph,
        };
    paintGlyph(canvas, glyphBox(o, scale), detail: d);
  }

  /// A square box of [scale] x the area's width, centred (a touch low, as
  /// the solid wave carries more weight than its reflection).
  static Rect glyphBox(Rect area, double scale) {
    final side = area.width * scale;
    return Rect.fromCenter(center: area.center + Offset(0, area.height * 0.02), width: side, height: side);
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
  void paint(Canvas canvas, Size size) => BrandArt.paintAppIcon(canvas, size, shape: BrandShape.rounded);

  @override
  bool shouldRepaint(_IconPainter old) => false;
}

/// Just the mark, in one colour.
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
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    BrandArt.paintGlyph(canvas, Offset.zero & Size.square(side), color: color, detail: BrandDetail.forSize(side));
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.color != color;
}
