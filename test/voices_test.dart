import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_di/just_di.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/core/theme.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/features/settings/voices_screen.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/audio/reference_voice.dart';
import 'package:just_echo/services/audio/voices/neural_tts.dart';
import 'package:just_echo/services/audio/voices/voice_catalog.dart';
import 'package:just_echo/services/audio/voices/voice_library.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

/// A voice pack, downloaded or not. Never touches the network.
class FakePack implements ModelManager<VoicePack> {
  FakePack(this.spec, {this.installed = true});

  @override
  final VoicePack spec;
  bool installed;
  var removed = false;

  @override
  late final status = Signal(
    ModelStatus(installed ? ModelPhase.installed : ModelPhase.absent, totalBytes: spec.totalBytes),
  );

  @override
  String? get installedDir => installed ? '/voices/${spec.key}/${spec.id}' : null;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> download() async {}

  @override
  void pause() {}

  @override
  Future<void> remove() async {
    removed = true;
    installed = false;
    status.value = ModelStatus(ModelPhase.absent, totalBytes: spec.totalBytes);
  }
}

/// Makes "audio" whose bytes are the text, with the voice 10-90 ms in.
class FakeNeuralTts implements NeuralTts {
  FakeNeuralTts({this.fail = false});

  final bool fail;
  final spoken = <String>[];
  var closed = 0;

  @override
  Future<NeuralAudio> speak(NeuralModel model, String text, {required int speakerId, required double speed}) async {
    spoken.add(text);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (fail) throw StateError('model missing');
    return NeuralAudio(Uint8List.fromList(text.codeUnits), durationMs: 100, voiceStartMs: 10, voiceEndMs: 90);
  }

  @override
  Future<void> close() async => closed++;
}

/// A player that prepares at once and plays every source for [length],
/// reporting its position as it goes.
class ScriptedAudioplayers implements AudioplayersPlatformInterface {
  ScriptedAudioplayers({this.length = const Duration(milliseconds: 120)});

  final Duration length;
  final played = <String>[];
  final _events = <String, StreamController<AudioEvent>>{};
  final _started = <String, Stopwatch>{};
  final _ends = <String, Timer>{};

  StreamController<AudioEvent> _channel(String id) => _events.putIfAbsent(id, StreamController.broadcast);

  @override
  Stream<AudioEvent> getEventStream(String playerId) => _channel(playerId).stream;

  @override
  Future<void> setSourceBytes(String playerId, Uint8List bytes, {String? mimeType}) async {
    played.add(String.fromCharCodes(bytes));
    scheduleMicrotask(() => _channel(playerId).add(const AudioEvent(eventType: AudioEventType.prepared, isPrepared: true)));
  }

  @override
  Future<void> resume(String playerId) async {
    _started[playerId] = Stopwatch()..start();
    _ends[playerId]?.cancel();
    _ends[playerId] = Timer(length, () => _channel(playerId).add(const AudioEvent(eventType: AudioEventType.complete)));
  }

  @override
  Future<void> stop(String playerId) async {
    _ends.remove(playerId)?.cancel();
    _started.remove(playerId);
  }

  @override
  Future<int?> getCurrentPosition(String playerId) async => _started[playerId]?.elapsedMilliseconds ?? 0;

  @override
  Future<int?> getDuration(String playerId) async => length.inMilliseconds;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

NeuralVoiceChoice kokoroVoice(NeuralTts tts, {String key = 'af_heart'}) {
  const pack = VoiceCatalog.kokoro;
  final voice = pack.voice(key)!;
  return NeuralVoiceChoice(pack: pack, voice: voice, model: NeuralModel.of(pack, '/voices/kokoro', voice), tts: tts);
}

Future<void> until(bool Function() done, {Duration timeout = const Duration(seconds: 3)}) async {
  final watch = Stopwatch()..start();
  while (!done()) {
    if (watch.elapsed > timeout) fail('Timed out');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('catalog', () {
    test('every pack has a unique key and folder, checked files and voices', () {
      final packs = VoiceCatalog.all;
      expect({for (final p in packs) p.key}, hasLength(packs.length));
      expect({for (final p in packs) p.id}, hasLength(packs.length));
      for (final p in packs) {
        expect(p.voices, isNotEmpty, reason: p.key);
        expect({for (final v in p.voices) v.key}, hasLength(p.voices.length), reason: p.key);
        expect(p.credit, isNotEmpty);
        for (final f in p.files) {
          expect(f.sha256, matches(RegExp(r'^[0-9a-f]{64}$')), reason: f.name);
          expect(f.bytes, greaterThan(0));
          expect(f.urls, isNotEmpty);
          for (final u in f.urls) {
            expect(u, startsWith('https://'));
          }
        }
        expect(VoiceCatalog.pack(p.key), same(p));
      }
    });

    test('Kokoro offers US and UK voices, women and men, each its own speaker', () {
      const k = VoiceCatalog.kokoro;
      expect(k.accents, {Accent.us, Accent.uk});
      for (final accent in [Accent.us, Accent.uk]) {
        expect({for (final v in k.voicesFor(accent)) v.gender}, VoiceGender.values.toSet());
        expect(k.lexicons[accent], isNotNull);
      }
      expect({for (final v in k.voices) v.speakerId}, hasLength(k.voices.length));
    });

    test('a model is found inside its pack, with its accent', () {
      final uk = NeuralModel.of(VoiceCatalog.kokoro, '/v/kokoro', VoiceCatalog.kokoro.voice('bf_emma')!);
      expect(uk.dir, '/v/kokoro');
      expect(uk.lexicon, 'lexicon-gb-en.txt');
      expect(uk.lang, 'en', reason: "eSpeak NG's British voice");
      expect(NeuralModel.of(VoiceCatalog.kokoro, '/v', VoiceCatalog.kokoro.voice('af_heart')!).lang, 'en-us');

      final piper = VoiceCatalog.cori;
      final m = NeuralModel.of(piper, '/v/cori', piper.voices.single);
      expect(m.dir, '/v/cori/${piper.root}');
      expect(m.model, 'en_GB-cori-medium.onnx');
      expect(m.lexicon, isNull);
      expect(m.lang, isNull);
    });
  });

  group('settings', () {
    test('voices are saved per accent and survive a round trip', () {
      final s = const AppSettings()
          .withVoice(Accent.us, 'kokoro/af_heart')
          .withVoice(Accent.uk, 'device/Microsoft Hazel');
      final back = AppSettings.fromJson(s.toJson());
      expect(back.voiceFor(Accent.us), 'kokoro/af_heart');
      expect(back.voiceFor(Accent.uk), 'device/Microsoft Hazel');
      expect(back.voiceFor(Accent.india), isNull);
      expect(back, s);
      expect(back.hashCode, s.hashCode);
    });

    test('clearing a voice goes back to automatic; unknown accents are dropped', () {
      final s = const AppSettings().withVoice(Accent.us, 'kokoro/af_heart').withVoice(Accent.us, null);
      expect(s.voices, isEmpty);
      expect(s.toJson().containsKey('voices'), isFalse);
      final read = AppSettings.fromJson({
        'voices': {'us': 'piper-norman/norman', 'mars': 'x', 'uk': 3},
      });
      expect(read.voices, {Accent.us: 'piper-norman/norman'});
    });

    test('a voice choice is not a synced preference', () {
      const a = AppSettings();
      expect(a.withVoice(Accent.us, 'kokoro/af_heart').syncedPrefsDiffer(a), isFalse);
    });
  });

  group('device voices', () {
    test('lists offline, installed voices with readable names', () {
      final voices = DeviceVoice.listFrom([
        {'name': 'en-us-x-iol-local', 'locale': 'en-US', 'network_required': '0', 'features': ''},
        {'name': 'en-us-x-iol-network', 'locale': 'en-US', 'network_required': '1'},
        {'name': 'en-us-x-tpd-local', 'locale': 'en-US', 'network_required': '0', 'features': 'notInstalled'},
        {'name': 'en-US-language', 'locale': 'en-US', 'network_required': '0'},
        {'name': 'Bubbles', 'locale': 'en-US', 'identifier': 'com.apple.speech.synthesis.voice.Bubbles'},
        {'name': 'Samantha', 'locale': 'en-US', 'identifier': 'com.apple.voice.compact.en-US.Samantha'},
        {'name': 'Microsoft Hazel', 'locale': 'en-GB'},
        {'name': 'Microsoft Hazel', 'locale': 'en-GB'},
        {'name': '', 'locale': 'en-GB'},
        'junk',
      ]);
      expect([for (final v in voices) v.label], ['Microsoft Hazel', 'Samantha', 'Standard voice', 'Voice IOL']);
      expect(voices.firstWhere((v) => v.name == 'Samantha').identifier, 'com.apple.voice.compact.en-US.Samantha');
      expect(DeviceVoice.listFrom(null), isEmpty);
    });

    test('match their accent whatever the locale spelling', () {
      expect(const DeviceVoice(name: 'a', locale: 'en_GB').speaks(Accent.uk), isTrue);
      expect(const DeviceVoice(name: 'a', locale: 'en-in').speaks(Accent.india), isTrue);
      expect(const DeviceVoice(name: 'a', locale: 'en-US').speaks(Accent.uk), isFalse);
    });
  });

  group('library', () {
    VoiceLibrary library({List<DeviceVoice> device = const [], bool kokoro = true, NeuralTts? tts}) => VoiceLibrary(
      packs: [FakePack(VoiceCatalog.kokoro, installed: kokoro), FakePack(VoiceCatalog.cori, installed: false)],
      tts: tts ?? FakeNeuralTts(),
      readDeviceVoices: () async => device,
    );

    test('resolves saved ids, and anything no longer there as automatic', () async {
      final lib = library(device: [const DeviceVoice(name: 'Microsoft Zira', locale: 'en-US')]);
      expect(lib.resolve(Accent.us, null), isA<AutoVoice>());

      final heart = lib.resolve(Accent.us, 'kokoro/af_heart');
      expect(heart, isA<NeuralVoiceChoice>());
      expect((heart as NeuralVoiceChoice).voice.speakerId, 3);
      expect(heart.id, 'kokoro/af_heart');
      expect(heart.label, 'Heart');

      expect(lib.resolve(Accent.uk, 'piper-cori/cori'), isA<AutoVoice>(), reason: 'not downloaded');
      expect(lib.resolve(Accent.us, 'kokoro/nobody'), isA<AutoVoice>());
      expect(lib.resolve(Accent.us, 'gone/voice'), isA<AutoVoice>());
      expect(lib.resolve(Accent.us, 'nonsense'), isA<AutoVoice>());

      // Before the device's voices are listed, a saved one is trusted.
      final early = lib.resolve(Accent.us, 'device/Microsoft Zira');
      expect(early, isA<DeviceVoiceChoice>());
      await lib.refreshDeviceVoices();
      expect(lib.resolve(Accent.us, 'device/Microsoft Zira'), isA<DeviceVoiceChoice>());
      expect(lib.resolve(Accent.us, 'device/Microsoft David'), isA<AutoVoice>(), reason: 'uninstalled');
    });

    test('an empty device list proves nothing (browsers list voices late)', () async {
      final lib = library();
      await lib.refreshDeviceVoices();
      expect(lib.resolve(Accent.us, 'device/Google US English'), isA<DeviceVoiceChoice>());
    });

    test('lists downloaded voices for an accent, and which accents packs cover', () async {
      final lib = library(device: [
        const DeviceVoice(name: 'Microsoft Zira', locale: 'en-US'),
        const DeviceVoice(name: 'Microsoft Hazel', locale: 'en-GB'),
      ]);
      await lib.refreshDeviceVoices();
      expect([for (final v in lib.deviceVoicesFor(Accent.uk)) v.name], ['Microsoft Hazel']);
      expect([for (final v in lib.installedFor(Accent.uk)) v.voice.name], ['Emma', 'Isabella', 'George', 'Fable', 'Lewis']);
      expect(lib.installedFor(Accent.india), isEmpty);
      expect(lib.offersPacksFor(Accent.uk), isTrue);
      expect(lib.offersPacksFor(Accent.india), isFalse);
    });

    test('nothing runs downloaded voices where there is no engine (the web)', () {
      final lib = VoiceLibrary(packs: [FakePack(VoiceCatalog.kokoro)], tts: null, readDeviceVoices: () async => const []);
      expect(lib.installedFor(Accent.us), isEmpty);
      expect(lib.resolve(Accent.us, 'kokoro/af_heart'), isA<AutoVoice>());
    });

    test('speed follows the drill pace against the voice\'s own pace', () async {
      final speeds = <double>[];
      final tts = _SpeedTts(speeds);
      final heart = kokoroVoice(tts);
      await heart.speak('Hi.', wordsPerMinute: VoiceCatalog.kokoro.wordsPerMinute);
      await heart.speak('Hi.', wordsPerMinute: 400);
      await heart.speak('Hi.', wordsPerMinute: 40);
      expect(speeds, [1.0, 1.4, 0.7]);
    });
  });

  group('audio', () {
    test('encodes 16-bit mono WAV', () {
      final wav = encodeWav(Float32List.fromList([0, 1, -1, 0.5]), 24000);
      final data = ByteData.sublistView(wav);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(data.getUint32(24, Endian.little), 24000);
      expect(data.getUint32(40, Endian.little), 8);
      expect(data.getInt16(46, Endian.little), 32767);
      expect(data.getInt16(48, Endian.little), -32767);
      expect(wav.length, 44 + 8);
    });

    test('trims silence to short margins and says where the voice is', () {
      const rate = 1000; // a sample per millisecond
      final samples = Float32List(2000);
      for (var i = 700; i < 1200; i++) {
        samples[i] = 0.5;
      }
      final audio = trimmedAudio(samples, rate, leadMs: 50, tailMs: 100);
      expect(audio.voiceStartMs, 50);
      expect(audio.voiceEndMs, 550);
      expect(audio.durationMs, 650);

      final silent = trimmedAudio(Float32List(500), rate);
      expect(silent.durationMs, 500);
      expect(silent.voiceEndMs, 0);
    });
  });

  group('spoken parts', () {
    List<SpokenPart> parts(String text) {
      final tokens = text.split(RegExp(r'\s+'));
      return ReferenceVoice.spokenParts(text, ReferenceVoice.tokenOffsets(text, tokens));
    }

    test('split a reading into sentences, keeping token ranges', () {
      final p = parts('Hello there. How are you? "Fine!" she said.');
      expect([for (final x in p) x.text], ['Hello there.', 'How are you?', '"Fine!"', 'she said.']);
      expect([for (final x in p) (x.first, x.end)], [(0, 2), (2, 5), (5, 6), (6, 8)]);
    });

    test('keep numbers and a closing sentence without a full stop', () {
      final p = parts('It costs 3.50 today. Then more');
      expect([for (final x in p) x.text], ['It costs 3.50 today.', 'Then more']);
    });

    test('split a long sentence after a comma, not a short one', () {
      final long = '${List.filled(22, 'word').join(' ')}, and then the rest of it.';
      final p = parts(long);
      expect(p, hasLength(2));
      expect(p.first.end, 22);
      expect(parts('Well, yes, fine.'), hasLength(1));
    });

    test('nothing to say, nothing to split', () {
      expect(ReferenceVoice.spokenParts('', const []), isEmpty);
    });
  });

  group('reading in a downloaded voice', () {
    late ScriptedAudioplayers audio;
    late List<MethodCall> ttsCalls;

    setUp(() {
      audio = ScriptedAudioplayers();
      AudioplayersPlatformInterface.instance = audio;
      GlobalAudioplayersPlatformInterface.instance = FakeGlobalAudioplayers();
      ttsCalls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (call) async {
          ttsCalls.add(call);
          return call.method == 'getVoices' ? const [] : 1;
        },
      );
    });

    test('plays sentence by sentence, highlighting each, then finishes', () async {
      final tts = FakeNeuralTts();
      final voice = ReferenceVoice();
      final seen = <int>[];
      voice.wordIndex.addListener(() => seen.add(voice.wordIndex.value));
      const text = 'One two three. Four five six.';
      await voice.play(
        drillId: 'none',
        tokens: text.split(' '),
        speakable: text,
        accent: Accent.us,
        targetWpm: 150,
        voice: kokoroVoice(tts),
      );
      expect(voice.speaking.value, isTrue);
      await until(() => !voice.speaking.value);

      expect(tts.spoken, ['One two three.', 'Four five six.']);
      expect(audio.played, ['One two three.', 'Four five six.']);
      expect(seen.where((w) => w >= 0).toSet(), containsAll([0, 3]));
      expect(seen.last, -1);
      expect(voice.preparing.value, isFalse);
      expect(ttsCalls.where((c) => c.method == 'speak'), isEmpty);
      await voice.dispose();
    });

    test('stops between sentences without playing the rest', () async {
      final tts = FakeNeuralTts();
      final voice = ReferenceVoice();
      const text = 'Alpha beta. Gamma delta. Epsilon zeta.';
      await voice.play(
        drillId: 'none',
        tokens: text.split(' '),
        speakable: text,
        accent: Accent.us,
        targetWpm: 151,
        voice: kokoroVoice(tts),
      );
      await voice.stop();
      expect(voice.speaking.value, isFalse);
      expect(voice.wordIndex.value, -1);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(audio.played, ['Alpha beta.']);
      await voice.dispose();
    });

    test('makes a prepared sentence only once', () async {
      final tts = FakeNeuralTts();
      final choice = kokoroVoice(tts, key: 'af_bella');
      const text = 'Prepared ahead. Then played.';
      ReferenceVoice.prepare(tokens: text.split(' '), speakable: text, targetWpm: 150, voice: choice);
      ReferenceVoice.prepare(tokens: text.split(' '), speakable: text, targetWpm: 150, voice: choice);
      final voice = ReferenceVoice();
      await voice.play(drillId: 'none', tokens: text.split(' '), speakable: text, accent: Accent.us, targetWpm: 150, voice: choice);
      await until(() => !voice.speaking.value);
      expect(tts.spoken, ['Prepared ahead.', 'Then played.']);
      await voice.dispose();
    });

    test("falls back to the device's voice when the downloaded one fails", () async {
      final voice = ReferenceVoice();
      const text = 'Broken voice here.';
      await voice.play(
        drillId: 'none',
        tokens: text.split(' '),
        speakable: text,
        accent: Accent.us,
        targetWpm: 150,
        voice: kokoroVoice(FakeNeuralTts(fail: true)),
      );
      expect(ttsCalls.where((c) => c.method == 'speak').map((c) => c.arguments), [text]);
      expect(voice.speaking.value, isTrue);
      expect(audio.played, isEmpty);
      await voice.stop();
      await voice.dispose();
    });

    test('a chosen device voice is selected by name', () async {
      final voice = ReferenceVoice();
      const text = 'Device voice.';
      await voice.play(
        drillId: 'none',
        tokens: text.split(' '),
        speakable: text,
        accent: Accent.uk,
        targetWpm: 150,
        voice: const DeviceVoiceChoice(DeviceVoice(name: 'Microsoft Hazel', locale: 'en-GB')),
      );
      final setVoice = ttsCalls.firstWhere((c) => c.method == 'setVoice');
      expect(setVoice.arguments, {'name': 'Microsoft Hazel', 'locale': 'en-GB'});
      expect(voice.voiceFallback.value, isNull);
      await voice.stop();
      await voice.dispose();
    });
  });

  group('app state', () {
    Future<(AppState, FakePack)> boot(Map<Accent, String> voices) async {
      final kokoro = FakePack(VoiceCatalog.kokoro);
      final state = AppState(
        sessionRepo: InMemorySessionRepository(),
        settingsRepo: InMemorySettingsRepository(AppSettings(onboardingDone: true, voices: voices)),
        audioStore: AudioStore(),
        analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
        reminders: ReminderService(),
        voices: VoiceLibrary(
          packs: [kokoro, FakePack(VoiceCatalog.linda)],
          tts: FakeNeuralTts(),
          readDeviceVoices: () async => const [DeviceVoice(name: 'Microsoft Hazel', locale: 'en-GB')],
        ),
      );
      await state.load();
      return (state, kokoro);
    }

    test('removing a pack sends its accents back to automatic', () async {
      final (state, kokoro) = await boot({
        Accent.us: 'kokoro/af_heart',
        Accent.uk: 'device/Microsoft Hazel',
      });
      expect(state.voiceFor(Accent.us), isA<NeuralVoiceChoice>());
      await state.removeVoicePack(kokoro);
      expect(kokoro.removed, isTrue);
      expect(state.settings.value.voices, {Accent.uk: 'device/Microsoft Hazel'});
      expect((await state.settingsRepo.load()).voices, {Accent.uk: 'device/Microsoft Hazel'});
      expect(state.voiceFor(Accent.us), isA<AutoVoice>());
    });

    test('setVoice saves the choice for one accent', () async {
      final (state, _) = await boot(const {});
      await state.setVoice(Accent.us, 'piper-ljspeech/ljspeech');
      expect(state.voiceFor(Accent.us).label, 'Linda');
      expect(state.voiceFor(Accent.uk), isA<AutoVoice>());
      await state.setVoice(Accent.us, null);
      expect(state.settings.value.voices, isEmpty);
    });
  });

  group('Reading voice screen', () {
    Future<AppState> show(WidgetTester tester) async {
      installPluginFakes();
      tester.view.physicalSize = const Size(900, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      JustDi.reset();
      final state = AppState(
        sessionRepo: InMemorySessionRepository(),
        settingsRepo: InMemorySettingsRepository(const AppSettings(onboardingDone: true)),
        audioStore: AudioStore(),
        analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
        reminders: ReminderService(),
        voices: VoiceLibrary(
          packs: [FakePack(VoiceCatalog.kokoro), FakePack(VoiceCatalog.linda, installed: false)],
          tts: FakeNeuralTts(),
          readDeviceVoices: () async => const [
            DeviceVoice(name: 'Microsoft Zira', locale: 'en-US'),
            DeviceVoice(name: 'Microsoft Hazel', locale: 'en-GB'),
          ],
        ),
      );
      await state.load();
      JustDi.registerSingleton<AppState>(state);
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const VoicesScreen()));
      await tester.pumpAndSettle();
      return state;
    }

    testWidgets('lists device and downloaded voices for the accent, and saves a pick', (tester) async {
      final state = await show(tester);
      expect(find.text('Automatic'), findsOneWidget);
      expect(find.text('Microsoft Zira'), findsOneWidget);
      expect(find.text('Microsoft Hazel'), findsNothing);
      expect(find.text('Heart'), findsOneWidget);
      expect(find.text('Emma'), findsNothing);

      await tester.tap(find.text('Heart'));
      await tester.pumpAndSettle();
      expect(state.settings.value.voiceFor(Accent.us), 'kokoro/af_heart');

      await tester.tap(find.text('UK'));
      await tester.pumpAndSettle();
      expect(find.text('Microsoft Hazel'), findsOneWidget);
      expect(find.text('Emma'), findsOneWidget);
      await tester.tap(find.text('Microsoft Hazel'));
      await tester.pumpAndSettle();
      expect(state.settings.value.voices, {Accent.us: 'kokoro/af_heart', Accent.uk: 'device/Microsoft Hazel'});
    });

    testWidgets('offers downloads, and says when an accent has none', (tester) async {
      await show(tester);
      expect(find.text('Download (21 MB)'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      await tester.tap(find.text('India'));
      await tester.pumpAndSettle();
      expect(find.textContaining('no downloadable Indian English voices yet'), findsOneWidget);
    });
  });
}

class _SpeedTts extends FakeNeuralTts {
  _SpeedTts(this.speeds);
  final List<double> speeds;

  @override
  Future<NeuralAudio> speak(NeuralModel model, String text, {required int speakerId, required double speed}) {
    speeds.add(speed);
    return super.speak(model, text, speakerId: speakerId, speed: speed);
  }
}
