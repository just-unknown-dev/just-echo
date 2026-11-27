/// Runs a language model to produce JSON. The app's one implementation is
/// [LlamaTextGenerator]; tests use fakes.
abstract interface class TextGenerator {
  /// Loads the model if needed (slow the first time), then answers [user]
  /// with JSON that matches [schema].
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String user,
    required Map<String, dynamic> schema,
    required int maxTokens,
    int? seed,
  });

  /// Stops a running [generateJson], which then throws
  /// [GenerationCancelled].
  void cancel();

  /// Frees the model's memory; the next request loads it again.
  Future<void> unload();
}

/// A generation was stopped by [TextGenerator.cancel].
class GenerationCancelled implements Exception {
  const GenerationCancelled();

  @override
  String toString() => 'GenerationCancelled';
}

/// The model couldn't be loaded on this device.
class ModelLoadFailed implements Exception {
  const ModelLoadFailed(this.message);
  final String message;

  @override
  String toString() => 'ModelLoadFailed: $message';
}
