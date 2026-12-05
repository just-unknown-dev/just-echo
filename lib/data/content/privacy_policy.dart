/// The privacy policy, shown in Settings and published as a web page by
/// tool/store/play_store_test.dart (web/privacy.html and ../play-store/site/privacy.html).
/// Keep it true to what the app does; update [privacyPolicyUpdated] with
/// every change.
library;

import '../../app/app_info.dart';

const privacyPolicyUpdated = '6 December 2026';

class PolicySection {
  const PolicySection(this.heading, this.paragraphs);
  final String heading;

  /// Paragraphs; a line starting with "• " is a bullet point.
  final List<String> paragraphs;
}

const privacyPolicy = <PolicySection>[
  PolicySection('In short', [
    '• ${AppInfo.name} works without an account.',
    '• Your voice recordings stay on your device. They are analysed on the device and never uploaded.',
    '• Cloud backup is optional. If you sign in, your practice history and three settings are stored in your '
        'account so you can use them on other devices. Audio is never backed up.',
    '• No ads, no analytics or tracking, and we never sell your data.',
  ]),
  PolicySection('Who we are', [
    '${AppInfo.name} is made by ${AppInfo.developer} (${AppInfo.website}). For any privacy question or request, '
        'email ${AppInfo.supportEmail}.',
  ]),
  PolicySection('Microphone and recordings', [
    '${AppInfo.name} uses the microphone only while you are recording a practice take, after you tap the record '
        'button. Each recording is saved in the app\'s private storage on your device and analysed there to measure '
        'things like pace, pauses and freezes.',
    'Recordings are never sent to us or to anyone else. You can delete a recording from its results screen, or '
        'all of them in Settings. Uninstalling the app removes them too.',
  ]),
  PolicySection('What is stored on your device', [
    '• Practice sessions: date, type, title, length, scores and the analysis of each take.',
    '• Your recordings (see above).',
    '• Settings such as accent, theme and reminder time.',
    'This data stays on your device unless you turn on cloud backup.',
  ]),
  PolicySection('Optional account and cloud backup', [
    'You can create an account with an email address and password, or sign in with Google. Sign-in is provided '
        'by Google Firebase Authentication. We receive your email address, a user ID and your name, if you give '
        'one or sign in with Google. Firebase also processes technical data needed to sign you in securely, such as your IP '
        'address.',
    'While you are signed in, your practice history (the session details and analysis listed above, but not '
        'audio) and three settings (accent, theme and "shadow along") are stored in Google Cloud Firestore in the '
        'Mumbai region (asia-south1), linked to your account. Only you can read or change them. Data is encrypted '
        'in transit and at rest.',
  ]),
  PolicySection('How we use your data', [
    'Only to run the app: to sign you in, back up your practice and keep your devices in sync. We don\'t use it '
        'for advertising or profiling, and we don\'t sell or share it. Google acts as our service provider for '
        'Firebase and processes data on our behalf under its terms.',
  ]),
  PolicySection('Other device features', [
    '• Reference voice: drills are read aloud by your device\'s text-to-speech engine, under that engine\'s own '
        'settings, or by a voice you downloaded, which runs on your device.',
    '• Reminders: daily reminders are scheduled on your device. No server is involved.',
    '• Optional downloads: the speech recognition model and the smart tips AI model are downloaded from Hugging '
        'Face, and extra voices from Hugging Face or GitHub, only when you ask for them in Settings. As with any '
        'download, those sites see your IP address; no recordings or personal data are sent. All of them run on '
        'your device, and smart tips are written there from what you said.',
  ]),
  PolicySection('Keeping and deleting your data', [
    'Data on your device is kept until you delete it in the app or uninstall the app.',
    'Cloud data is kept while your account exists. To delete your account and all of its cloud data, open '
        'Settings, then Account & sync, then Delete account. This takes effect immediately and can\'t be undone. '
        'Practice saved on your device stays there until you remove it.',
    'You can also ask us to delete your account by emailing ${AppInfo.supportEmail} from the address you signed '
        'up with. We\'ll confirm and delete it within 30 days. More details: ${AppInfo.deleteAccountUrl}',
  ]),
  PolicySection('Your choices and rights', [
    'You can use ${AppInfo.name} without an account, sign out at any time, and delete your data as described '
        'above. You can ask us for a copy of your cloud data or to correct it by emailing ${AppInfo.supportEmail}.',
  ]),
  PolicySection('Children', [
    '${AppInfo.name} is meant for adults and is not directed at children. We don\'t knowingly collect personal '
        'data from children. If you believe a child has created an account, contact us and we will delete it.',
  ]),
  PolicySection('Changes to this policy', [
    'If we change this policy, we\'ll update the date at the top and, for important changes, let you know in '
        'the app.',
  ]),
];
