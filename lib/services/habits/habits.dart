import '../../data/content_library.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

// -----------------------------------------------------------------------------
// Streaks
// -----------------------------------------------------------------------------

class StreakInfo {
  const StreakInfo({
    required this.current,
    required this.best,
    required this.practicedToday,
    required this.days,
  });

  /// Consecutive days up to today (or yesterday, if today isn't done yet).
  final int current;
  final int best;
  final bool practicedToday;

  /// Every local day with at least one session.
  final Set<DateTime> days;

  static StreakInfo compute(Iterable<DateTime> sessionTimes, DateTime now) {
    final days = {for (final t in sessionTimes) dayOf(t)};
    final today = dayOf(now);
    final practicedToday = days.contains(today);

    var current = 0;
    var cursor = practicedToday ? today : _addDays(today, -1);
    while (days.contains(cursor)) {
      current++;
      cursor = _addDays(cursor, -1);
    }

    var best = 0, run = 0;
    DateTime? prev;
    for (final d in days.toList()..sort()) {
      run = (prev != null && _addDays(prev, 1) == d) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return StreakInfo(current: current, best: best, practicedToday: practicedToday, days: days);
  }
}

DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

// -----------------------------------------------------------------------------
// Daily 5-minute plan
// -----------------------------------------------------------------------------

class PlanTask {
  const PlanTask({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.refId,
    required this.minutes,
    required this.done,
  });

  final PracticeMode mode;
  final String title;
  final String subtitle;
  final String refId;
  final int minutes;
  final bool done;
}

class DailyPlan {
  const DailyPlan(this.day, this.tasks);

  final DateTime day;
  final List<PlanTask> tasks;

  int get doneCount => tasks.where((t) => t.done).length;
  bool get complete => tasks.every((t) => t.done);
  int get totalMinutes => tasks.fold(0, (s, t) => s + t.minutes);

  /// A warm-up of one shadowing drill, one ELI5 and one journal prompt
  /// (about five minutes). Rotates daily; same plan all day.
  static DailyPlan build(DateTime now, List<PracticeSession> sessions) {
    final day = dayOf(now);
    final index = ContentLibrary.dayIndex(day);
    final todays = sessions.where((s) => dayOf(s.createdAt) == day).toList();

    bool doneFor(PracticeMode mode) => todays.any((s) => s.mode == mode);

    final kind = index.isEven ? DrillKind.pronunciation : DrillKind.pacing;
    final drills = ContentLibrary.drillsOf(kind);
    final drill = drills[(index ~/ 2) % drills.length];
    final topics = ContentLibrary.topics;
    final topic = topics[(index * 7) % topics.length];
    final prompt = ContentLibrary.promptForDay(day);
    final drillMode = PracticeMode.fromDrillKind(kind);

    return DailyPlan(day, [
      PlanTask(
        mode: drillMode,
        title: drill.title,
        subtitle: drillMode.label,
        refId: drill.id,
        minutes: 1,
        done: doneFor(drillMode),
      ),
      PlanTask(
        mode: PracticeMode.eli5,
        title: topic.title,
        subtitle: 'Explain it in 60 seconds',
        refId: topic.id,
        minutes: 1,
        done: doneFor(PracticeMode.eli5),
      ),
      PlanTask(
        mode: PracticeMode.journal,
        title: prompt.text,
        subtitle: 'Voice journal, 2-3 minutes',
        refId: prompt.id,
        minutes: 3,
        done: doneFor(PracticeMode.journal),
      ),
    ]);
  }
}

// -----------------------------------------------------------------------------
// Progress over time
// -----------------------------------------------------------------------------

class DayStat {
  const DayStat({
    required this.day,
    required this.sessions,
    required this.minutes,
    this.fillersPerMinute,
    this.wpm,
    this.score,
  });

  final DateTime day;
  final int sessions;
  final double minutes;

  /// Averages for the day; null when no analysed sessions.
  final double? fillersPerMinute;
  final double? wpm;
  final double? score;
}

class ProgressStats {
  const ProgressStats({
    required this.days,
    required this.totalSessions,
    required this.totalMinutes,
    required this.byMode,
    this.avgScore,
    this.avgFillersPerMinute,
    this.avgWpm,
    this.scoreChange,
  });

  /// One entry per day in the period, oldest first.
  final List<DayStat> days;
  final int totalSessions;
  final double totalMinutes;
  final Map<PracticeMode, int> byMode;
  final double? avgScore;
  final double? avgFillersPerMinute;
  final double? avgWpm;

  /// Second half of the period minus first half (average overall score).
  final double? scoreChange;

  static ProgressStats compute(List<PracticeSession> sessions, DateTime now, int periodDays) {
    final today = dayOf(now);
    final start = _addDays(today, -(periodDays - 1));
    final inPeriod = sessions.where((s) => !dayOf(s.createdAt).isBefore(start)).toList();

    double? avg(Iterable<double> xs) {
      final l = xs.toList();
      return l.isEmpty ? null : l.reduce((a, b) => a + b) / l.length;
    }

    final days = <DayStat>[];
    for (var i = 0; i < periodDays; i++) {
      final d = _addDays(start, i);
      final ss = inPeriod.where((s) => dayOf(s.createdAt) == d).toList();
      final analysed = ss.where((s) => s.analysis != null && s.analysis!.metrics.wordCount > 0);
      final free = analysed.where((s) => !s.mode.isShadowing);
      days.add(DayStat(
        day: d,
        sessions: ss.length,
        minutes: ss.fold(0.0, (m, s) => m + s.durationMs / 60000),
        fillersPerMinute: avg(free.map((s) => s.analysis!.metrics.fillersPerMinute)),
        wpm: avg(analysed.map((s) => s.analysis!.metrics.wpm.toDouble())),
        score: avg(analysed.map((s) => s.analysis!.metrics.overallScore.toDouble())),
      ));
    }

    final analysed = inPeriod.where((s) => s.analysis != null && s.analysis!.metrics.wordCount > 0).toList();
    final mid = _addDays(start, periodDays ~/ 2);
    final firstHalf = avg(analysed
        .where((s) => s.createdAt.isBefore(mid))
        .map((s) => s.analysis!.metrics.overallScore.toDouble()));
    final secondHalf = avg(analysed
        .where((s) => !s.createdAt.isBefore(mid))
        .map((s) => s.analysis!.metrics.overallScore.toDouble()));

    return ProgressStats(
      days: days,
      totalSessions: inPeriod.length,
      totalMinutes: inPeriod.fold(0.0, (m, s) => m + s.durationMs / 60000),
      byMode: {
        for (final mode in PracticeMode.values) mode: inPeriod.where((s) => s.mode == mode).length,
      },
      avgScore: avg(analysed.map((s) => s.analysis!.metrics.overallScore.toDouble())),
      avgFillersPerMinute: avg(analysed
          .where((s) => !s.mode.isShadowing)
          .map((s) => s.analysis!.metrics.fillersPerMinute)),
      avgWpm: avg(analysed.map((s) => s.analysis!.metrics.wpm.toDouble())),
      scoreChange: firstHalf == null || secondHalf == null ? null : secondHalf - firstHalf,
    );
  }
}
