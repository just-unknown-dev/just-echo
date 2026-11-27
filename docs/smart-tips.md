# Smart tips (on-device language model)

After an Explain Like I'm Five or Voice Journal take, an optional language model on the device reads what the speaker said and writes two personal tips: **one part to say better**, quoted from the take with a rewrite to try, and **one thing that worked**. Nothing leaves the device. The model is a one-time 1.3 GB download from Settings, offered only to devices that pass a spec check; smart tips can be switched off without deleting it.

Results never wait for it: analysis and the rule-based coach finish as before, the results screen opens, and the tips appear in a "Personal tips" section a minute or so later (with progress shown meanwhile). They are saved into the take's analysis (`SpeechAnalysis.smartTips`, `smartTipsBy`), so they survive restarts and sync with the rest of the history.

## Code

```
lib/services/coach/smart/
  coach_model.dart            CoachModelSpec + CoachModelCatalog (the GGUF file, pinned mirrors, SHA-256)
  device_check.dart           the spec rules (pure, tested)
  device_specs*.dart          reading RAM / free storage / 64-bit per platform
  smart_tips_prompt.dart      prompt, JSON schema, and checking the answer against the transcript
  text_generator.dart         TextGenerator interface (fakes in tests)
  llama_text_generator.dart   llama.cpp through llamadart
  smart_tips_service.dart     download state, device check, one-at-a-time queue, pause/resume, idle unload
lib/features/settings/smart_tips_tile.dart    Settings entry
lib/features/results/results_screen.dart      _SmartTipsSection
```

`AppState.completeTake` queues a take when smart tips are on, the model is installed and the take qualifies (`SmartTipsPrompt.unavailableReason`): free speech only, a real transcript (not preview), at least 25 words. `AppState.writeSmartTips` saves the result. The download reuses the speech model's resumable, SHA-checked `ModelManager`, in its own `coach_models` folder (`no_backup` on Android).

## The choice

**Qwen3.5 2B, Q4_K_M GGUF** (`unsloth/Qwen3.5-2B-GGUF`, Apache-2.0, 1,280,835,840 bytes), run by **llama.cpp through [llamadart](https://pub.dev/packages/llamadart)** (MIT).

- **Size and licence.** About 1.3 GB to download and roughly 2 GB of memory while running. Apache-2.0, like the speech model, with no use-policy strings attached.
- **Runtime.** llamadart ships prebuilt llama.cpp for Android, iOS, macOS, Windows (x64 and arm64) and Linux through a build hook, with grammar-constrained JSON output, cancellation, and inference off the UI isolate. It needs **iOS 16.4+ and macOS 14+**, so the app's deployment targets were raised to those.
- **Alternatives.** Gemma 4 E2B is also Apache-2.0 but its GGUF is about 3 GB; Qwen3.5 0.8B is half the size but noticeably weaker at following the instructions below; Llama 3.2 carries the Llama licence. flutter_gemma (LiteRT-LM) was the other runtime option, but llama.cpp's structured output and GGUF's model choice won.

The mirrors are pinned to repository commit `f6d5376b…` (the file's SHA-256 is checked whichever mirror serves it). To stop depending on Unsloth's repository, host a byte-identical copy and put its URL first in `CoachModelCatalog`.

llamadart's build hook bundles only llama.cpp (`hooks.user_defines` in `pubspec.yaml`), and only the CPU backend on Android, where its Vulkan path is experimental. Windows and Linux get CPU and Vulkan; Apple platforms use Metal.

## Device check

Run when Settings shows the tile, and again right before downloading. Rules (`DeviceCheck`):

| Check | Blocks the download | Warns ("may be slow") |
|---|---|---|
| Memory | under 4 GB (reported < 3200 MiB) | 4 to 6 GB (reported < 5000 MiB) |
| Processor | 32-bit only (no llama.cpp build) | |
| Free storage | under what's left to download + 500 MB | |

A blocked device sees each reason with its own figures ("This device has 3 GB of memory (RAM). The AI model needs at least 4 GB to run.", "This device: 3 GB of memory, 20 GB free storage.") and a disabled Download button. Storage is the one fixable problem, so that case also gets **Check again**. Unknown values never block. Sources: `device_info_plus` for Android and iOS (RAM, free storage, ABIs), macOS and Windows (RAM); `statvfs`/`GetDiskFreeSpaceExW` for desktop free storage; `/proc/meminfo` on Linux.

If the model still can't load (for example, too little free memory at that moment), the take shows "Couldn't write personal tips" with **Try again**, and Settings explains the failure.

## Prompt design

A 2B model gives poor open-ended advice, so the prompt is narrow (`SmartTipsPrompt`):

- **Words and ideas only.** The rule-based coach already measures fillers, pauses, freezes and pace, so the model is told to leave those alone.
- **A fixed shape, enforced by grammar:** `improve` (kind, the words they said, a better way to say it, title, body) and then `praise` for a different part. Writing the weak spot first stops both tips landing on the same sentence. The ELI5 prompt steers toward detected jargon; the journal prompt toward where the story is hardest to follow.
- **One worked example** (on a different topic) in the system prompt. Without it the model echoed key names as titles and wrote 40-word quotes.
- **Checked against the transcript.** Each tip must quote words that were really said (matching ignores case, punctuation, hesitations, a few soft fillers and repeats); the quote's position becomes the tip's play-from time. Tips that misquote, praise a filler, repeat the improved part, or lack a usable rewrite are dropped. If the improvement doesn't survive, the model is asked once more with another seed.
- **Sampling:** Qwen's non-thinking settings, cooled to temperature 0.4 (0.7 gave more drifting advice), thinking off, at most 480 tokens.

Quality is decent rather than perfect: across seeds, the improvement usually targets the right sentence with a faithful rewrite, but a rewrite occasionally invents a detail, and ELI5 word swaps can be debatable. The results screen says the tips are AI-written and can be wrong.

## Speed

Measured on the development Windows PC (llama.cpp on Vulkan): model load 4–17 s (first load slowest), then 18–30 s per take. Phones run it on the CPU and will be slower; expect a minute or so. The model unloads after 2 idle minutes, and on phones it stops and unloads when the app goes to the background (the take is picked up again on return), since phones don't allow GPU work in the background and a loaded model makes the app the first one the system closes. A take that takes over 5 minutes is given up on.

## Testing

```bash
flutter test test/smart_tips_test.dart test/smart_tips_ui_test.dart   # prompt, checks, queue, settings, results

# The real model on two sample takes (prints the tips):
JUST_ECHO_COACH_MODEL=/path/to/Qwen3.5-2B-Q4_K_M.gguf \
LLAMADART_BACKEND_MODULE_DIR=build/native_assets/windows \
flutter test test/smart_tips_model_test.dart
```

The test runner doesn't ship llama.cpp's backend modules, so point `LLAMADART_BACKEND_MODULE_DIR` at the folder the build hook fills (`build/native_assets/<platform>`, present after any `flutter test` or `flutter build`).
