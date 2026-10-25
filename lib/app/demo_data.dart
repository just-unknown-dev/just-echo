import 'dart:math';

import '../data/content_library.dart';
import '../data/models/content.dart';
import '../data/models/session.dart';
import '../services/analysis/script_markup.dart';
import '../services/audio/recording_controller.dart';
import 'app_state.dart';

/// Developer tool (debug and profile builds only): fills history with
/// realistic sessions over the last two weeks by running the real analyzer
/// on synthetic loudness envelopes. There is no audio, so playback is off.
class DemoData {
  ///
  /// [audioRefs] gives each session a made-up recording reference, for
  /// store screenshots with an audio store that treats them as present.
  static Future<int> seed(AppState state, {bool audioRefs = false}) async {
    final rnd = Random(2026);
    final now = state.now();
    var count = 0;

    for (var daysAgo = 13; daysAgo >= 0; daysAgo--) {
      // Skip a couple of days so the streak calendar has gaps.
      if (daysAgo == 9 || daysAgo == 5) continue;
      final day = DateTime(now.year, now.month, now.day - daysAgo);
      final progress = 1 - daysAgo / 13; // later days: fewer stumbles
      final plan = <PracticeMode>[
        if (daysAgo.isEven) PracticeMode.pronunciation else PracticeMode.pacing,
        PracticeMode.eli5,
        if (daysAgo % 3 != 1) PracticeMode.journal,
        if (daysAgo % 4 == 2) PracticeMode.reading,
      ];
      for (var k = 0; k < plan.length; k++) {
        final mode = plan[k];
        final at = DateTime(day.year, day.month, day.day, 8 + k, 10 + rnd.nextInt(40));
        if (at.isAfter(now)) continue;
        await _one(state, mode, at, rnd, progress, count, audioRefs);
        count++;
      }
    }
    return count;
  }

  static Future<void> _one(
    AppState state,
    PracticeMode mode,
    DateTime at,
    Random rnd,
    double progress,
    int index,
    bool audioRefs,
  ) async {
    final seconds = switch (mode) {
      PracticeMode.pronunciation => 9 + rnd.nextInt(5),
      PracticeMode.pacing => 22 + rnd.nextInt(10),
      PracticeMode.eli5 => 48 + rnd.nextInt(12),
      PracticeMode.journal => 120 + rnd.nextInt(50),
      PracticeMode.reading => 30 + rnd.nextInt(15),
    };
    final freezeChance = mode.isShadowing ? 0.02 : 0.16 * (1.2 - progress);
    final levels = _envelope(seconds, rnd, freezeChance);
    final take = RecordingResult(
      key: 'demo_${at.millisecondsSinceEpoch}_$index',
      audioRef: audioRefs ? 'demo_$index.wav' : null,
      durationMs: levels.length * 100,
      levels: levels,
      levelIntervalMs: 100,
    );

    switch (mode) {
      case PracticeMode.pronunciation || PracticeMode.pacing || PracticeMode.reading:
        final kind = switch (mode) {
          PracticeMode.pronunciation => DrillKind.pronunciation,
          PracticeMode.pacing => DrillKind.pacing,
          _ => DrillKind.reading,
        };
        final drills = ContentLibrary.drillsOf(kind);
        final d = drills[index % drills.length];
        await state.completeTake(
          mode: mode,
          take: take,
          title: d.title,
          category: d.category,
          refId: d.id,
          promptText: ScriptMarkup.plainText(d.text),
          drill: d,
          at: at,
        );
      case PracticeMode.eli5:
        final t = ContentLibrary.topics[(index * 7) % ContentLibrary.topics.length];
        await state.completeTake(
          mode: mode,
          take: take,
          title: t.title,
          category: t.category,
          refId: t.id,
          promptText: t.title,
          topicTitle: t.title,
          topicJargon: t.jargon,
          at: at,
        );
      case PracticeMode.journal:
        final p = ContentLibrary.prompts[index % ContentLibrary.prompts.length];
        await state.completeTake(
          mode: mode,
          take: take,
          title: p.text,
          category: p.category,
          refId: p.id,
          promptText: p.text,
          at: at,
        );
    }
  }

  /// Speech bursts with breaths, the odd pause and occasional freezes.
  static List<double> _envelope(int seconds, Random rnd, double freezeChance) {
    final out = <double>[];
    final total = seconds * 10;
    out.addAll(List.filled(3 + rnd.nextInt(4), 0.04));
    while (out.length < total) {
      final burst = 15 + rnd.nextInt(35);
      for (var i = 0; i < burst; i++) {
        out.add(0.55 + rnd.nextDouble() * 0.35 - (i % 4 == 0 ? 0.15 : 0));
      }
      final r = rnd.nextDouble();
      final gap = r < freezeChance
          ? 22 + rnd.nextInt(14)
          : (r < 0.35 ? 8 + rnd.nextInt(6) : 3 + rnd.nextInt(4));
      for (var i = 0; i < gap; i++) {
        out.add(0.03 + rnd.nextDouble() * 0.06);
      }
    }
    out.addAll(List.filled(4, 0.04));
    return out;
  }
}
