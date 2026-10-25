import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/services/audio/reference_voice.dart';
import 'package:just_echo/services/cloud/remote_store.dart';

void main() {
  group('Accent', () {
    test('parses stored names, old and new', () {
      expect(Accent.fromName('us'), Accent.us);
      expect(Accent.fromName('uk'), Accent.uk);
      expect(Accent.fromName('india'), Accent.india);
      expect(Accent.fromName(null), Accent.us);
      expect(Accent.fromName('klingon'), Accent.us);
    });

    test('Indian English uses the en-IN voice', () {
      expect(Accent.india.locale, 'en-IN');
      expect(Accent.india.voiceFallbacks.first, Accent.india);
    });
  });

  group('Stress hints', () {
    const both = FocusWord('schedule', 'SKEJ-ool', ukStress: 'SHED-yool');
    const usOnly = FocusWord('strategy', 'STRAT-uh-jee');
    const indian = FocusWord('example', 'ig-ZAM-pul', ukStress: 'ig-ZAHM-pul', inStress: 'ig-ZAAM-pul');

    test('Indian English follows UK unless it has its own pattern', () {
      expect(both.stressFor(Accent.india), 'SHED-yool');
      expect(usOnly.stressFor(Accent.india), 'STRAT-uh-jee');
      expect(indian.stressFor(Accent.india), 'ig-ZAAM-pul');
      expect(indian.stressFor(Accent.uk), 'ig-ZAHM-pul');
      expect(indian.stressFor(Accent.us), 'ig-ZAM-pul');
    });

    test('lists only the other patterns that differ', () {
      expect(both.otherStresses(Accent.india), [(Accent.us, 'SKEJ-ool')]);
      expect(both.otherStresses(Accent.us), [(Accent.uk, 'SHED-yool')]);
      expect(usOnly.otherStresses(Accent.india), isEmpty);
      expect(indian.otherStresses(Accent.india), [(Accent.us, 'ig-ZAM-pul'), (Accent.uk, 'ig-ZAHM-pul')]);
    });
  });

  group('Reference voice choice', () {
    test('uses the asked-for voice when installed', () {
      expect(ReferenceVoice.pickAccent(Accent.india, {'en-us', 'en-gb', 'en-in'}), Accent.india);
    });

    test('Indian English falls back to UK, then US', () {
      expect(ReferenceVoice.pickAccent(Accent.india, {'en-us', 'en-gb'}), Accent.uk);
      expect(ReferenceVoice.pickAccent(Accent.india, {'en-us', 'hi-in'}), Accent.us);
      expect(ReferenceVoice.pickAccent(Accent.india, {'hi-in'}), isNull);
    });

    test('unknown when the device lists no voices', () {
      expect(ReferenceVoice.pickAccent(Accent.uk, const {}), isNull);
    });
  });

  group('Saved and synced accent', () {
    test('settings keep Indian English', () {
      const s = AppSettings(accent: Accent.india);
      expect(AppSettings.fromJson(s.toJson()).accent, Accent.india);
    });

    test('sessions keep Indian English', () {
      final s = PracticeSession(
        mode: PracticeMode.reading,
        createdAt: DateTime(2026, 10, 26),
        durationMs: 30000,
        title: 'Bengaluru traffic',
        accent: Accent.india,
      );
      final back = PracticeSession.fromColumns(
        id: 1,
        syncId: s.syncId,
        mode: s.mode.name,
        createdAtMs: s.createdAt.millisecondsSinceEpoch,
        durationMs: s.durationMs,
        title: s.title,
        payload: s.encodePayload(),
      );
      expect(back.accent, Accent.india);
    });

    test('cloud preferences keep Indian English', () {
      final prefs = RemotePrefs.from(const AppSettings(accent: Accent.india, prefsUpdatedAtMs: 5));
      expect(RemotePrefs.fromMap(prefs.toMap())!.accent, Accent.india);
    });
  });
}
