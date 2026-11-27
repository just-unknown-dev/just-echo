import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/core/theme.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/features/results/results_screen.dart';
import 'package:just_echo/features/settings/smart_tips_tile.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/coach/smart/coach_model.dart';
import 'package:just_echo/services/coach/smart/device_check.dart';
import 'package:just_echo/services/coach/smart/smart_tips_service.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/screens.dart';
import 'support/takes.dart';

/// The smart tips model, downloadable on request.
class FakeCoachModel implements ModelManager<CoachModelSpec> {
  FakeCoachModel({bool installed = false})
    : status = Signal(ModelStatus(installed ? ModelPhase.installed : ModelPhase.absent,
          totalBytes: CoachModelCatalog.recommended.totalBytes)),
      _installed = installed;

  @override
  CoachModelSpec get spec => CoachModelCatalog.recommended;

  @override
  final Signal<ModelStatus> status;

  bool _installed;
  var downloads = 0;

  @override
  String? get installedDir => _installed ? '/models' : null;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> download() async {
    downloads++;
    _installed = true;
    status.value = ModelStatus(ModelPhase.installed, receivedBytes: spec.totalBytes, totalBytes: spec.totalBytes);
  }

  @override
  void pause() {}

  @override
  Future<void> remove() async {
    _installed = false;
    status.value = ModelStatus(ModelPhase.absent, totalBytes: spec.totalBytes);
  }
}

const _mib = 1024 * 1024;

Future<(AppState, FakeCoachModel)> boot(
  DeviceSpecs specs, {
  bool installed = false,
  Future<DeviceSpecs> Function()? readSpecs,
}) async {
  final model = FakeCoachModel(installed: installed);
  final state = AppState(
    sessionRepo: InMemorySessionRepository(),
    settingsRepo: InMemorySettingsRepository(const AppSettings(onboardingDone: true)),
    audioStore: AudioStore(),
    analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
    reminders: ReminderService(),
    smartTips: SmartTipsService(
      model: model,
      generator: (_) => throw UnsupportedError('not in UI tests'),
      readSpecs: readSpecs ?? () async => specs,
    ),
  );
  await state.load();
  return (state, model);
}

Future<void> showTile(WidgetTester tester, AppState state) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: SingleChildScrollView(child: SmartTipsTile(state: state))),
  ));
  await tester.pumpAndSettle();
}

FilledButton downloadButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Download (1.3 GB)'));

void main() {
  group('Smart tips in Settings', () {
    testWidgets('a low-memory phone sees why, and cannot download', (tester) async {
      final (state, model) = await boot(const DeviceSpecs(ramBytes: 2800 * _mib, freeStorageBytes: 20000000000));
      await showTile(tester, state);

      expect(find.text("This device can't run smart tips"), findsOneWidget);
      expect(find.textContaining('This device has 3 GB of memory (RAM)'), findsOneWidget);
      expect(find.textContaining('at least 4 GB of memory'), findsOneWidget);
      expect(find.textContaining('This device: 3 GB of memory, 20 GB free storage.'), findsOneWidget);
      expect(find.text('Check again'), findsNothing, reason: 'memory cannot be freed up');
      expect(downloadButton(tester).onPressed, isNull);

      await tester.tap(find.text('Download (1.3 GB)'));
      await tester.pumpAndSettle();
      expect(model.downloads, 0);
    });

    testWidgets('a full phone is told how much to free, and can check again', (tester) async {
      var free = 500000000;
      final (state, _) = await boot(const DeviceSpecs(), readSpecs: () async => DeviceSpecs(ramBytes: 8 << 30, freeStorageBytes: free));
      await showTile(tester, state);

      expect(find.text('Not enough free storage'), findsOneWidget);
      expect(find.textContaining('Free up 1.3 GB'), findsOneWidget);
      expect(downloadButton(tester).onPressed, isNull);

      free = 30000000000;
      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();
      expect(find.text('Not enough free storage'), findsNothing);
      expect(downloadButton(tester).onPressed, isNotNull);
    });

    testWidgets('a 4 GB phone is warned it may be slow, but can download', (tester) async {
      final (state, _) = await boot(const DeviceSpecs(ramBytes: 3700 * _mib, freeStorageBytes: 20000000000));
      await showTile(tester, state);
      expect(find.text('May be slow on this device'), findsOneWidget);
      expect(downloadButton(tester).onPressed, isNotNull);
    });

    testWidgets('a capable device downloads after confirming, and smart tips turn on', (tester) async {
      final (state, model) = await boot(const DeviceSpecs(ramBytes: 8 << 30, freeStorageBytes: 20000000000));
      await showTile(tester, state);
      expect(find.text('May be slow on this device'), findsNothing);
      expect(find.text("This device can't run smart tips"), findsNothing);

      await tester.tap(find.text('Download (1.3 GB)'));
      await tester.pumpAndSettle();
      expect(find.text('Download smart tips?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Download (1.3 GB)').last);
      await tester.pumpAndSettle();

      expect(model.downloads, 1);
      expect(state.settings.value.smartTips, isTrue);
      expect(state.smartTipsOn, isTrue);
      expect(find.byType(Switch), findsOneWidget);
      expect(find.text('Needs the speech model'), findsOneWidget, reason: 'no speech model in this test');

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(state.settings.value.smartTips, isFalse);
    });
  });

  group('Personal tips on the results screen', () {
    setUp(installPluginFakes);

    Future<int> addTake(AppState state, {List<CoachTip> smart = const [], String? by}) async {
      final take = await vaccinesTake();
      final saved = await state.sessionRepo.save(take.copyWith(
        analysis: take.analysis!.copyWith(smartTips: smart, smartTipsBy: by),
      ));
      await state.reloadSessions();
      return saved.id!;
    }

    Future<void> showResults(WidgetTester tester, int id) async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: ResultsScreen(sessionId: id)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Recovery coach'), 300);
    }

    testWidgets('shows written tips with the words they are about', (tester) async {
      final state = await bootDemoState(onboarded: true);
      final id = await addTake(state, by: 'Qwen3.5 2B', smart: const [
        CoachTip(
          kind: TipKind.jargon,
          title: 'Make the dead germ friendlier',
          body: 'A dead germ sounds scary to a child.',
          quote: 'the doctor puts in a weak or dead version of the germ',
          phrases: ['The doctor gives your body a sleepy germ to practise on.'],
          atMs: 15880,
        ),
      ]);
      await showResults(tester, id);

      expect(find.text('Personal tips'), findsOneWidget);
      expect(find.text('SMART TIP'), findsOneWidget);
      expect(find.text('You said'), findsOneWidget);
      expect(find.text('"the doctor puts in a weak or dead version of the germ"'), findsOneWidget);
      expect(find.textContaining('Written on this device by Qwen3.5 2B'), findsOneWidget);
    });

    testWidgets('shows progress while the model writes', (tester) async {
      final state = await bootDemoState(onboarded: true);
      final id = await addTake(state);
      state.smartTips!.jobs.value = {id: const SmartTipsJob(SmartTipsPhase.running)};
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: ResultsScreen(sessionId: id)));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Writing personal tips…'), 300);
      expect(find.text('Writing personal tips…'), findsOneWidget);
    });

    testWidgets('stays out of the way when smart tips are not set up', (tester) async {
      final state = await bootDemoState(onboarded: true);
      final id = await addTake(state);
      await showResults(tester, id);
      expect(find.text('Personal tips'), findsNothing);
    });
  });
}
