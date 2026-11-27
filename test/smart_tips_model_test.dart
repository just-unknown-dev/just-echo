// Runs the real smart tips model on two sample takes and prints its tips,
// to check the prompt end to end. It needs the model file (about 1.3 GB),
// so it is skipped unless you point it at it:
//
//   JUST_ECHO_COACH_MODEL=/path/to/Qwen3.5-2B-Q4_K_M.gguf \
//   LLAMADART_BACKEND_MODULE_DIR=build/native_assets/windows \
//   flutter test test/smart_tips_model_test.dart
//
// An installed app keeps the model in its coach_models folder (no_backup on
// Android). The test runner doesn't ship llama.cpp's backend modules (the
// app does), so point LLAMADART_BACKEND_MODULE_DIR at the folder the build
// hook fills (build/native_assets/<platform>, after any `flutter test` or
// `flutter build`).
@Tags(['model'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/coach/smart/coach_model.dart';
import 'package:just_echo/services/coach/smart/llama_text_generator.dart';
import 'package:just_echo/services/coach/smart/smart_tips_prompt.dart';

import 'support/takes.dart';

void main() {
  final path = Platform.environment['JUST_ECHO_COACH_MODEL'];
  final skip = path == null ? 'Set JUST_ECHO_COACH_MODEL to the GGUF file' : null;
  late LlamaTextGenerator generator;

  setUpAll(() {
    if (path != null) generator = LlamaTextGenerator(path, contextSize: CoachModelCatalog.recommended.contextSize);
  });
  tearDownAll(() async {
    if (path != null) await generator.unload();
  });

  Future<void> check(PracticeSession take) async {
    expect(SmartTipsPrompt.unavailableReason(take), isNull);
    final watch = Stopwatch()..start();
    final json = await generator.generateJson(
      system: SmartTipsPrompt.system,
      user: SmartTipsPrompt.user(take),
      schema: SmartTipsPrompt.schema(take.mode),
      maxTokens: SmartTipsPrompt.maxTokens,
      seed: 7,
    );
    final tips = SmartTipsPrompt.parse(json, take.analysis!);
    // ignore: avoid_print
    print('--- ${take.title} (${watch.elapsedMilliseconds} ms)\n'
        'raw: $json\n'
        '${tips.map((t) => '[${t.kind.name}] ${t.title}\n  ${t.body}\n  quote: ${t.quote} @${t.atMs}\n  try: ${t.phrases}').join('\n')}');
    // Praise first when it survives the checks, then the improvement.
    expect(tips.length, inInclusiveRange(1, 2));
    final improve = tips.last;
    expect(improve.kind, isNot(TipKind.praise));
    expect(improve.quote, isNotNull, reason: 'the improvement should quote what was said');
    expect(improve.atMs, isNotNull);
    expect(improve.phrases, hasLength(1), reason: 'and show a better way to say it');
  }

  const slow = Timeout(Duration(minutes: 5));
  test("writes grounded tips for an Explain Like I'm Five take", () async => check(await vaccinesTake()),
      skip: skip, timeout: slow);
  test('writes grounded tips for a journal take', () async => check(await changedMindTake()),
      skip: skip, timeout: slow);
}
