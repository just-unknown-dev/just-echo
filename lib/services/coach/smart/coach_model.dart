import '../../analysis/asr/speech_models.dart';

/// A small language model, in one GGUF file, that writes smart tips.
class CoachModelSpec implements DownloadableModel {
  const CoachModelSpec({
    required this.id,
    required this.name,
    required this.file,
    required this.licence,
    required this.credit,
    required this.sourceUrl,
    this.contextSize = 4096,
  });

  /// Folder name on disk. Change it when the file changes.
  @override
  final String id;

  /// Shown to people, e.g. "Qwen3.5 2B".
  @override
  final String name;

  final ModelFile file;
  final String licence;

  /// Attribution shown in the app.
  final String credit;
  final String sourceUrl;

  /// Tokens of prompt plus reply the model is loaded with. Memory grows
  /// with it; a long journal take and its reply fit well inside 4096.
  final int contextSize;

  @override
  List<ModelFile> get files => [file];

  @override
  int get totalBytes => file.bytes;
}

/// The smart tips models Just Echo knows how to download.
///
/// Mirrors are pinned to a repository commit, because a re-upload on `main`
/// would change the file and fail its SHA-256 check. How the model was
/// chosen: docs/smart-tips.md.
class CoachModelCatalog {
  static const _repo = 'https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/resolve';
  static const _revision = 'f6d5376be1edb4d416d56da11e5397a961aca8ae';

  /// Qwen3.5 2B Instruct, 4-bit (Q4_K_M) GGUF by Unsloth. Apache-2.0, follows
  /// instructions and writes plain English well for its size, and runs in
  /// about 2 GB of memory.
  static const qwen35_2b = CoachModelSpec(
    id: 'qwen3.5-2b-q4km-v1',
    name: 'Qwen3.5 2B',
    file: ModelFile(
      name: 'Qwen3.5-2B-Q4_K_M.gguf',
      urls: [
        '$_repo/$_revision/Qwen3.5-2B-Q4_K_M.gguf',
        // Same bytes while main is unchanged; the SHA-256 check guards it.
        '$_repo/main/Qwen3.5-2B-Q4_K_M.gguf',
      ],
      bytes: 1280835840,
      sha256: 'aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223',
    ),
    licence: 'Apache-2.0',
    credit: 'Qwen3.5 by the Qwen team (Alibaba Cloud), Apache 2.0; GGUF by Unsloth',
    sourceUrl: 'https://huggingface.co/unsloth/Qwen3.5-2B-GGUF',
  );

  /// The model offered in Settings.
  static const recommended = qwen35_2b;
}
