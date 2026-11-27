import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import 'app/app_state.dart';
import 'app/router.dart';
import 'app/services.dart';
import 'core/theme.dart';
import 'data/models/settings.dart';

Future<void> main() async {
  // Web: clean URLs (/today, not /#/today). Does nothing on other platforms.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  final state = await registerServices();
  await state.load();
  runApp(JustEchoApp(state: state));
  // Optional cloud connects after the app is on screen.
  unawaited(connectCloud(state));
}

class JustEchoApp extends StatefulWidget {
  const JustEchoApp({super.key, required this.state});

  final AppState state;

  @override
  State<JustEchoApp> createState() => _JustEchoAppState();
}

class _JustEchoAppState extends State<JustEchoApp> with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter(widget.state);

  /// Desktop: frees the smart tips model before the app quits.
  late final AppLifecycleListener _exitListener;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _exitListener = AppLifecycleListener(onExitRequested: () async {
      await widget.state.smartTips?.dispose();
      return AppExitResponse.exit;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitListener.dispose();
    _router.dispose();
    super.dispose();
  }

  static bool get _isPhone =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.state.onResume();
    if (state == AppLifecycleState.paused && _isPhone) widget.state.onPause();
  }

  @override
  Widget build(BuildContext context) => SignalBuilder<AppSettings>(
    signal: widget.state.settings,
    builder: (context, settings, _) => MaterialApp.router(
      title: 'Just Echo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (settings.themeMode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      },
      routerConfig: _router,
    ),
  );
}
