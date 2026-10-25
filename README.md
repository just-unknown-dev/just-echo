# Just Echo

A pocket speech coach: record yourself, play it back with highlights of where
you stumbled, and get coaching on how to recover. Fully on-device, no account.

## Features (v1)

- **Pronunciation Echo**: 24 drills; listen to a reference voice, then echo it
  (or shadow along). Word-by-word script check, stress hints (US/UK).
- **Pacing & Rhythm Echo**: 14 passages (6 public-domain speeches) with pause
  and emphasis marks; scores pace and pauses landed.
- **Explain Like I'm Five**: 60-second explanations from a 60-topic library,
  your own topic, or terms extracted from pasted notes; flags jargon.
- **Voice Journal**: a daily prompt, 2-3 minutes of free speech.
- **Highlight Reel**: waveform with tappable markers (fillers, pauses, freezes,
  restarts, unclear/rushed/missed words), transcript, and moments list.
- **Recovery Coach**: rule-based tips with transitional phrases for freezes
  and restarts, plus filler, pace, clarity and jargon advice.
- **Habits**: streaks, a 5-minute daily plan, progress charts, daily reminders.

## Analysis engine: what is real today

`SpeechAnalyzer` runs one pipeline for every mode:

```
loudness envelope -> voice activity (pauses, freezes)       real
                  -> Transcriber (timed words)               PREVIEW (placeholder)
                  -> detectors (fillers, restarts, rushed,   real
                     unclear, jargon)
                  -> script alignment + scoring              real
                  -> CoachEngine (RuleBasedCoach)            real
```

Only the transcript is placeholder text (`PreviewTranscriber`), laid over the
speech detected in the real recording. To ship real recognition, implement
`Transcriber` (lib/services/analysis/transcriber.dart), for example with a
Whisper or sherpa-onnx model on native and the browser's speech recognition on
web, and swap it in `lib/app/services.dart`. Recordings are 16 kHz mono WAV,
the format those models expect.

An optional on-device LLM coach (e.g. Gemma) can implement `CoachEngine`.

## Stack

- State: [just_signals](https://pub.dev/packages/just_signals); services via
  [just_di](https://pub.dev/packages/just_di)
- Storage: [just_database](https://pub.dev/packages/just_database) (sessions),
  [just_storage](https://pub.dev/packages/just_storage) (settings)
- go_router, record, audioplayers, flutter_tts, fl_chart,
  flutter_local_notifications

## Layout

```
lib/
  app/        state (AppState), DI, router, demo data
  core/       theme, shared widgets, waveforms, record button
  data/       models, bundled content, repositories
  services/   analysis, coach, audio, habits, reminders
  features/   screens (today, practice, eli5, journal, results, progress, settings)
```

## Running

```bash
flutter run -d windows    # or chrome, an Android device, etc.
flutter test
```

- **Windows**: flutter_tts needs `nuget.exe` on PATH to build
  (`winget install Microsoft.NuGet`).
- **Web**: recording, playback and drills work; audio is kept only until the
  page reloads (feedback and history persist). Reminders are not available.
- **Linux**: no reference voice yet (flutter_tts has no Linux support).
- **Studio voice clips**: drop `assets/audio/drills/<us|uk>/<drill-id>.mp3`
  into the app (and list the folder under `flutter: assets:`); the drill
  player uses them instead of device text-to-speech.

Debug and profile builds have Settings > Developer > *Add sample sessions*,
which fills two weeks of history using the real analyzer.

### Branding

The logo (a speech bubble with voice bars, plus an offset "echo" outline) is
drawn in code in `lib/core/brand.dart` and used both in the app
(`BrandIcon`, `BrandGlyph`, `EchoMark`) and for every platform icon and
launch screen. Brand teal is `#0F766E`; dark surfaces use `#0F1417`.

To change it, edit `brand.dart`, then:

```bash
flutter test tool/brand/render_brand_test.dart   # source PNGs + web icons
dart run flutter_launcher_icons                  # Android, iOS, macOS, Windows
dart run flutter_native_splash:create            # launch screens
```

Android gets adaptive and themed (monochrome) icons, iOS gets dark and tinted
variants, and the launch screen is teal (light) or near-black (dark). Linux
uses no app icon yet.

### Screenshots

```bash
flutter test test/screenshots_test.dart --update-goldens --dart-define=SCREENSHOTS=true
```

Renders every main screen at phone and desktop size into `build/screenshots/`.
