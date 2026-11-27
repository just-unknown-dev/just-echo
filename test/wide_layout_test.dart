// The main screens at desktop and phone sizes, with two weeks of history:
// wide windows get the labelled sidebar and two columns, phones keep one
// column and the bottom bar, and nothing overflows at either size. (The
// test font is wider than real fonts, so this errs on the tight side.)

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_echo/app/demo_data.dart';
import 'package:just_echo/app/router.dart';
import 'package:just_echo/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/screens.dart';

void main() {
  setUp(installPluginFakes);

  Future<GoRouter Function()> boot(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await bootDemoState(onboarded: true);
    await tester.runAsync(() => DemoData.seed(state));
    await tester.pumpWidget(JustEchoApp(state: state));
    await tester.pumpAndSettle();
    return () => GoRouter.of(tester.element(find.byType(Scaffold).first));
  }

  Future<void> open(WidgetTester tester, GoRouter Function() router, String route) async {
    router().go(route);
    await tester.pumpAndSettle();
  }

  testWidgets('desktop: labelled sidebar and two-column pages', (tester) async {
    final router = await boot(tester, const Size(1280, 820));

    // Sidebar: name, labels beside icons, streak and warm-up.
    expect(find.text('Just Echo'), findsOneWidget);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended, isTrue);
    expect(find.textContaining('-day streak'), findsOneWidget);
    expect(find.textContaining("Today's warm-up"), findsWidgets);

    // Today: the week summary only appears in the side column.
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Quick practice'), findsOneWidget);

    await open(tester, router, Routes.progress);
    expect(find.text('Score'), findsOneWidget, reason: 'charts sit beside the streak, already in view');

    await open(tester, router, Routes.settings);
    expect(find.text('Coaching engine'), findsOneWidget, reason: 'in the second column, already in view');

    await open(tester, router, Routes.history);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Recovery coach'), findsOneWidget, reason: 'coaching beside the score');
  });

  Future<void> startOnboarding(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await bootDemoState(onboarded: false);
    await tester.pumpWidget(JustEchoApp(state: state));
    // The logo's echo rings animate forever, so pump rather than settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tapAndSettle(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('desktop onboarding: a two-pane card you can step back through', (tester) async {
    await startOnboarding(tester, const Size(1280, 820));
    expect(find.text('Hear how you really sound'), findsOneWidget);
    expect(find.text('Back'), findsNothing, reason: 'nothing to go back to on the first step');

    await tapAndSettle(tester, 'Next');
    expect(find.text('Five minutes a day'), findsOneWidget);
    // The practice modes are art in the side panel, beside the text.
    expect(find.text('Pronunciation Echo'), findsOneWidget);

    await tapAndSettle(tester, 'Next');
    expect(find.text('Set up your coach'), findsOneWidget);
    expect(find.textContaining('No account needed'), findsOneWidget);
    expect(find.text('Your daily voice gym'), findsOneWidget);

    await tapAndSettle(tester, 'Back');
    expect(find.text('Next'), findsOneWidget, reason: 'back on the second step');
  });

  testWidgets('phone onboarding keeps the swipeable single column', (tester) async {
    await startOnboarding(tester, const Size(412, 915));
    await tapAndSettle(tester, 'Next');
    expect(find.text('Back'), findsNothing, reason: 'phones swipe back');
    expect(find.text('Your daily voice gym'), findsNothing);
  });

  testWidgets('narrow desktop: compact rail, one column', (tester) async {
    await boot(tester, const Size(900, 820));
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended, isFalse);
    expect(find.text('This week'), findsNothing);
  });

  testWidgets('phone: bottom bar and the original single column', (tester) async {
    final router = await boot(tester, const Size(412, 915));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('This week'), findsNothing);

    // Laid out without overflowing.
    await open(tester, router, Routes.progress);
    await open(tester, router, Routes.settings);
    await open(tester, router, Routes.history);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Highlight reel'), findsOneWidget);
  });
}
