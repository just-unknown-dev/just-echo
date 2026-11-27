# Just Echo

A pocket speech coach: record yourself, play it back with highlights of where
you stumbled, and get coaching on how to recover. Offline-first: analysis runs
on-device and no account is needed; cloud backup and sync are optional.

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
- **Smart tips** (optional): after ELI5 and Journal takes, a small language
  model on the device quotes one part to say better (with a rewrite) and one
  thing that worked.
- **Habits**: streaks, a 5-minute daily plan, progress charts, daily reminders.

## Analysis engine: what is real today

`SpeechAnalyzer` runs one pipeline for every mode:

```
loudness envelope -> voice activity (pauses, freezes)       real
                  -> Transcriber (timed words)               real on device once the
                                                             speech model is downloaded,
                                                             else PREVIEW (sample text)
                  -> detectors (fillers, restarts, rushed,   real
                     unclear, jargon)
                  -> script alignment + scoring              real
                  -> CoachEngine (RuleBasedCoach)            real
then, in the background:
                  -> SmartTipsService (on-device LLM)        real once its model is
                                                             downloaded; optional
```

Speech recognition runs on the device with sherpa-onnx and a 75 MB Zipformer
model (GigaSpeech, Apache-2.0) that people download in Settings; audio never
leaves the device. Until then, and on the web, `AutoTranscriber` falls back to
`PreviewTranscriber`, which lays sample text over the speech detected in the
real recording, and results are labelled "Preview analysis". How the model
was chosen, and how to test or re-host it: `docs/speech-recognition.md`.

**Smart tips** (optional) run after analysis, so results never wait: a
1.3 GB language model (Qwen3.5 2B, Apache-2.0), downloaded in Settings on
devices that pass a memory and storage check, runs on the device with
llama.cpp (llamadart) and writes two tips grounded in the transcript. How it
works, the model choice and the device rules: `docs/smart-tips.md`.

## Stack

- State: [just_signals](https://pub.dev/packages/just_signals); services via
  [just_di](https://pub.dev/packages/just_di)
- Storage: [just_database](https://pub.dev/packages/just_database) (sessions),
  [just_storage](https://pub.dev/packages/just_storage) (settings)
- Optional cloud: firebase_auth (email/password, Google via google_sign_in)
  and cloud_firestore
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

- **Minimum OS**: iOS 16.4 and macOS 14 (llamadart, for smart tips).
- **Windows**: flutter_tts needs `nuget.exe` on PATH to build
  (`winget install Microsoft.NuGet`).
- **First build** downloads llama.cpp for the target (llamadart's build hook);
  no C++ toolchain is needed.
- **Web**: recording, playback and drills work; audio is kept only until the
  page reloads (feedback and history persist). Reminders are not available.
- **Linux**: no reference voice yet (flutter_tts has no Linux support).
- **Studio voice clips**: drop `assets/audio/drills/<us|uk>/<drill-id>.mp3`
  into the app (and list the folder under `flutter: assets:`); the drill
  player uses them instead of device text-to-speech.

Debug and profile builds have Settings > Developer > *Add sample sessions*,
which fills two weeks of history using the real analyzer.

### Cloud backup & sync (optional)

Just Echo is offline-first: everything works without an account. Signing in
(Settings > Account & sync) adds backup and sync through Firebase.

| | Android | iOS | macOS | Web | Windows | Linux |
|---|---|---|---|---|---|---|
| Email/password | yes | yes | yes | yes | yes | no |
| Google | yes | yes | yes | yes | no | no |

What syncs: sessions (scores, transcripts, analysis, loudness envelope) and
the accent/theme/shadow-along preferences. What doesn't: audio recordings,
reminders, onboarding state.

How it works (`lib/services/cloud/`):
- The local database stays the source of truth; the UI never waits on the network.
- Every session has a stable `syncId`; changes push in debounced batches and
  pull by a server timestamp cursor, so a device with a wrong clock can't hide
  changes. Conflicts resolve last-write-wins on `updatedAt`.
- Deleting a synced session leaves a tombstone until the deletion is pushed.
- A live listener brings in other devices' changes while the app is open.
- Offline or failing syncs just retry later; nothing is lost.
- The first sign-in on a device uploads its local practice into the account.
  Signing out keeps practice on the device (optionally removable).
- Deleting the account removes the cloud copy and the sign-in account.

Firestore layout: `users/{uid}` (prefs) and `users/{uid}/sessions/{syncId}`.
`firestore.rules` restricts each user to their own data.

**Setup on a new machine.** `lib/firebase_options.dart`,
`android/app/google-services.json` and `firebase.json` are gitignored, so run:

```bash
flutterfire configure --project=just-echo --platforms=android,ios,macos,web,windows
firebase deploy --only firestore:rules
```

and add `"firestore": {"rules": "firestore.rules"}` to `firebase.json`.

**Before release:**
- Turn on Email/Password and Google in Firebase console > Authentication > Sign-in method.
- Android Google sign-in needs each signing key's SHA-1/SHA-256 registered
  (`firebase apps:android:sha:create <appId> <sha>`); the debug key of the
  development PC is registered, release and Play signing keys are not.
- macOS needs the Keychain Sharing capability (with your Apple team) for
  Firebase Auth.
- Web: add your production domain under Authentication > Settings >
  Authorized domains.

**Testing against the emulators** (needs JDK 21+):

```bash
firebase emulators:start --only auth,firestore
flutter test integration_test/cloud_sync_test.dart -d windows --dart-define=FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

Run the app against the emulators with the same `--dart-define` flags.

### Branding

The logo, "Mirror wave" (a voice wave above a softer reflection), is
drawn in code in `lib/core/brand.dart` and used both in the app
(`BrandIcon`, `BrandGlyph`, `EchoMark`) and for every platform icon and
launch screen. Brand indigo is `#3C3489` (app accent `#4A42B5` in light
mode); dark surfaces use `#101018`. Small icons use simplified 5-bar
(about 20-40 px) and 3-bar (16 px) marks.

To change it, edit `brand.dart`, then:

```bash
flutter test tool/brand/render_brand_test.dart   # sources + macOS, Windows, web icons
dart run flutter_launcher_icons                  # Android, iOS
dart run flutter_native_splash:create            # launch screens
```

Android gets adaptive and themed (monochrome) icons, iOS gets dark and tinted
variants, and the launch screen is indigo (light) or near-black (dark). Linux
uses no app icon yet.

### Screenshots

```bash
flutter test test/screenshots_test.dart --update-goldens --dart-define=SCREENSHOTS=true
```

Renders every main screen at phone and desktop size into `build/screenshots/`.
