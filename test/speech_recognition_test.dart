import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/analysis/asr/chunk_planner.dart';
import 'package:just_echo/services/analysis/asr/on_device_transcriber.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager.dart';
import 'package:just_echo/services/analysis/asr/speech_models.dart';
import 'package:just_echo/services/analysis/asr/token_words.dart';
import 'package:just_echo/services/analysis/asr/wav_reader.dart';
import 'package:just_echo/services/analysis/auto_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/analysis/transcriber.dart';
import 'package:just_echo/services/analysis/voice_activity.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import 'helpers.dart';

const fixture = 'test/fixtures/indian_english_um.wav';

/// A tiny spec for tests; files are never fetched.
const testSpec = SpeechModelSpec(
  id: 'test-model',
  name: 'Test model',
  kind: SpeechModelKind.nemoTransducer,
  encoder: ModelFile(name: 'encoder.onnx', urls: ['https://example.com/e'], bytes: 1, sha256: ''),
  decoder: ModelFile(name: 'decoder.onnx', urls: ['https://example.com/d'], bytes: 1, sha256: ''),
  joiner: ModelFile(name: 'joiner.onnx', urls: ['https://example.com/j'], bytes: 1, sha256: ''),
  tokens: ModelFile(name: 'tokens.txt', urls: ['https://example.com/t'], bytes: 1, sha256: ''),
  licence: 'test',
  credit: 'test',
  sourceUrl: 'https://example.com',
);

/// A model manager that is already installed (or not) without touching disk.
class FakeModel implements SpeechModelManager {
  FakeModel({this.installedDir});

  @override
  String? installedDir;

  @override
  SpeechModelSpec get spec => testSpec;

  @override
  late final status = Signal(ModelStatus(installedDir == null ? ModelPhase.absent : ModelPhase.installed));

  @override
  Future<void> download() async {}

  @override
  void pause() {}

  @override
  Future<void> refresh() async {}

  @override
  Future<void> remove() async => installedDir = null;
}

/// Sub-word tokens the way sherpa-onnx returns them for [text]: each word
/// is one "▁word" token, [stepMs] apart, starting at [startMs].
RecognizedSegment segmentOf(String text, {int offsetMs = 0, int startMs = 0, int stepMs = 320, double logProb = -0.05}) {
  final words = text.split(' ');
  return RecognizedSegment(
    offsetMs: offsetMs,
    tokens: [for (final w in words) '▁$w'],
    timestamps: [for (var i = 0; i < words.length; i++) (startMs + i * stepMs) / 1000],
    logProbs: [for (final _ in words) logProb],
  );
}

void main() {
  group('WavReader', () {
    test('reads the 16 kHz mono fixture', () {
      final audio = WavReader.decode(File(fixture).readAsBytesSync());
      expect(audio.sampleRate, 16000);
      expect(audio.durationMs, inInclusiveRange(7800, 8000));
      final peak = audio.samples.fold<double>(0, (m, s) => s.abs() > m ? s.abs() : m);
      expect(peak, inInclusiveRange(0.3, 1.0));
    });

    test('mixes stereo 24-bit down to mono', () {
      // Two frames: (L=+half, R=-half) then (L=R=+quarter).
      final bytes = _wav(channels: 2, bits: 24, frames: [
        [0x400000, -0x400000],
        [0x200000, 0x200000],
      ]);
      final audio = WavReader.decode(bytes);
      expect(audio.samples.length, 2);
      expect(audio.samples[0], closeTo(0, 1e-6));
      expect(audio.samples[1], closeTo(0.25, 1e-6));
    });

    test('rejects non-WAV data', () {
      expect(() => WavReader.decode(Uint8List.fromList(List.filled(64, 1))), throwsFormatException);
    });
  });

  group('TokenWords', () {
    test('groups sub-word tokens into words and tidies all-caps output', () {
      final words = TokenWords.fromSegments([
        const RecognizedSegment(
          offsetMs: 1000,
          tokens: ['▁GOOD', '▁MOR', 'NING', '▁', 'UM', '▁I', "'M", '▁HERE'],
          timestamps: [0.0, 0.4, 0.6, 1.2, 1.2, 1.8, 1.9, 2.2],
          logProbs: [-0.01, -0.1, -0.1, -0.2, -0.2, -0.01, -0.01, -1.5],
        ),
      ]);
      expect(words.map((w) => w.text), ['good', 'morning', 'um', "I'm", 'here']);
      expect(words[1].startMs, 1400);
      // Ends at the next word's start at most.
      expect(words[1].endMs, lessThanOrEqualTo(words[2].startMs));
      // The least likely token decides.
      expect(words[1].confidence, closeTo(0.905, 0.01));
      expect(words.last.confidence, lessThan(0.3));
    });

    test("calibrates scores so the model's knee reads as 0.6", () {
      expect(TokenWords.calibrate(0.48, 0.48), closeTo(0.6, 1e-9));
      expect(TokenWords.calibrate(0.24, 0.48), closeTo(0.3, 1e-9));
      expect(TokenWords.calibrate(1, 0.48), closeTo(1, 1e-9));
      expect(TokenWords.calibrate(0.7, 0.6), closeTo(0.7, 1e-9));
      final words = TokenWords.fromSegments([
        const RecognizedSegment(offsetMs: 0, tokens: ['▁clear'], timestamps: [0], logProbs: [-0.6]),
      ], confidenceKnee: 0.48);
      // exp(-0.6) = 0.55: above this model's knee, so not "unclear".
      expect(words.single.confidence, greaterThan(0.6));
    });

    test('attaches punctuation and uses token durations for word ends', () {
      final words = TokenWords.fromSegments([
        const RecognizedSegment(
          offsetMs: 0,
          tokens: ['▁Um', ',', '▁today', '.'],
          timestamps: [0.5, 0.5, 1.0, 1.4],
          durations: [0.24, 0.0, 0.32, 0.08],
          logProbs: [-0.1, -0.01, -0.02, -0.01],
        ),
      ]);
      expect(words.map((w) => w.text), ['Um,', 'today.']);
      expect(words[0].endMs, 740);
      expect(words[1].endMs, 1320);
    });
  });

  group('ChunkPlanner', () {
    test('keeps a short take in one piece', () {
      final chunks = ChunkPlanner.plan(18000, const []);
      expect(chunks, hasLength(1));
      expect(chunks.single.core.startMs, 0);
      expect(chunks.single.core.endMs, 18000);
    });

    test('cuts a long take in the middle of silences', () {
      const gaps = [TimeSpan(9000, 9800), TimeSpan(21000, 22000), TimeSpan(40000, 41000), TimeSpan(47000, 47400)];
      final chunks = ChunkPlanner.plan(70000, gaps);
      expect(chunks.length, greaterThanOrEqualTo(3));
      for (var i = 0; i < chunks.length; i++) {
        expect(chunks[i].core.durationMs, lessThanOrEqualTo(ChunkPlanner.maxMs));
        expect(chunks[i].padded.durationMs, lessThanOrEqualTo(ChunkPlanner.maxMs + 2 * ChunkPlanner.padMs));
        if (i > 0) expect(chunks[i].core.startMs, chunks[i - 1].core.endMs);
      }
      expect(chunks.first.core.endMs, 21500);
      expect(chunks.last.core.endMs, 70000);
    });

    test('falls back to hard cuts when nobody pauses', () {
      final chunks = ChunkPlanner.plan(60000, const []);
      expect(chunks.map((c) => c.core.endMs), [25000, 50000, 60000]);
    });
  });

  group('OnDeviceTranscriber', () {
    final voice = VoiceActivityDetector.detect(envelope([(0.5, false), (3, true), (1, false), (2, true), (0.5, false)]), 100);

    test('puts words from each chunk on the recording timeline', () async {
      final t = OnDeviceTranscriber(
        spec: testSpec,
        modelDir: 'unused',
        recognize: (job) async {
          expect(job.wavPath, fixture);
          expect(job.chunks, hasLength(1));
          return [segmentOf('so um I think we should go', startMs: 600)];
        },
      );
      final out = await t.transcribe(TranscriptionRequest(
        mode: PracticeMode.journal,
        voice: voice,
        durationMs: 7000,
        seed: 1,
        audioRef: fixture,
      ));
      expect(out.isPreview, isFalse);
      expect(out.engineName, 'Test model');
      expect(out.words.map((w) => w.text).join(' '), 'so um I think we should go');
      // Word ends never run past their stretch of voice.
      for (final w in out.words) {
        final seg = voice.segments.where((s) => w.startMs >= s.startMs - 150 && w.startMs <= s.endMs);
        if (seg.isNotEmpty) expect(w.endMs, lessThanOrEqualTo(seg.first.endMs));
      }
    });

    test('drops words a neighbouring chunk owns', () async {
      // 40 s of talk with one pause at 20-21 s: two chunks overlapping by
      // the padding. Each fake chunk "hears" a word in the overlap.
      final longVoice = VoiceActivityDetector.detect(envelope([(20, true), (1, false), (19, true)]), 100);
      final t = OnDeviceTranscriber(
        spec: testSpec,
        modelDir: 'unused',
        recognize: (job) async => [
          for (final c in job.chunks)
            RecognizedSegment(
              offsetMs: c.startMs,
              tokens: const ['▁edge', '▁middle'],
              // "edge" sits in the padding at the chunk's start.
              timestamps: [0.1, (c.durationMs / 2000)],
            ),
        ],
      );
      final out = await t.transcribe(TranscriptionRequest(
        mode: PracticeMode.journal,
        voice: longVoice,
        durationMs: 40000,
        seed: 1,
        audioRef: fixture,
      ));
      expect(out.words.where((w) => w.text == 'middle'), hasLength(2));
      // The first chunk starts at 0, so its "edge" is real; the second
      // chunk's "edge" is in the padding the first chunk already covered.
      expect(out.words.where((w) => w.text == 'edge'), hasLength(1));
    });

    test('refuses recordings that are not WAV', () {
      final t = OnDeviceTranscriber(spec: testSpec, modelDir: 'unused', recognize: (_) async => const []);
      expect(
        t.transcribe(TranscriptionRequest(
          mode: PracticeMode.journal,
          voice: voice,
          durationMs: 7000,
          seed: 1,
          audioRef: 'take.m4a',
        )),
        throwsUnsupportedError,
      );
    });
  });

  group('AutoTranscriber', () {
    final levels = envelope([(0.4, false), (3, true), (0.9, false), (3, true), (0.4, false)]);
    AnalysisInput input({String? audioRef = fixture}) => AnalysisInput(
      mode: PracticeMode.journal,
      durationMs: levels.length * 100,
      levels: levels,
      levelIntervalMs: 100,
      accent: Accent.india,
      seed: 3,
      audioRef: audioRef,
    );

    Transcriber fakeEngine(SpeechModelManager m, String dir, {bool fail = false}) => OnDeviceTranscriber(
      spec: m.spec,
      modelDir: dir,
      recognize: (job) async {
        if (fail) throw StateError('model failed to load');
        return [segmentOf('so um I was I was thinking about the monsoon', startMs: 500, stepMs: 380)];
      },
    );

    test('uses the preview until the model is installed', () async {
      final auto = AutoTranscriber(model: FakeModel(), onDevice: fakeEngine);
      expect(auto.isPreview, isTrue);
      final a = await SpeechAnalyzer(transcriber: auto, coach: const RuleBasedCoach()).analyze(input());
      expect(a.isPreview, isTrue);
      expect(a.engine, 'Preview');
    });

    test('real words drive fillers and backtracks once installed', () async {
      final auto = AutoTranscriber(model: FakeModel(installedDir: 'models/test'), onDevice: fakeEngine);
      expect(auto.isPreview, isFalse);
      expect(auto.engineName, 'Test model');
      final a = await SpeechAnalyzer(transcriber: auto, coach: const RuleBasedCoach()).analyze(input());
      expect(a.isPreview, isFalse);
      expect(a.engine, 'Test model');
      expect(a.words.map((w) => w.text).join(' '), 'so um I was I was thinking about the monsoon');
      expect(a.markers.where((m) => m.type == MarkerType.filler).map((m) => m.label), contains('"um"'));
      expect(a.markers.any((m) => m.type == MarkerType.backtrack), isTrue);
    });

    test('falls back to the preview, labelled as such, when recognition fails', () async {
      final auto = AutoTranscriber(
        model: FakeModel(installedDir: 'models/test'),
        onDevice: (m, d) => fakeEngine(m, d, fail: true),
      );
      final a = await SpeechAnalyzer(transcriber: auto, coach: const RuleBasedCoach()).analyze(input());
      expect(a.isPreview, isTrue);
      expect(a.engine, 'Preview');
      expect(auto.lastError, isA<StateError>());
    });

    test('takes without a WAV file stay in preview', () async {
      final auto = AutoTranscriber(model: FakeModel(installedDir: 'models/test'), onDevice: fakeEngine);
      final a = await SpeechAnalyzer(transcriber: auto, coach: const RuleBasedCoach()).analyze(input(audioRef: null));
      expect(a.isPreview, isTrue);
    });
  });
}

/// A minimal PCM WAV with the given integer frames.
Uint8List _wav({required int channels, required int bits, required List<List<int>> frames}) {
  final bytesPer = bits ~/ 8;
  final dataLen = frames.length * channels * bytesPer;
  final b = BytesBuilder();
  void u32(int v) => b.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  void u16(int v) => b.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  b.add('RIFF'.codeUnits);
  u32(36 + dataLen);
  b.add('WAVEfmt '.codeUnits);
  u32(16);
  u16(1);
  u16(channels);
  u32(16000);
  u32(16000 * channels * bytesPer);
  u16(channels * bytesPer);
  u16(bits);
  b.add('data'.codeUnits);
  u32(dataLen);
  for (final f in frames) {
    for (final v in f) {
      for (var k = 0; k < bytesPer; k++) {
        b.addByte((v >> (8 * k)) & 0xFF);
      }
    }
  }
  return b.toBytes();
}
