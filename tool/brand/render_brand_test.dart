// Renders the brand source images from lib/core/brand.dart.
//
//   flutter test tool/brand/render_brand_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
//
// Output: assets/branding/*.png (inputs for the icon and splash generators,
// not bundled into the app) and the web favicon, PWA and maskable icons.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/core/brand.dart';

Future<void> _render(String path, int w, int h, void Function(Canvas c, Size s) paint) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas, Size(w.toDouble(), h.toDouble()));
  final image = await recorder.endRecording().toImage(w, h);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(png!.buffer.asUint8List());
}

void _glyph(Canvas c, Size s, double scale, Color color) =>
    BrandArt.paintGlyph(c, BrandArt.glyphBox(Offset.zero & s, scale), color: color);

void main() {
  const out = 'assets/branding';
  const mintGlyph = Color(0xFF5EEAD4);

  testWidgets('render brand assets', (tester) async {
    await tester.runAsync(() async {
      // App icons.
      await _render('$out/icon_square.png', 1024, 1024,
          (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.square));
      await _render('$out/icon_rounded.png', 1024, 1024,
          (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded));
      await _render('$out/icon_macos.png', 1024, 1024,
          (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.macos));

      // Android adaptive + themed (monochrome) layers.
      await _render('$out/adaptive_background.png', 1024, 1024, (c, s) {
        final r = Offset.zero & s;
        c.drawRect(r, Paint()..shader = Brand.iconGradient.createShader(r));
      });
      await _render('$out/adaptive_foreground.png', 1024, 1024,
          (c, s) => _glyph(c, s, BrandArt.adaptiveGlyph, Colors.white));
      await _render('$out/adaptive_monochrome.png', 1024, 1024,
          (c, s) => _glyph(c, s, BrandArt.adaptiveGlyph, Colors.white));

      // iOS 18 dark and tinted variants (transparent background).
      await _render('$out/ios_dark.png', 1024, 1024,
          (c, s) => _glyph(c, s, BrandArt.appIconGlyph, mintGlyph));
      await _render('$out/ios_tinted.png', 1024, 1024,
          (c, s) => _glyph(c, s, BrandArt.appIconGlyph, Colors.white));

      // Splash logos: classic (4x density) and Android 12 (fits a 768px circle).
      await _render('$out/splash_logo.png', 480, 480, (c, s) => _glyph(c, s, 0.92, Colors.white));
      await _render('$out/splash_logo_dark.png', 480, 480, (c, s) => _glyph(c, s, 0.92, mintGlyph));
      await _render('$out/splash_android12.png', 1152, 1152, (c, s) => _glyph(c, s, 0.54, Colors.white));
      await _render('$out/splash_android12_dark.png', 1152, 1152, (c, s) => _glyph(c, s, 0.54, mintGlyph));

      // Web: favicon and PWA icons (rounded), maskable icons (full bleed, the
      // browser applies its own mask).
      await _render('web/favicon.png', 64, 64, (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded));
      for (final size in [192, 512]) {
        await _render('web/icons/Icon-$size.png', size, size,
            (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded));
        await _render('web/icons/Icon-maskable-$size.png', size, size,
            (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.square));
      }

      // Preview sheet for review.
      await _render('build/brand_preview.png', 1400, 760, _preview);
    });
  });
}

void _preview(Canvas c, Size s) {
  final half = Rect.fromLTWH(0, 0, s.width / 2, s.height);
  c.drawRect(half, Paint()..color = Brand.paper);
  c.drawRect(half.shift(Offset(s.width / 2, 0)), Paint()..color = Brand.ink);

  void icon(Offset at, double size, BrandShape shape) {
    c.save();
    c.translate(at.dx, at.dy);
    BrandArt.paintAppIcon(c, Size.square(size), shape: shape);
    c.restore();
  }

  for (var side = 0; side < 2; side++) {
    final x0 = side * s.width / 2 + 40;
    // Phone-style masked icon (squircle-ish), large.
    c.save();
    final big = RRect.fromRectAndRadius(Rect.fromLTWH(x0, 40, 300, 300), const Radius.circular(68));
    c.clipRRect(big);
    icon(Offset(x0, 40), 300, BrandShape.square);
    c.restore();
    // macOS and rounded.
    icon(Offset(x0 + 330, 30), 320, BrandShape.macos);
    // Small sizes, as on a taskbar or tab.
    var x = x0;
    for (final size in [128.0, 64.0, 48.0, 32.0, 24.0, 16.0]) {
      icon(Offset(x, 420 + (128 - size) / 2), size, BrandShape.rounded);
      x += size + 28;
    }
    // Adaptive icon in a circle mask, and the glyph alone.
    c.save();
    final circle = Path()..addOval(Rect.fromLTWH(x0, 590, 140, 140));
    c.clipPath(circle);
    c.drawRect(Rect.fromLTWH(x0, 590, 140, 140), Paint()..shader = Brand.iconGradient.createShader(Rect.fromLTWH(x0, 590, 140, 140)));
    BrandArt.paintGlyph(c, BrandArt.glyphBox(Rect.fromLTWH(x0, 590, 140, 140), BrandArt.adaptiveGlyph / 0.75));
    c.restore();
    BrandArt.paintGlyph(
      c,
      Rect.fromLTWH(x0 + 180, 600, 120, 120),
      color: side == 0 ? Brand.teal : const Color(0xFF5EEAD4),
    );
  }
}
