# On-device speech recognition

Just Echo transcribes takes with a speech model that runs on the device. Audio never leaves the phone. The model is an optional one-time download (75 MB) from Settings; until it is installed, and on the web, analysis stays in **preview** (real timing and pauses, sample words), and results say so.

## The choice

**sherpa-onnx (Apache-2.0) running the icefall Zipformer transducer trained on GigaSpeech, int8** (`k2-fsa/sherpa-onnx-zipformer-gigaspeech-2023-12-12`, Apache-2.0).

Why this one:

- **Indian English accuracy** is on par with the best phone-sized model tested (17.7% vs 16.7% WER pooled over five Indian speakers; better on three of them).
- **It keeps fillers.** GigaSpeech's transcripts include "um"/"uh" (its scoring script strips them), so the model writes them out. On real Indian conversational speech it kept 46% of hesitations; about 3 in 4 of those it reported were real. Parakeet 110M kept **none**, and Whisper kept almost none.
- **Word timing and confidence.** Token start times and per-token log-probabilities feed the filler, backtrack, mumble, pace, script-check and highlight-reel features.
- **Smallest and fastest:** 75 MB download, about 1.6× faster than Parakeet 110M on CPU.

Trade-offs: output is lower case without punctuation (fine for the analysers; the transcript reads in lower case). It is weaker on the two Southern British speakers in the test set (24.6% vs Parakeet's 20.2%). The ONNX export fails on inputs longer than ~45 s, so takes are cut into ≤25 s pieces at pauses (`ChunkPlanner`).

## Evaluation (2026-10-26)

**Data:** the Edinburgh International Accents of English Corpus (EdAcc, CC BY-SA 4.0). It is conversational Zoom speech with professionally transcribed hesitations. Indian English: 415 clips from 5 speakers (test and dev splits). US: 58 clips, 9 speakers. Southern British: 50 clips, 2 speakers. Clips up to 30 s, about 52 minutes in all. The AI4Bharat Svarah benchmark would be the natural Indian-English set, but it needs a Hugging Face login and accepting terms.

**Method:** sherpa-onnx 2.0 Python, int8 models, greedy decoding, 2 threads on an i7-13700HX. WER uses Whisper's English normaliser and ignores fillers. "Fillers kept" is hesitations in the output divided by hesitations in the reference, per clip.

| Model | Download | Indian WER (5 spk) | US WER | UK WER | Fillers kept (Indian) | Word times / scores | CPU RTF |
|---|---|---|---|---|---|---|---|
| **Zipformer GigaSpeech** | **75 MB** | 17.7% | 17.1% | 24.6% | **46%** | yes / yes | **0.014** |
| Parakeet TDT 110M (NVIDIA, CC BY 4.0) | 137 MB | 16.7% | 18.1% | 20.2% | 0% | yes / yes | 0.023 |
| Parakeet TDT 0.6B v2 | 661 MB | 13.8% | 13.8% | 12.9% | 18% | yes / yes | 0.084 |
| Parakeet TDT-CTC 110M | 136 MB | 14.6%* | 19.2% | 21.2% | 0% | yes / no | 0.022 |
| Whisper small.en | 375 MB | 15.7%* | 22.7% | 25.0% | 1% | no / no | 0.345 |
| Whisper base.en | 160 MB | 20.1%* | 23.9% | 33.9% | 0% | no / no | 0.095 |
| Moonshine v2 base | 141 MB | 20.8%* | 25.4% | 31.9% | 17% | no / no | 0.032 |

\* Test-split speakers only (3 speakers). On that split the Zipformer scores 13.6% and Parakeet 110M 14.3%.

Ruled out without benchmarking:

- **Android `SpeechRecognizer` on-device.** File input needs API 33 and silently falls back to the microphone where unsupported. Word timing (API 34) gives start offsets only, and confidence comes in 5 buckets. Availability varies by OEM (e.g. reported missing on some Xiaomi Android 15 builds), and en-IN offline support is unclear. Android-only.
- **Vosk** en-in models: 36 MB at 49% WER or 1 GB at 36% WER on NPTEL, with a stale Flutter plugin.
- **Whisper via whisper.cpp:** Whisper drops fillers and hallucinates on silence; base/small are slower; no maintained Flutter wrapper as solid as sherpa-onnx.
- **CrisperWhisper** (keeps fillers): non-commercial licence.

**Confidence calibration.** The word score is the probability of the word's least likely token. That separated misheard words from correct ones better than the mean token probability. For this model a raw 0.48 maps to the app's 0.6 "unclear" line (`SpeechModelSpec.confidenceKnee`). That flags about 26% of misheard words and about 2.5% of correctly heard ones; the uncalibrated 0.6 flagged 16% of correct words.

**Phone speed** was not measured on a mid-range phone. Published sherpa-onnx numbers (Galaxy S10) put Zipformer-class models at RTF ~0.1. Expect 2–6 s for a 1-minute take on a mid-range phone, plus about 1 s to load the model. The x86-64 emulator on the dev PC isn't representative.

## How it works

```
recording (16 kHz WAV) ─▶ voice activity (loudness) ─▶ ChunkPlanner: ≤25 s pieces, cut mid-pause
                                   │                                │
                                   │                     SherpaEngine (background isolate):
                                   │                     load model, decode each piece, free
                                   │                                │ tokens + times + log-probs
                                   ▼                                ▼
                         pauses / freezes              TokenWords: words, end times, calibrated
                                                       confidence; clip ends to voiced stretches
                                                                    │
                                    SpeechAnalyzer: fillers, backtracks, mumbles, pace, script check
```

- `AutoTranscriber` uses `OnDeviceTranscriber` once the model is installed, otherwise `PreviewTranscriber`. If recognition fails for a take (no WAV, damaged file), that take falls back to the preview. The `Transcript` it returns says which engine was used, so results are labelled honestly.
- `SpeechModelManager` handles the download. It is explicit (a button showing the size), resumable (HTTP Range into `.part` files, pause/resume, automatic retries), and verified (size + SHA-256 per file). Files are stored in Android's `no_backup` folder, so 75 MB never goes into Google Drive backups.
- The Dart `getResult()` of sherpa-onnx drops per-token log-probs, so `sherpa_engine.dart` reads the raw JSON result via the package's internal bindings. That is why `sherpa_onnx` is pinned to one version.
- sherpa_onnx is pinned to **1.13.8**: the 2.0.0 Windows package ships no x64 DLLs, which would break the Windows build.

## App size

| | Before | After |
|---|---|---|
| Release AAB file | 62.8 MB | 117.8 MB. That is +30 MB of native libraries for 3 ABIs and +24 MB of ONNX Runtime debug symbols (`BUNDLE-METADATA`, kept by Play for crash reports, never sent to phones) |
| Download per device (arm64) | | +10 MB (`libonnxruntime.so` 8.0 MB + `libsherpa-onnx-c-api.so` 1.9 MB, compressed) |
| Installed native libs (arm64) | | +27 MB uncompressed |
| Speech model (optional) | | 75 MB, downloaded in Settings, stored in `no_backup` |

Flutter already leaves out 32-bit x86, so sherpa-onnx's x86 libraries don't ship.

## Hosting the model

The files are fetched from `huggingface.co/k2-fsa/…` (official sherpa-onnx org) with pinned sizes and SHA-256. To stop depending on a third party, upload the four files to a GitHub release you control. Then put those URLs first in `SpeechModelCatalog` (`urls:` is a mirror list, tried in order); the hashes stay the same. If the files ever change, bump the spec `id`; the old folder is removed automatically.

## Licences and credits

- sherpa-onnx and ONNX Runtime: Apache-2.0 / MIT (bundled native libraries).
- Model: icefall Zipformer GigaSpeech, Apache-2.0 (credited in Settings once installed). GigaSpeech is the training data; the model's own licence is Apache-2.0.
- Test fixture: EdAcc clip, CC BY-SA 4.0 (`test/fixtures/README.md`). Not shipped.

## Testing

- `flutter test`: unit tests cover WAV parsing, token grouping, calibration, chunking, the downloader against a local server (resume, redirects, damaged files, mirrors), the manager and engine switching.
- Real model on the host:

  ```bash
  JUST_ECHO_SPEECH_MODEL_DIR=/path/to/model flutter test test/on_device_model_test.dart
  ```

- On Android: `integration_test/speech_recognition_test.dart` (steps at the top of the file). It downloads the model through Settings, analyses the fixture as a fresh take, and checks the results screen has no preview banner.

## Known limits and next steps

- Hesitations: about half are caught. "Um" is kept far more often than "uh". A next step is flagging voiced stretches with no recognised word as likely hesitations.
- Proper nouns and Indian words ("paneer" → "banil") are often missed. They come out as low-confidence, which the app shows as unclear. Hotword biasing exists in sherpa-onnx but would hide real misreadings in the script check, so it is off.
- No punctuation: sentence breaks in the transcript come from pauses only.
- Takes recorded before the model was installed stay in preview. Re-analysing them from the saved audio would be a small follow-up.
- iOS/macOS builds include the sherpa-onnx frameworks but weren't built or tested here. On iOS, exclude the model folder from iCloud backup.
