import 'speech_models.dart';

/// The speech models Just Echo knows how to download.
///
/// Sizes and SHA-256 sums are of the official sherpa-onnx int8 exports
/// (github.com/k2-fsa/sherpa-onnx/releases/tag/asr-models). Mirrors are
/// tried in order; put a copy you host first to stop depending on others'
/// repositories. See docs/speech-recognition.md for how the model was chosen.
class SpeechModelCatalog {
  static const _hf = 'https://huggingface.co';

  /// icefall Zipformer transducer trained on GigaSpeech (10,000 hours of
  /// podcasts and YouTube). Chosen for Indian English accuracy, keeping
  /// "um"/"uh" (most models drop them), size and speed; see
  /// docs/speech-recognition.md. Output is lower case without punctuation.
  static const zipformerGigaspeech = SpeechModelSpec(
    id: 'zipformer-gigaspeech-2023-12-12-int8-v1',
    name: 'Zipformer GigaSpeech (English)',
    kind: SpeechModelKind.zipformerTransducer,
    encoder: ModelFile(
      name: 'encoder-epoch-30-avg-1.int8.onnx',
      urls: ['$_hf/k2-fsa/sherpa-onnx-zipformer-gigaspeech-2023-12-12/resolve/main/encoder-epoch-30-avg-1.int8.onnx'],
      bytes: 72850738,
      sha256: 'd3eff4b1bd747bd781a47966795988539227d05638524b0313f26d3a166962d7',
    ),
    // The fp32 decoder is only 2 MB and slightly more accurate than int8.
    decoder: ModelFile(
      name: 'decoder-epoch-30-avg-1.onnx',
      urls: ['$_hf/k2-fsa/sherpa-onnx-zipformer-gigaspeech-2023-12-12/resolve/main/decoder-epoch-30-avg-1.onnx'],
      bytes: 2093080,
      sha256: '9610f32e7adb66dd57fc31af532652cdaa590bc3bbf7072a480b01c30592bdda',
    ),
    joiner: ModelFile(
      name: 'joiner-epoch-30-avg-1.int8.onnx',
      urls: ['$_hf/k2-fsa/sherpa-onnx-zipformer-gigaspeech-2023-12-12/resolve/main/joiner-epoch-30-avg-1.int8.onnx'],
      bytes: 259417,
      sha256: '80160e45cca71dd52f6b0a6d3d12be18126f5308b2d4ba03f001300fea377c64',
    ),
    tokens: ModelFile(
      name: 'tokens.txt',
      urls: ['$_hf/k2-fsa/sherpa-onnx-zipformer-gigaspeech-2023-12-12/resolve/main/tokens.txt'],
      bytes: 5020,
      sha256: '0ef7d736bf4de3ef947292e4b119ef13f6808cd5f3aec225a843a7135ac1c2ce',
    ),
    licence: 'Apache-2.0',
    credit: 'By k2-fsa (icefall), Apache 2.0',
    sourceUrl: 'https://huggingface.co/k2-fsa/sherpa-onnx-zipformer-gigaspeech-2023-12-12',
    // At 0.48 about 2.5% of correctly heard words and 26% of misheard ones
    // read as unclear (EdAcc Indian English, 5 speakers).
    confidenceKnee: 0.48,
  );

  /// The model offered in Settings.
  static const recommended = zipformerGigaspeech;
}
