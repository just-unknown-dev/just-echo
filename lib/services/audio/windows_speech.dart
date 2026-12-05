import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Speech from Windows' own engine, with the time each word starts
/// (windows/runner/windows_speech.cpp).
///
/// flutter_tts can't be used for highlighting on Windows: it reports no word
/// progress, and says it has started before the audio even exists.
class WindowsSpeech {
  static const _channel = MethodChannel('just_echo/windows_speech');

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Synthesizes [text] in the voice named [voice], or else the voice for
  /// [locale], at [rate] (1.0 is the voice's normal speed). Null when it
  /// can't, e.g. on an older build.
  static Future<SpokenText?> synthesize(
    String text, {
    required String locale,
    required double rate,
    String? voice,
  }) async {
    try {
      final reply = await _channel.invokeMapMethod<String, Object?>('synthesize', {
        'text': text,
        'locale': locale,
        'rate': rate,
        'voice': ?voice,
      });
      final audio = reply?['audio'];
      final words = reply?['words'];
      if (audio is! Uint8List || audio.isEmpty || words is! List) return null;
      return SpokenText(audio, [
        for (final w in words)
          if (w is List && w.length == 2 && w[0] is int && w[1] is int) (ms: w[0] as int, offset: w[1] as int),
      ]);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('Windows speech failed: ${e.code} ${e.message}');
      return null;
    }
  }
}

/// WAV audio and, for each spoken word, when it starts ([ms] into the audio)
/// and where it is in the text ([offset], in UTF-16 units).
class SpokenText {
  const SpokenText(this.wav, this.words);
  final Uint8List wav;
  final List<({int ms, int offset})> words;
}
