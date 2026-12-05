import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/services/audio/reference_voice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reference voice advances the highlighted word over time', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (call) async => 1);
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (call) async => 1);

    final voice = ReferenceVoice();
    final seen = <int>[];
    voice.wordIndex.addListener(() => seen.add(voice.wordIndex.value));

    final tokens = 'one two three four five six'.split(' ');
    await voice.play(
      drillId: 'none',
      tokens: tokens,
      speakable: tokens.join(' '),
      accent: Accent.us,
      targetWpm: 600, // fast, so the test is quick
    );
    expect(voice.speaking.value, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(seen, isNotEmpty);
    expect(seen.last, greaterThan(0));
    await voice.stop();
    expect(voice.wordIndex.value, -1);
  });

  group('word timeline', () {
    const speakable = 'Say "hello" to the world.';
    final tokens = ['Say', '"hello"', 'to', 'the', 'world.'];

    test('maps engine word timings to tokens', () {
      final offsets = ReferenceVoice.tokenOffsets(speakable, tokens);
      expect(offsets, [0, 4, 12, 15, 19]);
      // Engines report the word without its punctuation: "hello" at 5.
      final timeline = ReferenceVoice.timelineFromCues(offsets, [
        (ms: 120, offset: 0),
        (ms: 400, offset: 5),
        (ms: 900, offset: 12),
        (ms: 1100, offset: 15),
        (ms: 1300, offset: 19),
      ]);
      expect([for (final w in timeline) w.word], [0, 1, 2, 3, 4]);
    });

    test('highlights nothing before the first word, then the latest word started', () {
      final timeline = [(ms: 120, word: 0), (ms: 400, word: 1), (ms: 900, word: 2)];
      expect(ReferenceVoice.wordAt(timeline, 0), -1);
      expect(ReferenceVoice.wordAt(timeline, 119), -1);
      expect(ReferenceVoice.wordAt(timeline, 120), 0);
      expect(ReferenceVoice.wordAt(timeline, 899), 1);
      expect(ReferenceVoice.wordAt(timeline, 5000), 2);
    });

    test('estimated timing spans the whole reading, longer words taking longer', () {
      final timeline = ReferenceVoice.estimatedTimeline(['a', 'extraordinary', 'b'], 3000);
      expect(timeline.first, (ms: 0, word: 0));
      expect([for (final w in timeline) w.word], [0, 1, 2]);
      expect(timeline[2].ms - timeline[1].ms, greaterThan(timeline[1].ms - timeline[0].ms));
      expect(timeline.last.ms, lessThan(3000));
    });
  });
}
