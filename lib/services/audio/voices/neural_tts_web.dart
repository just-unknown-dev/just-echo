import 'neural_tts.dart';

/// Downloaded voices don't run in the browser.
class PlatformNeuralTts implements NeuralTts {
  @override
  Future<NeuralAudio> speak(NeuralModel model, String text, {required int speakerId, required double speed}) =>
      Future.error(UnsupportedError('Downloaded voices need the app.'));

  @override
  Future<void> close() async {}
}
