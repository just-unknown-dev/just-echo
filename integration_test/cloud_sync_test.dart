// End-to-end check of sign-in and sync with the real Firebase plugins,
// against the local emulators (never the live project):
//
//   firebase emulators:start --only auth,firestore
//   flutter test integration_test/cloud_sync_test.dart -d windows --dart-define=FIREBASE_EMULATOR=true
//
// The Firestore emulator enforces firestore.rules, so this also checks the
// security rules.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/services/cloud/cloud_support.dart';
import 'package:just_echo/services/cloud/firebase_cloud_auth.dart';
import 'package:just_echo/services/cloud/firestore_remote_store.dart';
import 'package:just_echo/services/cloud/sync_meta_store.dart';
import 'package:just_echo/services/cloud/sync_service.dart';

SyncService _device(SessionRepository repo) => SyncService(
  repo: repo,
  remote: FirestoreRemoteStore(),
  meta: InMemorySyncMetaStore(),
  onSessionsChanged: () async {},
  readSettings: () => const AppSettings(),
  applyRemotePrefs: (_) async {},
  debounce: Duration.zero,
);

PracticeSession _sample(String title) => PracticeSession(
  mode: PracticeMode.eli5,
  createdAt: DateTime.now(),
  durationMs: 45000,
  title: title,
  accent: Accent.uk,
  levels: const [0.2, 0.7, 0.4],
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign up, sync between two devices, rules, delete account', (tester) async {
    expect(CloudSupport.useEmulator, isTrue, reason: 'run with --dart-define=FIREBASE_EMULATOR=true');
    expect(await CloudSupport.start(), isTrue);

    final auth = FirebaseCloudAuth();
    await auth.start();
    final email = 'e2e-${DateTime.now().millisecondsSinceEpoch}@example.com';
    expect(await auth.createAccount(email, 'secret123', displayName: 'Test User'), isNull);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    final uid = auth.user.value!.uid;
    expect(auth.user.value!.email, email);

    // Device A records offline, then signs in: its practice uploads.
    final repoA = InMemorySessionRepository();
    final kept = await repoA.save(_sample('How the internet works'));
    final doomed = await repoA.save(_sample('Inflation'));
    final a = _device(repoA);
    await a.start(uid);
    expect(a.phase.value, SyncPhase.idle, reason: a.lastError.value ?? '');

    final docs = await FirebaseFirestore.instance.collection('users/$uid/sessions').get();
    expect(docs.docs.map((d) => d.id).toSet(), {kept.syncId, doomed.syncId});
    expect(docs.docs.first.data()['serverAt'], isA<Timestamp>());

    // Device B pulls the history.
    final repoB = InMemorySessionRepository();
    final b = _device(repoB);
    await b.start(uid);
    expect((await repoB.all()).map((s) => s.title).toSet(), {'How the internet works', 'Inflation'});

    // B deletes one; A receives the deletion.
    final onB = (await repoB.all()).firstWhere((s) => s.syncId == doomed.syncId);
    await repoB.delete(onB.id!);
    await b.syncNow();
    await a.syncNow();
    expect((await repoA.all()).map((s) => s.syncId), [kept.syncId]);

    // Rules: another user's data is off limits, and writes need serverAt.
    await expectLater(
      FirebaseFirestore.instance.doc('users/someone-else/sessions/x').get(),
      throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied')),
    );
    await expectLater(
      FirebaseFirestore.instance.doc('users/$uid/sessions/bad').set({'updatedAt': 1, 'deleted': false}),
      throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied')),
    );

    // Account deletion removes the cloud copy and the account.
    await a.stop();
    await b.stop();
    await FirestoreRemoteStore().deleteAll(uid);
    expect((await FirebaseFirestore.instance.collection('users/$uid/sessions').get()).docs, isEmpty);
    expect(await auth.deleteAccount(), isNull);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    expect(FirebaseAuth.instance.currentUser, isNull);
  });
}
