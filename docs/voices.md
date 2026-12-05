# Reading voices

The reference reading (Listen on drills and Read aloud, Play original on results) can use a voice the learner picks, separately for each accent, in **Settings > Reading voice**:

- **Automatic**: the device's usual voice for the accent, or the closest installed one (Indian English falls back to UK, then US). A drill with a bundled studio clip plays the clip instead.
- **A device voice**: any offline text-to-speech voice the device lists for the accent (flutter_tts `getVoices`).
- **A downloaded voice**: free neural voices, downloaded on request and run on the device with sherpa-onnx, offline.

The choice is saved per device (`AppSettings.voices`, ids `device/<name>` or `<pack key>/<voice key>`) and never synced, since voices are installed per device. A saved voice that is no longer there (uninstalled, pack removed) reads as automatic.

## Code

```
lib/services/audio/
  reference_voice.dart        playback and highlighting for every kind of voice
  windows_speech.dart         Windows' own engine with word timings (and a voice by name)
  voices/
    voice_catalog.dart        VoicePack / PackVoice + VoiceCatalog (files, mirrors, SHA-256, speaker ids)
    voice_library.dart        DeviceVoice, VoiceChoice (Auto / Device / Neural), VoiceLibrary.resolve
    neural_tts*.dart          NeuralTts: sherpa-onnx in a worker isolate (stub on the web)
    voice_licences.dart       entries in Settings > Open-source licences
lib/features/settings/voices_screen.dart   the picker, previews and downloads
windows/runner/windows_speech.cpp          "voice" argument: a display name
```

Downloads reuse the speech model's resumable, SHA-checked `ModelManager`, one folder per pack (`voice_models/<key>`, `no_backup` on Android), because a manager deletes other folders beside its own. Archives (`.tar.bz2`, `.zip`) are unpacked in a background isolate after their checksum passes (`ModelFile.unpack`), then deleted; a marker file records that they were unpacked.

## The catalog

| Pack | Voices | Download | Licence |
|---|---|---|---|
| Kokoro-82M v1.0 (fp32) | US: Heart, Bella, Nicole, Sarah, Michael, Fenrir, Puck. UK: Emma, Isabella, George, Fable, Lewis | 375 MB | Apache-2.0 |
| Piper `en_US-ljspeech-medium` (int8) | Linda (US, female) | 21 MB | MIT; LJ Speech is public domain |
| Piper `en_US-norman-medium` (int8) | Norman (US, male) | 21 MB | MIT; LibriVox recordings, public domain |
| Piper `en_GB-cori-medium` (int8) | Cori (UK, female) | 21 MB | MIT; Hi-Fi TTS dataset, CC BY 4.0 |
| Piper `en_GB-jenny_dioco-medium` (int8) | Jenny (Dioco) (UK, female) | 21 MB | MIT; Jenny dataset, commercial use with attribution |

- **Kokoro** sounds the most natural and has many voices, but it is large and slow: on a laptop Core i7-13700HX (4 threads) it makes a 2-second sentence in about 1.7 s, plus about 2.5 s to load, and phones are slower. The int8 export is about 3x slower on x64, so the full-precision model is used. Its Chinese files are not downloaded; the US and UK lexicons are. Files come from the sherpa-onnx export on Hugging Face (`csukuangfj/kokoro-multi-lang-v1_0`), pinned to a commit with `main` as a fallback, plus `espeak-ng-data.zip` from the sherpa-onnx GitHub releases.
- **Piper** voices are small and quick (a 2-second sentence in about 1 s), one voice each, from the sherpa-onnx GitHub releases. Voices trained on research-only data (such as `lessac`) are left out. Jenny's dataset licence asks for the name "Jenny (Dioco)".
- There is **no downloadable Indian English voice** yet: neither Kokoro nor Piper has one.
- Every voice needs **eSpeak NG's data** (GPL-3.0) to turn words missing from a lexicon into phonemes. It is downloaded with the voices, and its notice is in the licences page. Note that eSpeak NG is also compiled into the sherpa-onnx libraries.

Kokoro's speaker ids are those of `kokoro-multi-lang-v1_0` (alphabetical: 3 is af_heart, 16 am_michael, 21 bf_emma, 26 bm_george…). As a check, the median pitch of each voice was measured: the women came out at 186–227 Hz and the men at 126–152 Hz. For British voices Kokoro is given eSpeak NG's voice `en` (its British English; there is no voice named `en-gb`), and `en-us` for American.

`VoicePack.wordsPerMinute` is each voice's pace at speed 1.0, measured on a sample paragraph. A reading's speed is the drill's target pace divided by it, kept between 0.7 and 1.4.

## Playback and highlighting

- **Device voices** play through flutter_tts (word events where the platform sends them, else estimated timing), except on **Windows**, where `windows_speech.cpp` synthesises with WinRT and reports each word's start time; Dart plays the WAV and highlights from the playback position. A device voice is chosen with `setLanguage` then `setVoice` (Apple platforms by identifier); on Windows by display name.
- **Downloaded voices** are spoken a part at a time: sentences, with sentences over 20 words split after a comma (`ReferenceVoice.spokenParts`). The next part is made while one plays, and `play()` returns once the first part starts, so shadowing records along with it. Each part's audio is trimmed to short silences, and its words are highlighted by syllable-weighted timing over the voiced span. The last 48 parts made are kept in memory, so replays are instant.
- Screens call `ReferenceVoice.prepare` when a drill or paragraph opens, so its first three parts are usually ready before Listen. While a part is still being made, `preparing` is true and the buttons show a spinner.
- If a downloaded voice fails to make the first part, the device's voice reads instead.
- One model stays loaded in the worker. It is freed after 2 minutes unused, when a phone app goes to the background, and when a pack is removed. Kokoro uses a few hundred MB of memory while loaded.
- flutter_tts sends its events to the instance created last, so all readings share one `FlutterTts`, and the reading speaking receives its events.

On Linux, which has no text-to-speech voices of its own, a downloaded voice gives drills a reference voice. On the web, downloaded voices aren't offered.

## Adding a voice

1. Pick a voice whose model *and* training data allow commercial use, and check the attribution its licence asks for.
2. Add a `VoicePack` to `VoiceCatalog` with each file's exact size and SHA-256. Measure `wordsPerMinute` by timing a sample paragraph at speed 1.0. For a single-voice Piper model, use `_piper(...)`.
3. Give the pack a new `key` (it names the folder and saved choices). When files change, change `id` to replace an old download.
4. Try it with a host test that loads the files through `NeuralTts` (see how `test/on_device_model_test.dart` finds the sherpa-onnx libraries), then run `test/voices_test.dart`.
