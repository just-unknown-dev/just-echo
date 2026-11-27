// Renders every main screen to PNG with real fonts, at phone and desktop
// sizes. Opt-in, because it writes files:
//
//   flutter test test/screenshots_test.dart --update-goldens --dart-define=SCREENSHOTS=true
//
// Images land in build/screenshots/. Also fails on any layout overflow.

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_echo/app/demo_data.dart';
import 'package:just_echo/app/router.dart';
import 'package:just_echo/features/practice/accent_widgets.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/main.dart';

import 'support/cloud_fakes.dart';
import 'support/fakes.dart';
import 'support/screens.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

void main() {
  final outDir = Directory('build/screenshots').absolute.path.replaceAll('\\', '/');

  setUpAll(() async {
    if (!_enabled) return;
    await loadTestFonts();
    installPluginFakes();
  });

  final sizes = <String, (Size, double)>{
    'phone': (const Size(412, 915), 2.0),
    'desktop': (const Size(1280, 820), 1.0),
  };

  for (final MapEntry(key: name, value: (size, dpr)) in sizes.entries) {
    testWidgets('screens: $name', (tester) async {
      tester.view.physicalSize = size * dpr;
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);

      Future<void> shot(String label) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1100));
        // Settles work started by the first frame (e.g. the smart tips
        // device check), so screens show their finished state.
        await tester.pump();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(Uri.file('$outDir/${name}_$label.png')),
        );
      }

      // Onboarding.
      var state = await bootDemoState(onboarded: false);
      await tester.pumpWidget(JustEchoApp(state: state));
      await shot('01_onboarding');
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Next'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
      }
      await shot('01b_onboarding_setup');
      await tester.pumpWidget(const SizedBox());

      // Everything else, with two weeks of sample history.
      state = await bootDemoState(onboarded: true);
      await tester.runAsync(() => DemoData.seed(state));
      await tester.pumpWidget(JustEchoApp(state: state));
      await tester.pump();
      GoRouter router() => GoRouter.of(tester.element(find.byType(Scaffold).first));

      await shot('02_today');
      router().go(Routes.practice);
      await shot('03_practice');
      router().go(Routes.drillLibrary(DrillKind.pronunciation));
      await shot('04_drill_library');
      router().push(Routes.drill('pr-01'));
      await shot('05_drill_pronunciation');
      await tester.tap(find.byType(AccentChip));
      await shot('05b_accent_menu');
      await tester.tap(find.text('Indian English').last);
      // Let the settings write finish before opening the word sheet.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      // The menu applies the choice after it closes; one more frame shows it.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.textContaining('FEB-roo').last);
      await shot('05c_focus_word_india');
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 400));
      router().pop();
      router().push(Routes.drill('pa-01'));
      await shot('06_drill_pacing');
      router().pop();
      router().go(Routes.eli5Picker);
      await shot('07_eli5_picker');
      router().push(Routes.eli5Topic('e5-03'));
      await shot('08_eli5_session');
      router().pop();
      router().push(Routes.journal());
      await shot('09_journal');
      router().pop();
      router().push(Routes.read(id: 'rp-05'));
      await shot('09b_read_aloud');
      router().pop();

      PracticeSession latest(PracticeMode m) => state.sessions.value.firstWhere((s) => s.mode == m);
      router().push(Routes.session(latest(PracticeMode.journal).id!));
      await shot('10_results_journal');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await shot('11_results_journal_scrolled');
      router().pop();
      router().push(Routes.session(latest(PracticeMode.pronunciation).id!));
      await shot('12_results_pronunciation');
      router().pop();
      router().push(Routes.session(latest(PracticeMode.reading).id!));
      await shot('12b_results_reading');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await shot('12c_results_reading_end');
      router().pop();
      router().push(Routes.session(latest(PracticeMode.eli5).id!));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1400));
      await shot('13_results_eli5_coach');
      router().pop();

      router().go(Routes.progress);
      await shot('14_progress');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await shot('15_progress_charts');
      router().go(Routes.history);
      await shot('16_history');
      router().go(Routes.settings);
      await shot('17_settings');

      // Account & sync (optional cloud), with a fake backend.
      await tester.pumpWidget(const SizedBox());
      final auth = FakeCloudAuth();
      state = await bootDemoState(onboarded: true, auth: auth);
      await tester.pumpWidget(JustEchoApp(state: state));
      await tester.pump();
      router().go(Routes.settings);
      await shot('20_settings_signed_out');
      router().push(Routes.account);
      await shot('21_account_sign_in');
      await auth.createAccount('alex@example.com', 'secret1', displayName: 'Alex Rivera');
      await tester.runAsync(() => state.sync!.syncNow());
      router().pop();
      await shot('22_settings_signed_in');

      // Dark theme.
      await state.updateSettings((s) => s.copyWith(themeMode: AppThemeMode.dark));
      router().go(Routes.today);
      await shot('18_today_dark');
      await tester.runAsync(() => DemoData.seed(state));
      router().go(Routes.today);
      await shot('18b_today_dark');
      router().push(Routes.session(latest(PracticeMode.pacing).id!));
      await shot('19_results_pacing_dark');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }, skip: !_enabled);
  }
}
