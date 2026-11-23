// Renders brand images from lib/core/brand.dart.
//
//   flutter test tool/brand/render_brand_test.dart
//   dart run flutter_launcher_icons          (Android + iOS)
//   dart run flutter_native_splash:create    (launch screens)
//
// Output:
//   assets/branding/*.png   inputs for the icon and splash generators
//                           (not bundled into the app)
//   macos AppIcon set       written directly, so small sizes use the
//   windows app_icon.ico    simplified 5- and 3-bar marks
//   web favicon + PWA icons
//   build/brand_preview.png review sheet

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/core/brand.dart';

typedef Painter = void Function(Canvas c, Size s);

Future<ui.Image> _image(int w, int h, Painter paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder), Size(w.toDouble(), h.toDouble()));
  return recorder.endRecording().toImage(w, h);
}

Future<Uint8List> _png(int w, int h, Painter paint) async {
  final image = await _image(w, h, paint);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<void> _write(String path, int w, int h, Painter paint) async {
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(await _png(w, h, paint));
}

void _glyph(Canvas c, Size s, double scale, Color color, {BrandDetail detail = BrandDetail.full}) =>
    BrandArt.paintGlyph(c, BrandArt.glyphBox(Offset.zero & s, scale), color: color, detail: detail);

/// A Windows .ico: 32-bit DIB entries for small sizes (widest compatibility)
/// and a PNG entry for 256 px.
Future<Uint8List> _ico(List<int> sizes, Painter Function(int size) painter) async {
  final entries = <(int, Uint8List)>[];
  for (final size in sizes) {
    if (size >= 256) {
      entries.add((size, await _png(size, size, painter(size))));
      continue;
    }
    final img = await _image(size, size, painter(size));
    final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    final maskRow = ((size + 31) ~/ 32) * 4;
    final dib = ByteData(40 + size * size * 4 + maskRow * size);
    dib
      ..setUint32(0, 40, Endian.little)
      ..setInt32(4, size, Endian.little)
      ..setInt32(8, size * 2, Endian.little) // colour + mask
      ..setUint16(12, 1, Endian.little)
      ..setUint16(14, 32, Endian.little);
    var o = 40;
    for (var y = size - 1; y >= 0; y--) {
      for (var x = 0; x < size; x++) {
        final i = (y * size + x) * 4;
        dib
          ..setUint8(o++, rgba.getUint8(i + 2))
          ..setUint8(o++, rgba.getUint8(i + 1))
          ..setUint8(o++, rgba.getUint8(i))
          ..setUint8(o++, rgba.getUint8(i + 3));
      }
    }
    entries.add((size, dib.buffer.asUint8List())); // AND mask left as zeros
  }
  final out = BytesBuilder();
  final header = ByteData(6)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, entries.length, Endian.little);
  out.add(header.buffer.asUint8List());
  var offset = 6 + 16 * entries.length;
  for (final (size, data) in entries) {
    final e = ByteData(16)
      ..setUint8(0, size >= 256 ? 0 : size)
      ..setUint8(1, size >= 256 ? 0 : size)
      ..setUint16(4, 1, Endian.little)
      ..setUint16(6, 32, Endian.little)
      ..setUint32(8, data.length, Endian.little)
      ..setUint32(12, offset, Endian.little);
    out.add(e.buffer.asUint8List());
    offset += data.length;
  }
  for (final (_, data) in entries) {
    out.add(data);
  }
  return out.toBytes();
}

void main() {
  const out = 'assets/branding';

  testWidgets('render brand assets', (tester) async {
    await tester.runAsync(() async {
      // App icon sources.
      await _write('$out/icon_square.png', 1024, 1024, (c, s) => BrandArt.paintAppIcon(c, s));
      await _write('$out/icon_rounded.png', 1024, 1024, (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded));
      await _write('$out/icon_macos.png', 1024, 1024, (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.macos));

      // Android adaptive + themed (monochrome) layers.
      await _write('$out/adaptive_background.png', 1024, 1024, (c, s) {
        final r = Offset.zero & s;
        c.drawRect(r, Paint()..shader = Brand.iconGradient.createShader(r));
      });
      await _write('$out/adaptive_foreground.png', 1024, 1024, (c, s) => _glyph(c, s, BrandArt.adaptiveGlyph, Colors.white));
      await _write('$out/adaptive_monochrome.png', 1024, 1024, (c, s) => _glyph(c, s, BrandArt.adaptiveGlyph, Colors.white));

      // iOS 18 dark and tinted variants (transparent background).
      await _write('$out/ios_dark.png', 1024, 1024, (c, s) => _glyph(c, s, BrandArt.appIconGlyph, Brand.lavender));
      await _write('$out/ios_tinted.png', 1024, 1024, (c, s) => _glyph(c, s, BrandArt.appIconGlyph, Colors.white));

      // Launch screens: classic (4x density) and Android 12 (fits a 768 px circle).
      await _write('$out/splash_logo.png', 480, 480, (c, s) => _glyph(c, s, 0.92, Colors.white));
      await _write('$out/splash_logo_dark.png', 480, 480, (c, s) => _glyph(c, s, 0.92, Brand.lavender));
      await _write('$out/splash_android12.png', 1152, 1152, (c, s) => _glyph(c, s, 0.62, Colors.white));
      await _write('$out/splash_android12_dark.png', 1152, 1152, (c, s) => _glyph(c, s, 0.62, Brand.lavender));

      // Web: favicon uses the 3-bar mark so it stays crisp at 16 px; PWA
      // icons rounded; maskable icons full bleed.
      await _write('web/favicon.png', 48, 48,
          (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded, detail: BrandDetail.tiny));
      for (final size in [192, 512]) {
        await _write('web/icons/Icon-$size.png', size, size, (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded));
        await _write('web/icons/Icon-maskable-$size.png', size, size, (c, s) => BrandArt.paintAppIcon(c, s));
      }

      // macOS icon set (names match AppIcon.appiconset/Contents.json).
      const macDir = 'macos/Runner/Assets.xcassets/AppIcon.appiconset';
      for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
        await _write('$macDir/app_icon_$size.png', size, size,
            (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.macos, glyphScale: size <= 32 ? 0.62 : null));
      }

      // Windows .ico with hand-tuned small sizes.
      File('windows/runner/resources/app_icon.ico').writeAsBytesSync(await _ico(
        [16, 20, 24, 32, 40, 48, 64, 256],
        (size) => (c, s) => BrandArt.paintAppIcon(c, s, shape: BrandShape.rounded),
      ));

      // Review sheet.
      await _write('build/brand_preview.png', 1400, 760, _preview);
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
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x0, 40, 300, 300), const Radius.circular(68)));
    icon(Offset(x0, 40), 300, BrandShape.square);
    c.restore();
    icon(Offset(x0 + 330, 30), 320, BrandShape.macos);
    var x = x0;
    for (final size in [128.0, 64.0, 48.0, 32.0, 24.0, 16.0]) {
      icon(Offset(x, 420 + (128 - size) / 2), size, BrandShape.rounded);
      x += size + 28;
    }
    final circle = Rect.fromLTWH(x0, 590, 140, 140);
    c.save();
    c.clipPath(Path()..addOval(circle));
    c.drawRect(circle, Paint()..shader = Brand.iconGradient.createShader(circle));
    BrandArt.paintGlyph(c, BrandArt.glyphBox(circle.inflate(140 * 18 / 72), BrandArt.adaptiveGlyph));
    c.restore();
    BrandArt.paintGlyph(c, Rect.fromLTWH(x0 + 180, 600, 120, 120), color: side == 0 ? Brand.indigo : Brand.lavender);
  }
}
