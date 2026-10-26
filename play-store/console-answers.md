# Play Console answers for Just Echo

Answers for **Policy and programs > App content**, based on what the app does in version 1.0.0. Where Google gives no official mapping, the answer is marked as a judgment call. Re-check if features change, for example when real speech recognition, analytics or ads are added.

## Privacy policy

- URL: `https://just-echo.web.app/privacy.html` (see README, step 3).
- The same policy is inside the app: **Settings > About > Privacy policy**.

## Ads

- Does your app contain ads? **No.**
- Advertising ID: the app doesn't use it (no `AD_ID` permission in the release manifest). Answer **No** if asked.

## App access

- Choose **All or some functionality is restricted**.
- Instructions for reviewers:

  > No sign-in is needed to practise. Cloud backup is optional: open Settings > Account & sync > Sign in with email and use the test account below.

- Credentials: the reviewer account you created (README, step 4). Don't give a Google account; email and password only.

## Content rating (IARC questionnaire)

- Email: dev@justunknown.com.
- Category: **Reference, News, or Educational**. Pick the closest educational category if the wording differs.
- Violence, fear, sexual content, crude humour, profanity, drugs, alcohol, tobacco, gambling: **No** to all.
- Can users interact or exchange content with each other? **No** (no chat, no sharing between users).
- Does the app share the user's location with others? **No.**
- Digital purchases? **No.**
- Unrestricted internet access (e.g. a browser)? **No.**
- Expected result: the lowest age rating (IARC 3+ / Everyone).

## Target audience and content

- Target age groups: **18 and over** only. This keeps the app outside the Families policy.
- Could the app unintentionally appeal to children? **No.**
- Keep the listing adult-oriented (it is: meetings, interviews, presentations).

## Other declarations

| Declaration | Answer |
| --- | --- |
| News app | No |
| Government app | No |
| Financial features | My app doesn't provide any financial features |
| Health apps | My app doesn't have any health features (the listing says it isn't a medical or speech-therapy app) |
| COVID-19 contact tracing or status | No |
| Data safety | See below |

## Data safety

Key definitions from Google: data processed only on the device is **not collected**. Sending data to a service provider that processes it on your behalf (here Google Firebase) is **not sharing**.

### Overview questions

| Question | Answer |
| --- | --- |
| Does your app collect or share any of the required user data types? | **Yes** (only when the user turns on optional cloud backup) |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (Firebase uses HTTPS/TLS) |
| Which methods of account creation does your app support? | Username and password; OAuth (Sign in with Google) |
| Do you provide a way for users to request that their data is deleted? | **Yes**: in the app, and at `https://just-echo.web.app/delete-account.html` |

### Data types

Mark every collected type as **optional** (users can use the app without an account), **not shared**, and **not processed ephemerally**.

| Category > type | Collected? | Purposes | Why |
| --- | --- | --- | --- |
| Personal info > Email address | Yes | App functionality, Account management | Sign-in (Firebase Authentication) |
| Personal info > Name | Yes | Account management | Display name the user enters, or from Google sign-in |
| Personal info > User IDs | Yes | App functionality, Account management | Firebase user ID that links the backup to the account |
| App activity > Other user-generated content | Yes (judgment call) | App functionality | Backed-up practice history: titles, scores, analysis and transcript words |
| Audio > Voice or sound recordings | **No** | | Recorded and analysed on the device only, never uploaded |
| Location, Contacts, Photos, Files, Calendar, Messages, Health, Financial info | No | | |
| Device or other IDs | No | | The app reads no device IDs |
| App info and performance (crash logs, diagnostics) | No | | No Crashlytics or analytics |

Notes:

- **Firebase's automatic data.** Firebase Authentication also sends a "Firebase user agent" (device model, OS and SDK versions, never linked to a user or device ID) and the IP address (for abuse prevention). Play has no IP address type; Google says to disclose based on how you use it. Just Echo doesn't use either for anything else or infer location, so they aren't declared as separate types. See Firebase's disclosure page: https://firebase.google.com/docs/android/play-data-disclosure
- **Sign in with Google** has no separate Play disclosure page; the email and name it provides are covered above.
- If you later add Firebase Analytics, Crashlytics, ads or cloud speech recognition, this section must be updated before that release.

## Permissions (no declaration forms needed)

| Permission | Why | Play form? |
| --- | --- | --- |
| RECORD_AUDIO | Recording practice takes, only after the user taps record | No |
| POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, VIBRATE | Optional daily reminder (inexact alarm) | No |
| INTERNET, ACCESS_NETWORK_STATE | Optional cloud backup | No |
| USE_BIOMETRIC, USE_FINGERPRINT | Added by Google's sign-in library (Credential Manager) | No |

There are no exact-alarm, foreground-service, background-location or full-screen-intent permissions, so none of those declarations apply.
