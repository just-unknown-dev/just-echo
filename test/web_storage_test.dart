// Runs in a real browser: flutter test --platform chrome test/web_storage_test.dart
@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/storage/session_repository.dart';

void main() {
  test('sessions persist in browser storage across reopen', () async {
    final repo = await JustDbSessionRepository.open();
    await repo.clear();
    final saved = await repo.save(PracticeSession(
      mode: PracticeMode.eli5,
      createdAt: DateTime(2026, 10, 25, 9),
      durationMs: 42000,
      title: "Explain it's simple: quotes ' and \"double\"",
      accent: Accent.us,
      refId: 'e5-01',
      levels: const [0.1, 0.5, 0.9],
    ));
    expect(saved.id, isNotNull);

    // Persistence is written in the background; give it a moment.
    await Future<void>.delayed(const Duration(milliseconds: 800));

    final reopened = await JustDbSessionRepository.open();
    final all = await reopened.all();
    expect(all.length, 1);
    expect(all.single.title, "Explain it's simple: quotes ' and \"double\"");
    expect(all.single.levels.length, 3);

    await reopened.delete(all.single.id!);
    expect(await reopened.all(), isEmpty);
  });
}
