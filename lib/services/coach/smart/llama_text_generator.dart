import 'package:flutter/foundation.dart';
import 'package:llamadart/llamadart.dart';

import 'text_generator.dart';

/// Runs a GGUF model on the device with llama.cpp (through llamadart).
///
/// The model loads on the first request and stays loaded until [unload],
/// so takes in quick succession don't pay the load time again. llamadart
/// runs the model in a worker isolate, so the UI stays responsive.
class LlamaTextGenerator implements TextGenerator {
  LlamaTextGenerator(this.modelPath, {this.contextSize = 4096});

  final String modelPath;
  final int contextSize;

  LlamaEngine? _engine;
  Future<LlamaEngine>? _loading;
  bool _cancelled = false;

  Future<LlamaEngine> _ensureLoaded() => _loading ??= _load();

  Future<LlamaEngine> _load() async {
    final watch = Stopwatch()..start();
    try {
      final engine = await LlamaEngine.load(
        LlamaModel(ModelSource.path(modelPath)),
        params: ModelParams(contextSize: contextSize),
      );
      _engine = engine;
      debugPrint('Smart tips model loaded in ${watch.elapsedMilliseconds} ms on ${await engine.getBackendName()}');
      return engine;
    } on LlamaException catch (e) {
      _loading = null;
      throw ModelLoadFailed(e.details == null ? e.message : '${e.message} (${e.details})');
    } catch (e) {
      _loading = null;
      throw ModelLoadFailed('$e');
    }
  }

  @override
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String user,
    required Map<String, dynamic> schema,
    required int maxTokens,
    int? seed,
  }) async {
    _cancelled = false;
    final engine = await _ensureLoaded();
    if (_cancelled) throw const GenerationCancelled();
    try {
      return await engine.createStructuredJson(
        [
          LlamaChatMessage.fromText(role: LlamaChatRole.system, text: system),
          LlamaChatMessage.fromText(role: LlamaChatRole.user, text: user),
        ],
        output: LlamaStructuredOutput<Map<String, dynamic>>.jsonSchema(schema: schema, decoder: (json) => json),
        // Qwen's non-thinking sampling, a little cooler: a 2B model's advice
        // drifts at 0.7. The grammar keeps the JSON valid either way.
        params: GenerationParams(
          maxTokens: maxTokens,
          temp: 0.4,
          topP: 0.8,
          topK: 20,
          penalty: 1.05,
          seed: seed,
        ),
        enableThinking: false,
      );
    } on LlamaException {
      // A cancelled generation ends early, so its JSON doesn't parse.
      if (_cancelled) throw const GenerationCancelled();
      rethrow;
    }
  }

  @override
  void cancel() {
    _cancelled = true;
    _engine?.cancelGeneration();
  }

  @override
  Future<void> unload() async {
    final loading = _loading;
    _loading = null;
    _engine = null;
    if (loading == null) return;
    try {
      await (await loading).dispose();
    } catch (e) {
      debugPrint('Smart tips model unload: $e');
    }
  }
}
