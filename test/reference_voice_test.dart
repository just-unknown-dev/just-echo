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
}
