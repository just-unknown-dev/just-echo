/// Speech recognition models that can be downloaded and run on the device.
library;

/// How sherpa-onnx should load a model.
enum SpeechModelKind {
  /// icefall Zipformer transducer (encoder/decoder/joiner).
  zipformerTransducer('transducer'),

  /// NVIDIA NeMo transducer, e.g. Parakeet TDT (encoder/decoder/joiner).
  nemoTransducer('nemo_transducer');

  const SpeechModelKind(this.sherpaModelType);

  /// sherpa-onnx `modelType` value.
  final String sherpaModelType;
}

class ModelFile {
  const ModelFile({
    required this.name,
    required this.urls,
    required this.bytes,
    required this.sha256,
    this.unpack = false,
    this.unneeded = const [],
  });

  /// File name on disk.
  final String name;

  /// Mirrors, tried in order. Every copy must be byte-identical: [sha256]
  /// is checked whichever one served the file.
  final List<String> urls;
  final int bytes;

  /// Lowercase hex SHA-256 of the file.
  final String sha256;

  /// An archive (.tar.bz2, .tar.gz or .zip, by [name]) that is unpacked into
  /// the model's folder once checked, then deleted.
  final bool unpack;

  /// Paths in the unpacked archive that the app doesn't use, deleted after
  /// unpacking to save space.
  final List<String> unneeded;
}

/// A model whose files are downloaded on request and kept on the device.
/// Both the speech model and the smart tips model are one of these.
abstract interface class DownloadableModel {
  /// Folder name on disk. Change it when the files change.
  String get id;

  /// Shown to people.
  String get name;

  List<ModelFile> get files;
  int get totalBytes;
}

class SpeechModelSpec implements DownloadableModel {
  const SpeechModelSpec({
    required this.id,
    required this.name,
    required this.kind,
    required this.encoder,
    required this.decoder,
    required this.joiner,
    required this.tokens,
    required this.licence,
    required this.credit,
    required this.sourceUrl,
    this.confidenceKnee = 0.6,
  });

  /// Folder name and settings key. Change it when the files change.
  @override
  final String id;

  /// Shown to people, e.g. "Parakeet 110M (English)".
  @override
  final String name;
  final SpeechModelKind kind;
  final ModelFile encoder;
  final ModelFile decoder;
  final ModelFile joiner;
  final ModelFile tokens;
  final String licence;

  /// Attribution shown in the app (the licence requires it).
  final String credit;
  final String sourceUrl;

  /// Calibration: the raw word score (its least likely token's probability)
  /// that should read as 0.6, the app's "unclear word" line. Measured per
  /// model so only a few percent of correctly heard words fall below it.
  final double confidenceKnee;

  @override
  List<ModelFile> get files => [encoder, decoder, joiner, tokens];
  @override
  int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);
}
