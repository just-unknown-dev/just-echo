/// Free voices that can be downloaded for the reference reading and run on
/// the device with sherpa-onnx. See docs/voices.md for how they were chosen.
library;

import '../../../data/models/content.dart';
import '../../analysis/asr/speech_models.dart';

enum VoiceEngine {
  kokoro('Kokoro'),
  piper('Piper');

  const VoiceEngine(this.label);
  final String label;
}

enum VoiceGender {
  female('Female'),
  male('Male');

  const VoiceGender(this.label);
  final String label;
}

/// One voice in a [VoicePack].
class PackVoice {
  const PackVoice(this.key, this.name, this.accent, this.gender, {this.speakerId = 0});

  /// Stable within its pack, e.g. `af_heart`.
  final String key;

  /// Shown to people.
  final String name;
  final Accent accent;
  final VoiceGender gender;

  /// sherpa-onnx speaker id in a multi-voice model.
  final int speakerId;
}

/// A downloadable voice model with one or more voices.
class VoicePack implements DownloadableModel {
  const VoicePack({
    required this.key,
    required this.id,
    required this.name,
    required this.summary,
    required this.engine,
    required this.files,
    required this.model,
    required this.voices,
    required this.licence,
    required this.credit,
    required this.sourceUrl,
    this.root = '',
    this.lexicons = const {},
    this.wordsPerMinute = 160,
  });

  /// Speaking rate at speed 1.0 (measured on a sample paragraph), so a
  /// drill's pace maps to the right speed.
  final int wordsPerMinute;

  /// Stable name, used in saved voice choices and as its folder.
  final String key;

  /// Version folder. Change it when the files change.
  @override
  final String id;

  @override
  final String name;

  /// One line for Settings.
  final String summary;
  final VoiceEngine engine;

  @override
  final List<ModelFile> files;

  /// Folder inside the install folder that holds the model ('' for the top).
  final String root;

  /// The ONNX model file, in [root].
  final String model;
  final List<PackVoice> voices;

  /// Kokoro: the pronunciation lexicon for each accent, in [root].
  final Map<Accent, String> lexicons;

  final String licence;

  /// Attribution shown in the app (the licences require it).
  final String credit;
  final String sourceUrl;

  String get tokens => 'tokens.txt';
  String get dataDir => 'espeak-ng-data';

  @override
  int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);

  Iterable<PackVoice> voicesFor(Accent accent) => voices.where((v) => v.accent == accent);

  Set<Accent> get accents => {for (final v in voices) v.accent};

  PackVoice? voice(String key) => voices.where((v) => v.key == key).firstOrNull;
}

class VoiceCatalog {
  static const _releases = 'https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models';

  // Hugging Face mirror of the sherpa-onnx export, pinned to a commit with
  // `main` as a fallback (every copy is checked against the same SHA-256).
  static const _kokoroRepo = 'https://huggingface.co/csukuangfj/kokoro-multi-lang-v1_0';
  static const _kokoroRev = 'f7b96bb6bef5c5da4d3aa4f4e0498fbbf62dc78b';

  /// The espeak-ng pronunciation data every voice needs (identical to the
  /// copy inside each Piper archive).
  static const _espeakData = ModelFile(
    name: 'espeak-ng-data.zip',
    urls: ['$_releases/espeak-ng-data.zip'],
    bytes: 9037020,
    sha256: 'bc4525eafe31b4e3f5e43aea495f3169e97dd2544f1bbfe95514ce8a61baee39',
    unpack: true,
  );

  /// Kokoro-82M v1.0 (Apache-2.0): the most natural voices. The full
  /// precision model, since the int8 one is about 3x slower on desktop CPUs.
  /// Its Chinese voices and files are left out.
  static const kokoro = VoicePack(
    key: 'kokoro',
    id: 'kokoro-multi-lang-v1_0',
    name: 'Kokoro voices',
    summary: '12 natural US and UK English voices, female and male.',
    engine: VoiceEngine.kokoro,
    model: 'model.onnx',
    files: [
      ModelFile(
        name: 'model.onnx',
        urls: _kokoroModelUrls,
        bytes: 325560556,
        sha256: 'b40f62b166ac8164b0627ef48a0b358eda0985e272fb03ef5252e7206305da11',
      ),
      ModelFile(
        name: 'voices.bin',
        urls: _kokoroVoicesUrls,
        bytes: 28200960,
        sha256: '1c5a5b983d3d50d8586d437a51f3faa2da7919ce76a013c081e65671a3447c29',
      ),
      ModelFile(
        name: 'tokens.txt',
        urls: _kokoroTokensUrls,
        bytes: 687,
        sha256: '6ebb6bb288f20f3ae8d004d3c2ca27697da27c037d75e81a60e2a6a663f95425',
      ),
      ModelFile(
        name: 'lexicon-us-en.txt',
        urls: _kokoroUsLexiconUrls,
        bytes: 5956885,
        sha256: '7daaab53a181be9885b853a8582bf1838186317e5dadacbcef9c426d6fa0da14',
      ),
      ModelFile(
        name: 'lexicon-gb-en.txt',
        urls: _kokoroGbLexiconUrls,
        bytes: 6366635,
        sha256: 'c4cbb37316f62210dff52718a7afcaae24f50c032cc75ab47ae67b831d1049e7',
      ),
      _espeakData,
    ],
    lexicons: {Accent.us: 'lexicon-us-en.txt', Accent.uk: 'lexicon-gb-en.txt'},
    // Speaker ids of kokoro-multi-lang-v1_0. The best-rated English voices.
    voices: [
      PackVoice('af_heart', 'Heart', Accent.us, VoiceGender.female, speakerId: 3),
      PackVoice('af_bella', 'Bella', Accent.us, VoiceGender.female, speakerId: 2),
      PackVoice('af_nicole', 'Nicole', Accent.us, VoiceGender.female, speakerId: 6),
      PackVoice('af_sarah', 'Sarah', Accent.us, VoiceGender.female, speakerId: 9),
      PackVoice('am_michael', 'Michael', Accent.us, VoiceGender.male, speakerId: 16),
      PackVoice('am_fenrir', 'Fenrir', Accent.us, VoiceGender.male, speakerId: 14),
      PackVoice('am_puck', 'Puck', Accent.us, VoiceGender.male, speakerId: 18),
      PackVoice('bf_emma', 'Emma', Accent.uk, VoiceGender.female, speakerId: 21),
      PackVoice('bf_isabella', 'Isabella', Accent.uk, VoiceGender.female, speakerId: 22),
      PackVoice('bm_george', 'George', Accent.uk, VoiceGender.male, speakerId: 26),
      PackVoice('bm_fable', 'Fable', Accent.uk, VoiceGender.male, speakerId: 25),
      PackVoice('bm_lewis', 'Lewis', Accent.uk, VoiceGender.male, speakerId: 27),
    ],
    licence: 'Apache-2.0',
    credit: 'Kokoro-82M by hexgrad, Apache 2.0. ONNX export by k2-fsa (sherpa-onnx)',
    sourceUrl: 'https://huggingface.co/hexgrad/Kokoro-82M',
    wordsPerMinute: 157,
  );

  // Const lists can't call functions, so the mirrors are spelled out.
  static const _kokoroModelUrls = [
    '$_kokoroRepo/resolve/$_kokoroRev/model.onnx',
    '$_kokoroRepo/resolve/main/model.onnx',
  ];
  static const _kokoroVoicesUrls = [
    '$_kokoroRepo/resolve/$_kokoroRev/voices.bin',
    '$_kokoroRepo/resolve/main/voices.bin',
  ];
  static const _kokoroTokensUrls = [
    '$_kokoroRepo/resolve/$_kokoroRev/tokens.txt',
    '$_kokoroRepo/resolve/main/tokens.txt',
  ];
  static const _kokoroUsLexiconUrls = [
    '$_kokoroRepo/resolve/$_kokoroRev/lexicon-us-en.txt',
    '$_kokoroRepo/resolve/main/lexicon-us-en.txt',
  ];
  static const _kokoroGbLexiconUrls = [
    '$_kokoroRepo/resolve/$_kokoroRev/lexicon-gb-en.txt',
    '$_kokoroRepo/resolve/main/lexicon-gb-en.txt',
  ];

  /// A single-voice Piper model (MIT), int8 export by sherpa-onnx with its
  /// own espeak-ng data. Only voices whose training data allows commercial
  /// use: not those built on the research-only lessac recordings.
  static VoicePack _piper({
    required String archive,
    required int bytes,
    required String sha256,
    required String model,
    required PackVoice voice,
    required String licence,
    required String credit,
    required String sourceUrl,
    required int wordsPerMinute,
  }) => VoicePack(
    key: 'piper-${voice.key}',
    id: archive,
    name: '${voice.name} · Piper',
    summary: 'One ${voice.accent.label} voice, ${voice.gender.label.toLowerCase()}. Small and quick.',
    engine: VoiceEngine.piper,
    files: [
      ModelFile(name: '$archive.tar.bz2', urls: ['$_releases/$archive.tar.bz2'], bytes: bytes, sha256: sha256, unpack: true),
    ],
    root: archive,
    model: model,
    voices: [voice],
    licence: licence,
    credit: credit,
    sourceUrl: sourceUrl,
    wordsPerMinute: wordsPerMinute,
  );

  static final linda = _piper(
    archive: 'vits-piper-en_US-ljspeech-medium-int8',
    bytes: 21090429,
    sha256: '24dc3bd77dd48c291e52c297878d3437c9492f245d823d7f6a06c4bbb67f4b6b',
    model: 'en_US-ljspeech-medium.onnx',
    voice: const PackVoice('ljspeech', 'Linda', Accent.us, VoiceGender.female),
    licence: 'MIT; LJ Speech dataset in the public domain',
    credit: 'Piper voice by rhasspy (MIT), trained on the LJ Speech dataset by Keith Ito and Linda Johnson '
        '(public domain)',
    sourceUrl: 'https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/ljspeech/medium',
    wordsPerMinute: 141,
  );

  static final norman = _piper(
    archive: 'vits-piper-en_US-norman-medium-int8',
    bytes: 20987233,
    sha256: 'cb481a514bc213ccf3899391c0f27fdcc4e4b814ec30496f28089a027b5aa01b',
    model: 'en_US-norman-medium.onnx',
    voice: const PackVoice('norman', 'Norman', Accent.us, VoiceGender.male),
    licence: 'MIT; LibriVox recordings in the public domain',
    credit: 'Piper voice by rhasspy (MIT), trained on LibriVox recordings (public domain)',
    sourceUrl: 'https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/norman/medium',
    wordsPerMinute: 175,
  );

  static final cori = _piper(
    archive: 'vits-piper-en_GB-cori-medium-int8',
    bytes: 20768736,
    sha256: '169ca8aff3adb271f009a4924c99928a811dbf2b52eaca2dbb460e8c34478c93',
    model: 'en_GB-cori-medium.onnx',
    voice: const PackVoice('cori', 'Cori', Accent.uk, VoiceGender.female),
    licence: 'MIT; Hi-Fi TTS dataset under CC BY 4.0',
    credit: 'Piper voice by rhasspy (MIT), trained on Cori Samuel\'s recordings in the Hi-Fi Multi-Speaker '
        'English TTS dataset by NVIDIA (CC BY 4.0)',
    sourceUrl: 'https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_GB/cori/medium',
    wordsPerMinute: 142,
  );

  /// The dataset's licence asks for the voice to be called "Jenny (Dioco)".
  static final jenny = _piper(
    archive: 'vits-piper-en_GB-jenny_dioco-medium-int8',
    bytes: 20950036,
    sha256: 'db7ed4edd3c1e28b1afdecd9a77f5cb44db326f687632ffd364be513ec6a11e6',
    model: 'en_GB-jenny_dioco-medium.onnx',
    voice: const PackVoice('jenny_dioco', 'Jenny (Dioco)', Accent.uk, VoiceGender.female),
    licence: 'MIT; Jenny TTS dataset (commercial use permitted with attribution)',
    credit: 'Jenny (Dioco): Piper voice by rhasspy (MIT), trained on the Jenny TTS dataset by Dioco '
        '(github.com/dioco-group/jenny-tts-dataset)',
    sourceUrl: 'https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_GB/jenny_dioco/medium',
    wordsPerMinute: 157,
  );

  /// Everything offered in Settings, best first.
  static final all = [kokoro, linda, norman, cori, jenny];

  static VoicePack? pack(String key) => all.where((p) => p.key == key).firstOrNull;
}
