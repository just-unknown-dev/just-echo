import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/audio/recording_controller.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/coach/smart/coach_model.dart';
import 'package:just_echo/services/coach/smart/device_check.dart';
import 'package:just_echo/services/coach/smart/smart_tips_prompt.dart';
import 'package:just_echo/services/coach/smart/smart_tips_service.dart';
import 'package:just_echo/services/coach/smart/text_generator.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import 'support/takes.dart';

/// The smart tips model, already downloaded.
class InstalledCoachModel implements ModelManager<CoachModelSpec> {
  @override
  CoachModelSpec get spec => CoachModelCatalog.recommended;

  @override
  late final status = Signal(ModelStatus(ModelPhase.installed, receivedBytes: spec.totalBytes, totalBytes: spec.totalBytes));

  bool removed = false;

  @override
  String? get installedDir => removed ? null : '/models/${spec.id}';

  @override
  Future<void> refresh() async {}

  @override
  Future<void> download() async {}

  @override
  void pause() {}

  @override
  Future<void> remove() async {
    removed = true;
    status.value = ModelStatus(ModelPhase.absent, totalBytes: spec.totalBytes);
  }
}

/// Answers from a script of replies; a held reply waits for [release] or
/// [cancel], like a model mid-generation.
class FakeGenerator implements TextGenerator {
  FakeGenerator(this.replies);

  final List<Future<Map<String, dynamic>> Function(FakeGenerator g)> replies;
  var calls = 0;
  var unloads = 0;
  final seeds = <int?>[];
  Completer<Map<String, dynamic>>? _held;

  @override
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String user,
    required Map<String, dynamic> schema,
    required int maxTokens,
    int? seed,
  }) {
    seeds.add(seed);
    final reply = replies[calls < replies.length ? calls : replies.length - 1];
    calls++;
    return reply(this);
  }

  Future<Map<String, dynamic>> hold() => (_held = Completer()).future;

  bool get holding => _held != null && !_held!.isCompleted;

  void release(Map<String, dynamic> json) => _held!.complete(json);

  @override
  void cancel() {
    final h = _held;
    if (h != null && !h.isCompleted) h.completeError(const GenerationCancelled());
  }

  @override
  Future<void> unload() async => unloads++;
}

/// A good answer for [vaccinesTake].
const goodReply = <String, dynamic>{
  'improve': {
    'kind': 'simple words',
    'said': 'the doctor puts in a weak or dead version of the germ',
    'better': 'The doctor gives your body a sleepy germ to practise on.',
    'title': 'Make the dead germ friendlier',
    'body': 'A dead germ sounds scary to a child. A sleepy germ keeps the idea and loses the fright.',
  },
  'praise': {
    'said': 'a practice test for your body',
    'title': 'Your practice test comparison works',
    'body': 'Every child knows what a practice test is, so the idea lands straight away.',
  },
};

Map<String, dynamic> withImprove(Map<String, dynamic> changes) => {
  ...goodReply,
  'improve': {...goodReply['improve'] as Map<String, dynamic>, ...changes},
};

Map<String, dynamic> withPraise(Map<String, dynamic> changes) => {
  ...goodReply,
  'praise': {...goodReply['praise'] as Map<String, dynamic>, ...changes},
};

/// Start (ms) of the first word of [phrase] in [take].
int startOf(PracticeSession take, String phrase) {
  final words = take.analysis!.words;
  final first = phrase.split(' ');
  for (var i = 0; i + first.length <= words.length; i++) {
    var match = true;
    for (var j = 0; j < first.length && match; j++) {
      match = words[i + j].text == first[j];
    }
    if (match) return words[i].startMs;
  }
  throw StateError('"$phrase" not in take');
}

Future<void> until(bool Function() done) async {
  for (var i = 0; i < 400 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(done(), isTrue, reason: 'timed out waiting');
}

void main() {
  group('SmartTipsPrompt', () {
    test('is for real free-speech takes only', () async {
      expect(SmartTipsPrompt.unavailableReason(await vaccinesTake()), isNull);
      expect(SmartTipsPrompt.unavailableReason(await changedMindTake()), isNull);

      final reading = await analysedTake(mode: PracticeMode.reading, title: 'A paragraph', text: vaccinesText);
      expect(SmartTipsPrompt.unavailableReason(reading), contains("Explain Like I'm Five"));

      final short = await analysedTake(mode: PracticeMode.journal, title: 'Hi', text: 'i went to the market today');
      expect(SmartTipsPrompt.unavailableReason(short), contains('too short'));

      final take = await vaccinesTake();
      final preview = take.copyWith(
        analysis: SpeechAnalysis.fromJson({...take.analysis!.toJson(), 'preview': true}),
      );
      expect(SmartTipsPrompt.unavailableReason(preview), contains('sample words'));
    });

    test('asks about what was said, with long silences marked', () async {
      final take = await vaccinesTake();
      final prompt = SmartTipsPrompt.user(take);
      expect(prompt, contains('"How vaccines work"'));
      expect(prompt, contains('five-year-old'));
      expect(prompt, contains('so a vaccine is um basically like a practice test for your body [pause 2.'));
      expect(prompt, isNot(contains('[pause 1.0')), reason: 'short pauses are left out');

      final journal = SmartTipsPrompt.user(await changedMindTake());
      expect(journal, contains('Voice Journal'));
      expect(journal, contains('turning point'));
    });

    test('lets the improvement be about simple words only for ELI5', () {
      List<dynamic> kinds(PracticeMode m) =>
          ((SmartTipsPrompt.schema(m)['properties'] as Map)['improve']['properties']['kind']['enum']) as List;
      expect(kinds(PracticeMode.eli5), contains('simple words'));
      expect(kinds(PracticeMode.journal), isNot(contains('simple words')));
    });

    test('turns a good answer into praise, then a grounded improvement', () async {
      final take = await vaccinesTake();
      final tips = SmartTipsPrompt.parse(goodReply, take.analysis!);
      expect(tips, hasLength(2));

      final praise = tips.first;
      expect(praise.kind, TipKind.praise);
      expect(praise.title, 'Your practice test comparison works');
      expect(praise.quote, 'a practice test for your body');
      expect(praise.atMs, startOf(take, 'a practice test'));
      expect(praise.phrases, isEmpty);

      final improve = tips.last;
      expect(improve.kind, TipKind.jargon);
      expect(improve.quote, 'the doctor puts in a weak or dead version of the germ');
      expect(improve.atMs, startOf(take, 'the doctor puts'));
      expect(improve.phrases, ['The doctor gives your body a sleepy germ to practise on.']);
    });

    test('drops tips that quote words never said', () async {
      final take = await vaccinesTake();
      final tips = SmartTipsPrompt.parse(withImprove({'said': 'the nurse gives you a tiny bit of medicine'}), take.analysis!);
      expect(tips.map((t) => t.kind), [TipKind.praise]);
      expect(SmartTipsPrompt.hasImprovement(tips), isFalse);
    });

    test('drops an improvement without a rewrite, or that repeats the words', () async {
      final a = (await vaccinesTake()).analysis!;
      expect(SmartTipsPrompt.hasImprovement(SmartTipsPrompt.parse(withImprove({'better': ''}), a)), isFalse);
      final same = withImprove({'better': 'The doctor puts in a weak, or dead, version of the germ.'});
      expect(SmartTipsPrompt.hasImprovement(SmartTipsPrompt.parse(same, a)), isFalse);
    });

    test('drops praise for fillers, echoed key names and the part to improve', () async {
      final a = (await vaccinesTake()).analysis!;
      int praiseCount(Map<String, dynamic> json) =>
          SmartTipsPrompt.parse(json, a).where((t) => t.kind == TipKind.praise).length;
      expect(praiseCount(withPraise({'title': "Your 'like' works well"})), 0);
      expect(praiseCount(withPraise({'title': 'praise'})), 0);
      expect(praiseCount(withPraise({'said': 'the doctor puts in a weak or dead version'})), 0);
      expect(praiseCount(goodReply), 1);
    });

    test('cleans up titles, bodies and long quotes', () async {
      final a = (await vaccinesTake()).analysis!;
      final tips = SmartTipsPrompt.parse(
        withImprove({
          'title': '**Replace "dead" with "sleepy".**',
          'said': 'when you get a vaccine the doctor puts in a weak or dead version of the germ so the immune '
              'response can like learn what it looks like',
        }),
        a,
      );
      final improve = tips.last;
      expect(improve.title, 'Replace "dead" with "sleepy"');
      expect(improve.quote!.split(' '), hasLength(SmartTipsPrompt.maxQuoteWords));
      expect(improve.quote, endsWith('…'));
    });

    test('finds quotes the model tidied', () async {
      final words = (await vaccinesTake()).analysis!.words;
      final at = startOf(await vaccinesTake(), 'so a vaccine');
      // Hesitations, fillers, case and punctuation.
      expect(SmartTipsPrompt.findQuote('So, a vaccine is basically a practice test', words), at);
      expect(SmartTipsPrompt.findQuote('so a vaccine is like a practice test', words), at);
      // A short phrase that is the point of the tip.
      expect(SmartTipsPrompt.findQuote('immune response', words), isNotNull);
      // Too short to place, or never said.
      expect(SmartTipsPrompt.findQuote('so', words), isNull);
      expect(SmartTipsPrompt.findQuote('a vaccine is a tiny robot', words), isNull);
    });
  });

  group('DeviceCheck', () {
    const gib = 1 << 30;
    const remaining = 1280835840;
    DeviceReadiness check(DeviceSpecs s, {int remainingBytes = remaining}) =>
        DeviceCheck.evaluate(s, remainingBytes: remainingBytes);

    test('blocks phones with too little memory, and says why', () {
      final r = check(const DeviceSpecs(ramBytes: 2800 * 1024 * 1024, freeStorageBytes: 30000000000));
      expect(r.fit, DeviceFit.unsupported);
      expect(r.canDownload, isFalse);
      expect(r.fixable, isFalse);
      expect(r.reasons.single, contains('3 GB of memory'));
      expect(r.reasons.single, contains('at least 4 GB'));
    });

    test('blocks 32-bit phones', () {
      final r = check(const DeviceSpecs(ramBytes: 4 * gib, supports64Bit: false));
      expect(r.fit, DeviceFit.unsupported);
      expect(r.reasons.single, contains('64-bit'));
    });

    test('blocks a full phone until space is freed', () {
      final r = check(const DeviceSpecs(ramBytes: 8 * gib, freeStorageBytes: 900000000));
      expect(r.fit, DeviceFit.unsupported);
      expect(r.fixable, isTrue);
      expect(r.reasons.single, contains('Only 0.9 GB of storage is free'));
      expect(r.reasons.single, contains('needs 1.8 GB free'));
      expect(r.reasons.single, contains('Free up 0.9 GB'));
      // A download that's nearly done needs less.
      expect(check(r.specs, remainingBytes: 100000000).canDownload, isTrue);
    });

    test('warns but allows 4-6 GB devices', () {
      final r = check(const DeviceSpecs(ramBytes: 3700 * 1024 * 1024, freeStorageBytes: 30000000000));
      expect(r.fit, DeviceFit.slow);
      expect(r.canDownload, isTrue);
      expect(r.reasons.single, contains('4 GB of memory'));
    });

    test('is happy with 6 GB or more, and never blocks on unknowns', () {
      expect(check(const DeviceSpecs(ramBytes: 5600 * 1024 * 1024, freeStorageBytes: 30000000000)).fit, DeviceFit.ready);
      expect(check(const DeviceSpecs(ramBytes: 16 * gib)).fit, DeviceFit.ready);
      expect(check(const DeviceSpecs()).fit, DeviceFit.ready);
    });

    test('formats memory as devices are sold', () {
      expect(DeviceCheck.formatRam(3700 * 1024 * 1024), '4 GB');
      expect(DeviceCheck.formatRam(5600 * 1024 * 1024), '6 GB');
      expect(DeviceCheck.formatRam(8 * gib), '8 GB');
      expect(DeviceCheck.formatGigabytes(64000000000), '64 GB');
    });
  });

  group('SmartTipsService', () {
    late FakeGenerator gen;
    late SmartTipsService service;

    SmartTipsService make(List<Future<Map<String, dynamic>> Function(FakeGenerator g)> replies,
        {Duration timeLimit = const Duration(minutes: 5)}) {
      gen = FakeGenerator(replies);
      return service = SmartTipsService(
        model: InstalledCoachModel(),
        generator: (_) => gen,
        readSpecs: () async => const DeviceSpecs(ramBytes: 8 << 30),
        idleUnload: const Duration(milliseconds: 50),
        timeLimit: timeLimit,
      );
    }

    test('writes tips for a take, showing its progress', () async {
      make([(g) => g.hold()]);
      final take = await vaccinesTake();
      final done = service.write(take);
      await until(() => gen.holding);
      expect(service.jobs.value[take.id]?.phase, SmartTipsPhase.running);

      gen.release(goodReply);
      final result = await done;
      expect(result!.model, 'Qwen3.5 2B');
      expect(result.tips, hasLength(2));
      expect(service.jobs.value, isEmpty);
    });

    test('runs one take at a time, in order', () async {
      make([(g) => g.hold()]);
      final first = await vaccinesTake(id: 1);
      final second = await vaccinesTake(id: 2);
      final a = service.write(first);
      final b = service.write(second);
      expect(service.write(first), same(a), reason: 'asking twice does not queue it twice');
      await until(() => gen.holding);
      expect(service.jobs.value[2]?.phase, SmartTipsPhase.queued);
      gen.release(goodReply);
      await a;
      await until(() => gen.holding);
      gen.release(goodReply);
      expect((await b)!.tips, hasLength(2));
      expect(gen.calls, 2);
    });

    test('asks once more when the improvement is missing', () async {
      make([(_) async => withImprove({'said': 'words never said here at all'}), (_) async => goodReply]);
      final take = await vaccinesTake();
      final result = await service.write(take);
      expect(SmartTipsPrompt.hasImprovement(result!.tips), isTrue);
      expect(gen.calls, 2);
      expect(gen.seeds[1], gen.seeds[0]! + 1);
    });

    test('keeps a partial answer if asking again fails too', () async {
      make([(_) async => withImprove({'better': ''})]);
      final result = await service.write(await vaccinesTake());
      expect(result!.tips.map((t) => t.kind), [TipKind.praise]);
    });

    test('reports a model that will not load', () async {
      make([(_) async => throw const ModelLoadFailed('out of memory')]);
      final take = await vaccinesTake();
      expect(await service.write(take), isNull);
      expect(service.jobs.value[take.id]?.phase, SmartTipsPhase.failed);
      expect(service.jobs.value[take.id]?.error, contains("couldn't start"));
      expect(service.loadError.value, 'out of memory');
    });

    test('gives up on a take that takes too long', () async {
      make([(g) => g.hold()], timeLimit: const Duration(milliseconds: 20));
      final take = await vaccinesTake();
      expect(await service.write(take), isNull);
      expect(service.jobs.value[take.id]?.error, contains('too long'));
    });

    test('stops in the background and carries on when back', () async {
      make([(g) => g.hold()]);
      final take = await vaccinesTake();
      final done = service.write(take);
      await until(() => gen.holding);

      await service.pause();
      await until(() => service.jobs.value[take.id]?.phase == SmartTipsPhase.queued);
      expect(gen.unloads, greaterThan(0), reason: 'frees the memory while in the background');

      service.resume();
      await until(() => gen.holding);
      gen.release(goodReply);
      expect((await done)!.tips, hasLength(2));
    });

    test('forgets deleted takes', () async {
      make([(g) => g.hold()]);
      final running = service.write(await vaccinesTake(id: 1));
      final queued = service.write(await vaccinesTake(id: 2));
      await until(() => gen.holding);
      service.drop(2);
      service.drop(1);
      expect(await running, isNull);
      expect(await queued, isNull);
      expect(service.jobs.value, isEmpty);
    });

    test('frees the model when idle and before removing it', () async {
      make([(_) async => goodReply]);
      await service.write(await vaccinesTake());
      await until(() => gen.unloads > 0);
      await service.removeModel();
      expect(service.installed, isFalse);
    });

    test('checks the device for what is left to download', () async {
      final s = SmartTipsService(
        model: InstalledCoachModel(),
        generator: (_) => FakeGenerator(const []),
        readSpecs: () async => const DeviceSpecs(ramBytes: 2 << 30, freeStorageBytes: 0),
      );
      final r = await s.checkDevice();
      expect(s.readiness.value, same(r));
      // Installed: only the memory matters.
      expect(r.reasons.single, contains('memory'));
    });
  });

  group('AppState', () {
    Future<(AppState, SmartTipsService, FakeGenerator)> boot({required bool on, List<Future<Map<String, dynamic>> Function(FakeGenerator g)>? replies}) async {
      final take = spoken(vaccinesText);
      final gen = FakeGenerator(replies ?? [(_) async => goodReply]);
      final service = SmartTipsService(model: InstalledCoachModel(), generator: (_) => gen);
      final state = AppState(
        sessionRepo: InMemorySessionRepository(),
        settingsRepo: InMemorySettingsRepository(AppSettings(onboardingDone: true, smartTips: on)),
        audioStore: AudioStore(),
        analyzer: SpeechAnalyzer(transcriber: FixedTranscriber(take.words), coach: const RuleBasedCoach()),
        reminders: ReminderService(),
        smartTips: service,
        clock: () => DateTime(2026, 11, 28, 9),
      );
      await state.load();
      return (state, service, gen);
    }

    Future<PracticeSession> record(AppState state) {
      final take = spoken(vaccinesText);
      return state.completeTake(
        mode: PracticeMode.eli5,
        take: RecordingResult(
          key: 'take-1',
          audioRef: null,
          durationMs: take.durationMs,
          levels: take.levels,
          levelIntervalMs: take.levelIntervalMs,
        ),
        title: 'How vaccines work',
        topicTitle: 'How vaccines work',
      );
    }

    test('adds smart tips to a new take once the model has written them', () async {
      final (state, _, _) = await boot(on: true);
      final saved = await record(state);
      expect(saved.analysis!.smartTipsBy, isNull, reason: 'results show without waiting');

      await until(() => state.sessionById(saved.id!)!.analysis!.smartTipsBy != null);
      final updated = state.sessionById(saved.id!)!;
      expect(updated.analysis!.smartTips, hasLength(2));
      expect(updated.analysis!.smartTipsBy, 'Qwen3.5 2B');
      expect(updated.analysis!.tips, saved.analysis!.tips, reason: 'coach tips are untouched');

      // Saved, so they survive a restart and sync like the rest.
      final stored = (await state.sessionRepo.all()).single;
      expect(stored.analysis!.smartTips.last.quote, 'the doctor puts in a weak or dead version of the germ');
      expect(SpeechAnalysis.fromJson(stored.analysis!.toJson()).smartTips.last.atMs, isNotNull);
    });

    test('leaves new takes alone when smart tips are off', () async {
      final (state, service, gen) = await boot(on: false);
      final saved = await record(state);
      await Future<void>.delayed(Duration.zero);
      expect(service.jobs.value, isEmpty);
      expect(gen.calls, 0);

      // Asking for them on one take still works.
      await state.writeSmartTips(saved);
      expect(state.sessionById(saved.id!)!.analysis!.smartTips, hasLength(2));
    });

    test('removing the model turns smart tips off and keeps written tips', () async {
      final (state, service, _) = await boot(on: true);
      final saved = await record(state);
      await until(() => state.sessionById(saved.id!)!.analysis!.smartTipsBy != null);

      await state.removeSmartTipsModel();
      expect(state.settings.value.smartTips, isFalse);
      expect(service.installed, isFalse);
      expect(state.smartTipsOn, isFalse);
      expect(state.sessionById(saved.id!)!.analysis!.smartTips, hasLength(2));
    });

    test('deleting a take stops its smart tips', () async {
      final (state, service, gen) = await boot(on: true, replies: [(g) => g.hold()]);
      final saved = await record(state);
      await until(() => gen.holding);
      await state.deleteSession(saved);
      expect(service.jobs.value, isEmpty);
      expect(state.sessions.value, isEmpty);
    });
  });
}
