import 'dart:math';

import 'content/eli5_topics.dart';
import 'content/journal_prompts.dart';
import 'content/pacing_drills.dart';
import 'content/pronunciation_drills.dart';
import 'content/reading_paragraphs.dart';
import 'models/content.dart';

/// Lookups over the bundled practice content.
class ContentLibrary {
  static List<Drill> drillsOf(DrillKind kind) => switch (kind) {
    DrillKind.pronunciation => pronunciationDrills,
    DrillKind.pacing => pacingDrills,
    DrillKind.reading => readingParagraphs,
  };

  static final _random = Random();

  /// A paragraph to read aloud, skipping ids in [avoid] (the current one and
  /// recent sessions) unless that would leave nothing to pick.
  static Drill randomParagraph({Difficulty? difficulty, Set<String> avoid = const {}, Random? random}) {
    final pool = [
      for (final d in readingParagraphs)
        if (difficulty == null || d.difficulty == difficulty) d,
    ];
    final fresh = pool.where((d) => !avoid.contains(d.id)).toList();
    final choices = fresh.isNotEmpty ? fresh : pool;
    return choices[(random ?? _random).nextInt(choices.length)];
  }

  static List<String> categoriesOf(DrillKind kind) {
    final seen = <String>[];
    for (final d in drillsOf(kind)) {
      if (!seen.contains(d.category)) seen.add(d.category);
    }
    return seen;
  }

  static Drill? drill(String? id) {
    if (id == null) return null;
    for (final d in pronunciationDrills) {
      if (d.id == id) return d;
    }
    for (final d in pacingDrills) {
      if (d.id == id) return d;
    }
    for (final d in readingParagraphs) {
      if (d.id == id) return d;
    }
    return null;
  }

  static List<Eli5Topic> get topics => eli5Topics;
  static List<String> get topicCategories => eli5Categories;

  static Eli5Topic? topic(String? id) {
    if (id == null) return null;
    for (final t in eli5Topics) {
      if (t.id == id) return t;
    }
    return null;
  }

  static List<JournalPrompt> get prompts => journalPrompts;

  static JournalPrompt? prompt(String? id) {
    if (id == null) return null;
    for (final p in journalPrompts) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Same prompt all day, a new one each day.
  static JournalPrompt promptForDay(DateTime day) =>
      journalPrompts[dayIndex(day) % journalPrompts.length];

  /// Days since 1970-01-01 in local time; drives daily rotation.
  static int dayIndex(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ 86400000;
}
