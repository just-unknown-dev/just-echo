import 'package:go_router/go_router.dart';

import '../data/models/content.dart';
import '../features/account/account_screen.dart';
import '../features/eli5/eli5_picker_screen.dart';
import '../features/eli5/eli5_session_screen.dart';
import '../features/journal/journal_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/practice/drill_library_screen.dart';
import '../features/practice/drill_session_screen.dart';
import '../features/practice/practice_screen.dart';
import '../features/practice/read_aloud_screen.dart';
import '../features/progress/history_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/results/results_screen.dart';
import '../features/settings/privacy_policy_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/voices_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/today/today_screen.dart';
import 'app_state.dart';

/// Route paths, so screens don't hand-build strings.
class Routes {
  static const welcome = '/welcome';
  static const today = '/today';
  static const practice = '/practice';
  static const progress = '/progress';
  static const history = '/progress/history';
  static const settings = '/settings';
  static const account = '/account';
  static const privacy = '/privacy';
  static const voices = '/voices';

  static String drillLibrary(DrillKind kind) => '/practice/drills/${kind.name}';
  static const eli5Picker = '/practice/eli5';
  static String drill(String id) => '/drill/$id';
  static String eli5Topic(String id) => '/eli5/session?topic=$id';
  static String eli5Custom(String title, {List<String> jargon = const []}) => Uri(
    path: '/eli5/session',
    queryParameters: {'title': title, if (jargon.isNotEmpty) 'jargon': jargon.join('|')},
  ).toString();
  static String journal({String? promptId}) =>
      promptId == null ? '/journal' : '/journal?prompt=$promptId';
  static String session(int id) => '/session/$id';

  /// Read aloud: a random paragraph, or a specific one to try again.
  static String read({String? id}) => id == null ? '/read' : '/read?id=$id';
}

GoRouter buildRouter(AppState state) => GoRouter(
  initialLocation: Routes.today,
  refreshListenable: state.settings,
  redirect: (context, st) {
    final onboarded = state.settings.value.onboardingDone;
    final atWelcome = st.matchedLocation == Routes.welcome;
    if (!onboarded && !atWelcome) return Routes.welcome;
    if (onboarded && atWelcome) return Routes.today;
    return null;
  },
  routes: [
    GoRoute(path: Routes.welcome, builder: (_, _) => const OnboardingScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, st, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.today, builder: (_, _) => const TodayScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: Routes.practice,
            builder: (_, _) => const PracticeScreen(),
            routes: [
              GoRoute(
                path: 'drills/:kind',
                builder: (_, st) => DrillLibraryScreen(
                  kind: st.pathParameters['kind'] == 'pacing' ? DrillKind.pacing : DrillKind.pronunciation,
                ),
              ),
              GoRoute(path: 'eli5', builder: (_, _) => const Eli5PickerScreen()),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: Routes.progress,
            builder: (_, _) => const ProgressScreen(),
            routes: [GoRoute(path: 'history', builder: (_, _) => const HistoryScreen())],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
        ]),
      ],
    ),
    // Full-screen screens above the tab bar.
    GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
    GoRoute(path: Routes.privacy, builder: (_, _) => const PrivacyPolicyScreen()),
    GoRoute(path: Routes.voices, builder: (_, _) => const VoicesScreen()),
    GoRoute(
      path: '/drill/:id',
      builder: (_, st) => DrillSessionScreen(drillId: st.pathParameters['id']!),
    ),
    GoRoute(
      path: '/eli5/session',
      builder: (_, st) {
        final q = st.uri.queryParameters;
        return Eli5SessionScreen(
          topicId: q['topic'],
          customTitle: q['title'],
          customJargon: (q['jargon'] ?? '').split('|').where((s) => s.isNotEmpty).toList(),
        );
      },
    ),
    GoRoute(
      path: '/journal',
      builder: (_, st) => JournalScreen(promptId: st.uri.queryParameters['prompt']),
    ),
    GoRoute(
      path: '/read',
      builder: (_, st) => ReadAloudScreen(paragraphId: st.uri.queryParameters['id']),
    ),
    GoRoute(
      path: '/session/:id',
      builder: (_, st) => ResultsScreen(sessionId: int.tryParse(st.pathParameters['id']!) ?? -1),
    ),
  ],
);
