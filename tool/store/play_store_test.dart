// Renders the Google Play listing graphics from the real app:
//
//   flutter test tool/store/play_store_test.dart
//
// The Play Store kit lives outside the repo, in ../play-store (next to
// this project folder). Also writes the hostable privacy policy and
// account-deletion pages there and to web/ (so they ship with the Flutter
// web build).
//
// Output (fastlane "supply" layout, also fine for uploading by hand):
//   ../play-store/listing/en-IN/images/phoneScreenshots/*.png     1080x1920
//   ../play-store/listing/en-IN/images/sevenInchScreenshots/*.png 1920x1080
//   ../play-store/listing/en-IN/images/tenInchScreenshots/*.png   1920x1080
//   ../play-store/listing/en-IN/images/chromebookScreenshots/*.png 2560x1440
//   ../play-store/listing/en-IN/images/featureGraphic.png         1024x500
//   ../play-store/listing/en-IN/images/icon.png                   512x512
//
// Screenshots and the feature graphic are 24-bit PNGs (no alpha), as Play
// requires. Each screenshot is the live app, with two weeks of demo history,
// inside a device frame with a caption.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_echo/app/app_info.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/app/demo_data.dart';
import 'package:just_echo/app/router.dart';
import 'package:just_echo/core/brand.dart';
import 'package:just_echo/data/content/privacy_policy.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/main.dart';
import 'package:just_echo/services/audio/audio_store.dart';

import '../../test/support/fakes.dart';
import '../../test/support/screens.dart';

const _out = '../play-store/listing/en-IN/images';

/// One device class: final image size, the app's logical screen size, and
/// whether the caption sits above (portrait) or beside (landscape) it.
class _Device {
  const _Device(
    this.folder,
    this.canvas,
    this.screen, {
    required this.portrait,
    required this.bezel,
    required this.radius,
    this.laptop = false,
    this.pixelRatio = 1,
  });
  final String folder;

  /// Layout size of the whole image; the PNG is [canvas] x [pixelRatio].
  final Size canvas;

  /// The app window's logical size.
  final Size screen;
  final bool portrait;
  final double bezel;
  final double radius;

  /// A laptop with a ChromeOS-style window bar and shelf, instead of a
  /// phone or tablet.
  final bool laptop;
  final double pixelRatio;
}

const _phone = _Device('phoneScreenshots', Size(1080, 1920), Size(412, 892), portrait: true, bezel: 12, radius: 46);
const _seven = _Device(
  'sevenInchScreenshots',
  Size(1920, 1080),
  Size(1024, 600),
  portrait: false,
  bezel: 18,
  radius: 30,
);
const _ten = _Device('tenInchScreenshots', Size(1920, 1080), Size(1280, 800), portrait: false, bezel: 20, radius: 32);

/// Chromebook (desktop) screenshots: laid out at 1920x1080 and saved at
/// 2560x1440, so the small desktop UI stays sharp on large screens.
const _chromebook = _Device(
  'chromebookScreenshots',
  Size(1920, 1080),
  Size(1440, 828),
  portrait: false,
  bezel: 16,
  radius: 10,
  laptop: true,
  pixelRatio: 4 / 3,
);

typedef _Caption = ({String title, String sub});

void main() {
  setUpAll(() async {
    await loadTestFonts();
    installPluginFakes();
  });

  testWidgets('phone screenshots', (tester) async {
    final r = await _Rig.start(tester, _phone);
    await r.shot(
      '01_today',
      (title: 'Your 5-minute speaking warm-up', sub: 'A fresh plan every day, built from short drills'),
      () async {
        r.router.go(Routes.today);
      },
    );
    await r.shot(
      '02_read_aloud',
      (title: 'Read aloud, any time', sub: '80 paragraphs set in India, from easy to hard'),
      () async {
        r.router.push(Routes.read(id: 'rp-05'));
      },
    );
    r.router.pop();
    await r.shot(
      '03_pronunciation',
      (title: 'Master the tricky words', sub: 'Listen, echo it back, and see where the stress falls'),
      () async {
        r.router.push(Routes.drill('pr-01'));
      },
    );
    r.router.pop();
    await r.shot(
      '04_pacing',
      (title: 'Speak with rhythm', sub: 'Practise your pauses with famous Indian speeches'),
      () async {
        r.router.push(Routes.drill('pa-01'));
      },
    );
    r.router.pop();
    await r.shot('05_explain', (title: 'Explain it simply', sub: 'Turn a big idea into 60 clear seconds'), () async {
      r.router.push(Routes.eli5Topic('e5-35'));
    });
    r.router.pop();
    await r.shot(
      '06_accent',
      (title: 'Indian, UK or US English', sub: 'Choose the accent for the voice and stress hints'),
      () async {
        r.router.push(Routes.drill('pr-13'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.textContaining('MOH-').last);
      },
    );
    // Close the sheet, then leave the drill.
    r.router.pop();
    await tester.pump(const Duration(milliseconds: 400));
    r.router.pop();
    // The results screen keeps its "Preview analysis" note in view: on a
    // fresh install word feedback is sample text until the optional speech
    // model is downloaded, and the note offers that download.
    await r.shot(
      '07_results',
      (title: 'Hear how you really sound', sub: 'Pace, pauses and freezes, measured from your recording'),
      () async {
        r.router.push(Routes.session(r.latest(PracticeMode.journal).id!));
      },
    );
    r.router.pop();
    await r.shot(
      '08_progress',
      (title: 'Build a daily habit', sub: 'Streaks, minutes practised and progress at a glance'),
      () async {
        r.router.go(Routes.progress);
      },
    );
  });

  for (final device in [_seven, _ten]) {
    testWidgets(device.folder, (tester) async {
      final r = await _Rig.start(tester, device);
      await r.shot(
        '01_today',
        (title: 'Your 5-minute speaking warm-up', sub: 'A fresh plan every day, built from short drills'),
        () async {
          r.router.go(Routes.today);
        },
      );
      await r.shot(
        '02_read_aloud',
        (title: 'Read aloud, any time', sub: '80 paragraphs set in India, from easy to hard'),
        () async {
          r.router.push(Routes.read(id: 'rp-23'));
        },
      );
      r.router.pop();
      await r.shot(
        '03_results',
        (title: 'Hear how you really sound', sub: 'Pace, pauses and freezes, measured from your recording'),
        () async {
          r.router.push(Routes.session(r.latest(PracticeMode.journal).id!));
        },
      );
      r.router.pop();
      await r.shot(
        '04_progress',
        (title: 'Build a daily habit', sub: 'Streaks, minutes practised and progress at a glance'),
        () async {
          r.router.go(Routes.progress);
        },
      );
    });
  }

  test('privacy policy and account deletion pages', () {
    final policy = StringBuffer()..writeln('<p class="muted">Last updated $privacyPolicyUpdated</p>');
    for (final section in privacyPolicy) {
      policy.writeln('<h2>${_esc(section.heading)}</h2>');
      var inList = false;
      for (final p in section.paragraphs) {
        final bullet = p.startsWith('• ');
        if (bullet && !inList) policy.writeln('<ul>');
        if (!bullet && inList) policy.writeln('</ul>');
        inList = bullet;
        policy.writeln(bullet ? '<li>${_linkify(p.substring(2))}</li>' : '<p>${_linkify(p)}</p>');
      }
      if (inList) policy.writeln('</ul>');
    }
    _page('privacy.html', '${AppInfo.name} privacy policy', policy.toString());

    const mail = AppInfo.supportEmail;
    _page('delete-account.html', 'Delete your ${AppInfo.name} account', '''
<p>You can delete your ${AppInfo.name} account and the practice history backed up in it at any time.
You only have an account if you turned on cloud backup; without one, nothing is stored outside your device.</p>
<h2>In the app (fastest)</h2>
<ol>
  <li>Open ${AppInfo.name} and go to <b>Settings</b>.</li>
  <li>Under <b>Account &amp; sync</b>, tap <b>Delete account</b> and confirm.</li>
</ol>
<p>Your account and all of its cloud data are deleted straight away.</p>
<h2>Without the app</h2>
<p>Email <a href="mailto:$mail?subject=Delete%20my%20${Uri.encodeComponent(AppInfo.name)}%20account">$mail</a>
from the address you signed up with, with the subject "Delete my ${AppInfo.name} account".
We'll confirm by email and delete your account and data within 30 days.</p>
<h2>What is deleted</h2>
<ul>
  <li>Your account: email address, name (if you gave one or used Google sign-in) and user ID.</li>
  <li>Everything backed up in it: practice history, scores and analysis, and your synced settings (accent, theme, shadow along).</li>
</ul>
<p>Nothing is kept on our side after deletion. Recordings were never uploaded, so they only exist on your devices:
remove them in the app (<b>Settings &gt; Delete all practice data</b>) or by uninstalling ${AppInfo.name}.</p>
<p class="muted">See also the <a href="privacy.html">privacy policy</a>.</p>
''');
  });

  testWidgets('chromebookScreenshots', (tester) async {
    final r = await _Rig.start(tester, _chromebook);
    await r.shot(
      '01_today',
      (title: 'Your 5-minute speaking warm-up', sub: 'A fresh plan every day, built from short drills'),
      () async {
        r.router.go(Routes.today);
      },
    );
    await r.shot(
      '02_read_aloud',
      (title: 'Read aloud, any time', sub: '80 paragraphs set in India, from easy to hard'),
      () async {
        r.router.push(Routes.read(id: 'rp-58'));
      },
    );
    r.router.pop();
    await r.shot(
      '03_pacing',
      (title: 'Speak with rhythm', sub: 'Practise your pauses with famous Indian speeches'),
      () async {
        r.router.push(Routes.drill('pa-02'));
      },
    );
    r.router.pop();
    await r.shot(
      '04_results',
      (title: 'Hear how you really sound', sub: 'Pace, pauses and freezes, measured from your recording'),
      () async {
        r.router.push(Routes.session(r.latest(PracticeMode.journal).id!));
      },
    );
    r.router.pop();
    await r.shot(
      '05_progress',
      (title: 'Build a daily habit', sub: 'Streaks, minutes practised and progress at a glance'),
      () async {
        r.router.go(Routes.progress);
      },
    );
  });

  testWidgets('feature graphic and icon', (tester) async {
    tester.view
      ..physicalSize = const Size(1024, 500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: const _FeatureGraphic()));
    await tester.pump();
    await _save(tester, key, '$_out/featureGraphic.png');

    // The Play icon is a full-bleed square; Play rounds the corners itself.
    final recorder = ui.PictureRecorder();
    BrandArt.paintAppIcon(Canvas(recorder), const Size(512, 512));
    final png = await tester.runAsync(() async {
      final img = await recorder.endRecording().toImage(512, 512);
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('$_out/icon.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!);
  });
}

/// Drives one device's run: boots demo data, frames the app, captures shots.
class _Rig {
  _Rig._(this.tester, this.device, this.state, this.caption, this.key);

  final WidgetTester tester;
  final _Device device;
  final AppState state;
  final ValueNotifier<_Caption> caption;
  final GlobalKey key;

  static Future<_Rig> start(WidgetTester tester, _Device device) async {
    tester.view
      ..physicalSize = device.canvas * device.pixelRatio
      ..devicePixelRatio = device.pixelRatio;
    addTearDown(tester.view.reset);
    final state = await bootDemoState(onboarded: true, accent: Accent.india, audioStore: _DemoAudioStore());
    await tester.runAsync(() => DemoData.seed(state, audioRefs: true));
    final caption = ValueNotifier<_Caption>((title: '', sub: ''));
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: _StoreFrame(
          device: device,
          caption: caption,
          app: JustEchoApp(state: state),
        ),
      ),
    );
    await tester.pump();
    return _Rig._(tester, device, state, caption, key);
  }

  GoRouter get router => GoRouter.of(tester.element(find.byType(Scaffold).first));

  PracticeSession latest(PracticeMode m) => state.sessions.value.firstWhere((s) => s.mode == m);

  Future<void> shot(String name, _Caption text, Future<void> Function() go) async {
    caption.value = text;
    await go();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await _save(tester, key, '$_out/${device.folder}/$name.png');
  }
}

/// Demo sessions carry made-up recording references; this store reports
/// them as present so the results screen shows its player as it would
/// after a real recording.
class _DemoAudioStore implements AudioStore {
  @override
  bool get persistsAudio => true;
  @override
  Future<bool> exists(String? ref) async => ref != null;
  @override
  Source sourceFor(String ref) => DeviceFileSource(ref);
  @override
  Future<String> newRecordingPath(String key, String extension) async => '$key.$extension';
  @override
  Future<String?> finalize(String? recorderResult) async => recorderResult;
  @override
  Future<void> delete(String? ref) async {}
  @override
  Future<void> deleteAll() async {}
}

/// Branded background, caption, and the app inside a device frame.
class _StoreFrame extends StatelessWidget {
  const _StoreFrame({required this.device, required this.caption, required this.app});
  final _Device device;
  final ValueNotifier<_Caption> caption;
  final Widget app;

  @override
  Widget build(BuildContext context) {
    final captionBlock = ValueListenableBuilder<_Caption>(
      valueListenable: caption,
      builder: (context, c, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: device.portrait ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(
            // A word joiner after each hyphen keeps "warm-up" on one line.
            c.title.replaceAll('-', '-⁠'),
            textAlign: device.portrait ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: device.portrait ? 74 : 68,
              fontWeight: FontWeight.w900,
              height: 1.08,
              letterSpacing: -0.5,
              color: Colors.white,
            ),
          ),
          SizedBox(height: device.portrait ? 22 : 26),
          Text(
            c.sub,
            textAlign: device.portrait ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: device.portrait ? 38 : 34,
              height: 1.3,
              color: Brand.lavender,
            ),
          ),
        ],
      ),
    );

    // Tight constraints from the layout below make FittedBox scale the
    // device up to fill the space.
    final phone = FittedBox(
      alignment: device.portrait ? Alignment.topCenter : Alignment.center,
      child: device.laptop ? _LaptopFrame(device: device, app: app) : _DeviceFrame(device: device, app: app),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: Brand.iconGradient),
        child: Stack(
          children: [
            // Soft light from the top-left, as on the app icon.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.8, -0.9),
                    radius: 1.2,
                    colors: [Colors.white.withValues(alpha: 0.14), Colors.white.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            if (device.portrait)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(70, 100, 70, 80),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 300, child: Center(child: captionBlock)),
                      const SizedBox(height: 50),
                      Expanded(child: phone),
                    ],
                  ),
                ),
              )
            else
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(100, 80, 80, 80),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 540,
                        child: Align(alignment: Alignment.centerLeft, child: captionBlock),
                      ),
                      const SizedBox(width: 60),
                      Expanded(child: phone),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A plain device: dark bezel, rounded screen, status bar and gesture bar.
/// The app lays out at the device's logical screen size.
class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({required this.device, required this.app});
  final _Device device;
  final Widget app;

  @override
  Widget build(BuildContext context) {
    const statusBar = 28.0;
    const gestureBar = 18.0;
    final media = MediaQuery.of(context).copyWith(
      size: device.screen,
      devicePixelRatio: 2.625,
      padding: const EdgeInsets.only(top: statusBar, bottom: gestureBar),
      viewPadding: const EdgeInsets.only(top: statusBar, bottom: gestureBar),
      textScaler: TextScaler.noScaling,
      platformBrightness: Brightness.light,
    );
    return Container(
      padding: EdgeInsets.all(device.bezel),
      decoration: BoxDecoration(
        color: const Color(0xFF15151C),
        borderRadius: BorderRadius.circular(device.radius + device.bezel),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 40, offset: const Offset(0, 18)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(device.radius),
        child: SizedBox.fromSize(
          size: device.screen,
          child: MediaQuery(
            data: media,
            child: Stack(
              children: [
                Positioned.fill(child: app),
                const Positioned(left: 0, right: 0, top: 0, height: statusBar, child: _StatusBar()),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 6,
                  child: Center(
                    child: Container(
                      width: 110,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A laptop: lid with a dark bezel around a maximised app window (ChromeOS
/// style title bar and shelf), on a silver base.
class _LaptopFrame extends StatelessWidget {
  const _LaptopFrame({required this.device, required this.app});
  final _Device device;
  final Widget app;

  static const _titleBar = 34.0;
  static const _shelf = 38.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).copyWith(
      size: device.screen,
      devicePixelRatio: 1.5,
      padding: EdgeInsets.zero,
      viewPadding: EdgeInsets.zero,
      textScaler: TextScaler.noScaling,
      platformBrightness: Brightness.light,
    );
    final lidWidth = device.screen.width + device.bezel * 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(device.bezel, device.bezel + 6, device.bezel, device.bezel),
          decoration: BoxDecoration(
            color: const Color(0xFF15151C),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(device.radius + device.bezel),
              bottom: const Radius.circular(4),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(device.radius / 2),
            child: SizedBox(
              width: device.screen.width,
              child: Column(
                children: [
                  const _WindowBar(height: _titleBar),
                  SizedBox.fromSize(
                    size: device.screen,
                    child: MediaQuery(data: media, child: app),
                  ),
                  const _Shelf(height: _shelf),
                ],
              ),
            ),
          ),
        ),
        // Base, a little wider than the lid, with the opening notch.
        Container(
          width: lidWidth + 140,
          height: 24,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFE2E1E8), Color(0xFFA6A5B0)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3), bottom: Radius.circular(18)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 36, offset: const Offset(0, 16)),
            ],
          ),
          alignment: Alignment.topCenter,
          child: Container(
            width: 200,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF9897A3),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Title bar of a maximised app window.
class _WindowBar extends StatelessWidget {
  const _WindowBar({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF45444F);
    return Container(
      height: height,
      color: const Color(0xFFEAE8F2),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: const Row(
        children: [
          BrandIcon(size: 18),
          SizedBox(width: 10),
          Text(
            'Just Echo',
            style: TextStyle(fontFamily: 'Roboto', fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF1B1B21)),
          ),
          Spacer(),
          Icon(Icons.remove_rounded, size: 18, color: ink),
          SizedBox(width: 22),
          Icon(Icons.crop_square_rounded, size: 15, color: ink),
          SizedBox(width: 22),
          Icon(Icons.close_rounded, size: 18, color: ink),
        ],
      ),
    );
  }
}

/// Desktop shelf: launcher, the running app, and the clock.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    const white = Color(0xFFF3F2F8);
    return Container(
      height: height,
      color: const Color(0xFF1E1D27),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Icon(Icons.radio_button_unchecked_rounded, size: 20, color: white),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandIcon(size: 24),
              const SizedBox(height: 3),
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(color: white, shape: BoxShape.circle),
              ),
            ],
          ),
          const Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_rounded, size: 15, color: white),
                SizedBox(width: 6),
                Icon(Icons.battery_full_rounded, size: 15, color: white),
                SizedBox(width: 10),
                Text(
                  '6:05',
                  style: TextStyle(fontFamily: 'Roboto', fontSize: 13, color: white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF1B1B21);
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          Text(
            '6:05',
            style: TextStyle(fontFamily: 'Roboto', fontSize: 13, fontWeight: FontWeight.w600, color: color),
          ),
          Spacer(),
          Icon(Icons.signal_cellular_alt_rounded, size: 15, color: color),
          SizedBox(width: 4),
          Icon(Icons.wifi_rounded, size: 15, color: color),
          SizedBox(width: 4),
          Icon(Icons.battery_full_rounded, size: 15, color: color),
        ],
      ),
    );
  }
}

/// 1024x500 banner: icon, name, promise, and the four ways to practise.
class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic();

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: Brand.iconGradient),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.7, -0.8),
                  radius: 1.1,
                  colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          // A large, faint mark bleeding off the right edge.
          Positioned(
            right: -60,
            top: 20,
            width: 460,
            height: 460,
            child: CustomPaint(painter: _GlyphPainter(Colors.white.withValues(alpha: 0.07))),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 80),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 190,
                    child: Stack(
                      children: [
                        // BrandIcon draws a rounded plate inset by 4% with a 22% radius.
                        Positioned.fill(
                          child: Container(
                            margin: const EdgeInsets.all(190 * 0.04),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(190 * 0.22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const BrandIcon(size: 190),
                      ],
                    ),
                  ),
                  const SizedBox(width: 54),
                  const Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Just Echo',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 92,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            letterSpacing: -1,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Your pocket speaking coach',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 40,
                            fontWeight: FontWeight.w500,
                            color: Brand.lavender,
                          ),
                        ),
                        SizedBox(height: 26),
                        Text(
                          'Pronunciation  ·  Pacing  ·  Read aloud  ·  Explain it simply',
                          style: TextStyle(fontFamily: 'Roboto', fontSize: 24, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => BrandArt.paintGlyph(canvas, Offset.zero & size, color: color);

  @override
  bool shouldRepaint(_GlyphPainter old) => old.color != color;
}

/// The pages go to the Play kit (outside the repo), and to the Flutter web
/// app's `web/` folder
/// so `flutter build web` ships them on the same Hosting site
/// (just-echo.web.app/privacy.html). Firebase serves real files before the
/// single-page-app rewrite.
const _sites = ['../play-store/site', 'web'];

String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

/// Escapes [s] and turns email addresses and https links into links.
String _linkify(String s) => _esc(s).replaceAllMapped(
  RegExp(r'(https://[^\s<]+[^\s<.,)])|([\w.+-]+@[\w-]+\.[\w.]+[\w])'),
  (m) => m[1] != null ? '<a href="${m[1]}">${m[1]}</a>' : '<a href="mailto:${m[2]}">${m[2]}</a>',
);

/// A small, self-contained page in the app's colours, readable on phones,
/// with a dark theme, written as [file] into every folder in [_sites].
void _page(String file, String title, String body) {
  for (final dir in _sites) {
    _writePage('$dir/$file', title, body);
  }
}

void _writePage(String path, String title, String body) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync('''<!doctype html>
<html lang="en-IN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${_esc(title)}</title>
<style>
  :root { --bg: #F8F7FB; --text: #1B1B21; --muted: #5F5E6B; --accent: #4A42B5; --card: #FFFFFF; --line: #E4E2EE; }
  @media (prefers-color-scheme: dark) {
    :root { --bg: #101018; --text: #E6E4EE; --muted: #A9A7B6; --accent: #B9B3FF; --card: #1A1A24; --line: #2C2B38; }
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--text); font: 17px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
  header { background: linear-gradient(135deg, #6A62E0, #3C3489 55%, #221D57); color: #fff; padding: 40px 16px 32px; }
  header .wrap, main { max-width: 720px; margin: 0 auto; }
  header p { margin: 0 0 6px; color: #C9C5F7; font-weight: 600; letter-spacing: .02em; }
  h1 { margin: 0; font-size: clamp(26px, 6vw, 36px); line-height: 1.2; }
  main { padding: 8px 16px 48px; }
  h2 { font-size: 20px; margin: 32px 0 8px; }
  a { color: var(--accent); }
  ul, ol { padding-left: 22px; }
  li { margin: 6px 0; }
  .muted { color: var(--muted); font-size: 15px; }
  footer { max-width: 720px; margin: 0 auto; padding: 0 16px 40px; color: var(--muted); font-size: 14px; border-top: 1px solid var(--line); padding-top: 16px; }
</style>
</head>
<body>
<header><div class="wrap"><p>${_esc(AppInfo.name)}</p><h1>${_esc(title)}</h1></div></header>
<main>
$body
</main>
<footer>${_esc(AppInfo.developer)} · <a href="mailto:${AppInfo.supportEmail}">${AppInfo.supportEmail}</a></footer>
</body>
</html>
''');
}

/// Captures the boundary at [key] and writes it as a 24-bit PNG.
Future<void> _save(WidgetTester tester, GlobalKey key, String path) async {
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final png = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
    final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    return _encodeRgbPng(rgba.buffer.asUint8List(), image.width, image.height);
  });
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!);
}

/// Minimal PNG encoder: 8-bit RGB, no alpha (colour type 2).
Uint8List _encodeRgbPng(Uint8List rgba, int w, int h) {
  final raw = Uint8List(h * (1 + w * 3));
  var o = 0;
  for (var y = 0; y < h; y++) {
    raw[o++] = 0; // filter: none
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      raw[o++] = rgba[i];
      raw[o++] = rgba[i + 1];
      raw[o++] = rgba[i + 2];
    }
  }
  final out = BytesBuilder()..add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = Uint8List.fromList([...type.codeUnits, ...data]);
    out
      ..add(_u32(data.length))
      ..add(body)
      ..add(_u32(_crc32(body)));
  }

  chunk('IHDR', [..._u32(w), ..._u32(h), 8, 2, 0, 0, 0]);
  chunk('IDAT', ZLibEncoder(level: 9).convert(raw));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _u32(int v) => [(v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF];

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
