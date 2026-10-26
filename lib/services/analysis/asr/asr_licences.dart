import 'package:flutter/foundation.dart';

import 'speech_model_catalog.dart';

/// Adds the notices for speech recognition parts that aren't Dart packages
/// to Settings > Open-source licences: ONNX Runtime (bundled inside the
/// sherpa-onnx plugin) and the downloadable model.
void registerSpeechLicences() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['ONNX Runtime'], _onnxRuntimeMit);
    final model = SpeechModelCatalog.recommended;
    yield LicenseEntryWithLineBreaks(
      [model.name],
      'The optional speech model is downloaded on request from ${model.sourceUrl}.\n\n'
      '${model.credit}. Licensed under the Apache License, Version 2.0: '
      'https://www.apache.org/licenses/LICENSE-2.0',
    );
  });
}

const _onnxRuntimeMit = '''MIT License

Copyright (c) Microsoft Corporation

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.''';
