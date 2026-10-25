# Just Echo: Google Play release kit

Everything needed for the first Play Store release of `com.justunknown.justecho` (version 1.0.0, build 1).
Requirements were checked against Google's documentation on 26 October 2026.

| What | Where |
| --- | --- |
| Store listing text and graphics | `fastlane/metadata/android/en-IN/` |
| Play Console answers (Data safety, content rating, declarations) | [console-answers.md](console-answers.md) |
| Privacy policy and account-deletion pages, ready to host | [site/](site/) |
| Generator for screenshots, graphics and pages | `tool/store/play_store_test.dart` |

## Store listing

Upload these in **Grow users > Store presence > Main store listing**. The folder layout also works with `fastlane supply`.

| Field | Limit | File |
| --- | --- | --- |
| App name | 30 | `title.txt`: "Just Echo: Speaking Coach" (25) |
| Short description | 80 | `short_description.txt` (73) |
| Full description | 4000 | `full_description.txt` (about 2,300) |
| Release notes, build 1 | 500 | `changelogs/1.txt` (380) |
| App icon | 512x512 PNG | `images/icon.png` (full-bleed square; Play rounds it) |
| Feature graphic | 1024x500, no alpha | `images/featureGraphic.png` |
| Phone screenshots | 2 to 8, 9:16 | `images/phoneScreenshots/` (8 at 1080x1920) |
| 7-inch tablet | 4+, 16:9, at least 1080 px | `images/sevenInchScreenshots/` (4 at 1920x1080) |
| 10-inch tablet | 4+, 16:9, at least 1080 px | `images/tenInchScreenshots/` (4 at 1920x1080) |

All screenshots are 24-bit PNGs (no transparency) of the real app, and meet Play's bar for featuring (at least 4 at 1080 px or more, real UI in the first three, captions under 20% of the image).

Suggested alt text (up to 140 characters each):

1. Today screen with a 5-minute warm-up plan, a 5-day streak and a Random paragraph card.
2. Read aloud screen showing a paragraph about Bengaluru traffic with difficulty filters.
3. Pronunciation drill with tappable focus words and their stress patterns.
4. Pacing drill of Nehru's Tryst with Destiny with pauses and emphasis marked.
5. Explain it simply: explain how UPI payments work in 60 seconds, with words to avoid.
6. Stress guide for "mobile" in Indian English, with the US pattern for comparison.
7. Results with a score, pace, freezes and a highlight reel of the recording.
8. Progress screen with streak calendar and practice charts.

Set the **default language to English (India), en-IN**, when you create the app. To add US English as well, copy the `en-IN` folder to `en-US`.

To regenerate everything after UI or content changes:

```bash
flutter test tool/store/play_store_test.dart
```

## One-time setup

### 1. Create your upload key

Run this yourself and keep the file and passwords somewhere safe (a password manager plus an offline backup). Losing it means asking Google for an upload key reset.

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

Then create `android/key.properties` (already gitignored, never commit it):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=C:/path/to/upload-keystore.jks
```

Without this file, release builds are signed with the debug key and Play rejects them. The build log warns when that happens.

### 2. Build the app bundle

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Checked on 26 October 2026: target API 36, all native libraries 16 KB-aligned, no advertising ID, exact-alarm or foreground-service permissions.

### 3. Host the privacy policy and deletion pages

Play needs both on a public web address (not a PDF). The app links to them from `lib/app/app_info.dart`, which currently expects Firebase Hosting on the existing `just-echo` project:

- https://just-echo.web.app/privacy.html
- https://just-echo.web.app/delete-account.html

To publish there, add a `hosting` section to `firebase.json` with `"public": "docs/play-store/site"`, then run `firebase deploy --only hosting`. If you host them anywhere else, update the two URLs in `app_info.dart` and regenerate.

### 4. Firebase fingerprints for Google sign-in

Play re-signs the app with its own key, so Google sign-in fails for Play installs until Firebase knows that key. After your first upload, open **Play Console > Test and release > App integrity > App signing** and copy the SHA-1 and SHA-256 of the **app signing key** (and of your upload key) into **Firebase console > Project settings > Your apps > Android app > Add fingerprint**. Then download the new `google-services.json` and rebuild.

## Release steps in Play Console

1. **Create app**: name "Just Echo: Speaking Coach", default language English (India), App, Free.
2. **Store listing**: upload the files above. Category: Education. Contact email: dev@justunknown.com, website: https://justunknown.com.
3. **App content**: answer every declaration using [console-answers.md](console-answers.md).
4. **Reviewer test account**: create an email/password account in the app (or in Firebase console > Authentication > Add user) for Google's reviewers. It must not expire and must not use 2-step sign-in. Enter it under App access.
5. **Closed testing first**: new personal developer accounts must run a closed test with at least **12 testers opted in for 14 days in a row** before they can apply for production. Upload the bundle to a closed testing track, invite testers by email list or Google Group, and keep them opted in.
6. **Apply for production** from the Dashboard after the 14 days. Review usually takes up to 7 days.

## Before going to production

- **Speech recognition is still a preview.** Pace, pauses and freezes come from the real recording, but transcripts, fillers and word feedback use sample text (the app and the listing both say so). Adding on-device speech recognition during the closed test would make the app match what people expect from the screenshots.
- **The developer name in Play Console must match "JustUnknown"**, as written on the account-deletion page and in the privacy policy, or update `AppInfo.developer`.
- **Have the privacy policy reviewed** by someone who knows Indian data-protection law (DPDP Act 2023) before launch; it describes exactly what the app does, but it is not legal advice.
- **Build warnings to watch**: some plugins don't yet support Flutter's built-in Kotlin. Builds work today; upgrade those plugins when new versions come out.
