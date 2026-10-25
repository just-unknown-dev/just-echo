import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/habits/habits.dart';

PracticeSession _s(PracticeMode mode, DateTime at) => PracticeSession(
  mode: mode,
  createdAt: at,
  durationMs: 60000,
  title: 't',
  accent: Accent.us,
);

void main() {
  final now = DateTime(2026, 10, 25, 18);

  group('StreakInfo', () {
    test('counts consecutive days including today', () {
      final s = StreakInfo.compute([
        DateTime(2026, 10, 25, 8),
        DateTime(2026, 10, 24, 20),
        DateTime(2026, 10, 23, 7),
        DateTime(2026, 10, 20, 7),
      ], now);
      expect(s.current, 3);
      expect(s.practicedToday, isTrue);
      expect(s.best, 3);
    });

    test('streak stays alive until today ends', () {
      final s = StreakInfo.compute([DateTime(2026, 10, 24), DateTime(2026, 10, 23)], now);
      expect(s.current, 2);
      expect(s.practicedToday, isFalse);
    });

    test('a missed day resets it', () {
      final s = StreakInfo.compute([DateTime(2026, 10, 22), DateTime(2026, 10, 21)], now);
      expect(s.current, 0);
      expect(s.best, 2);
    });

    test('works across a month boundary', () {
      final s = StreakInfo.compute(
        [DateTime(2026, 11, 1), DateTime(2026, 10, 31), DateTime(2026, 10, 30)],
        DateTime(2026, 11, 1, 12),
      );
      expect(s.current, 3);
    });
  });

  group('DailyPlan', () {
    test('three tasks, about five minutes, stable for the day', () {
      final a = DailyPlan.build(now, const []);
      final b = DailyPlan.build(DateTime(2026, 10, 25, 7), const []);
      expect(a.tasks.length, 3);
      expect(a.totalMinutes, 5);
      expect(a.tasks.map((t) => t.refId), b.tasks.map((t) => t.refId));
      expect(a.tasks.map((t) => t.mode), contains(PracticeMode.journal));
    });

    test('changes from day to day', () {
      final a = DailyPlan.build(now, const []);
      final b = DailyPlan.build(DateTime(2026, 10, 26), const []);
      expect(a.tasks.first.refId == b.tasks.first.refId && a.tasks[1].refId == b.tasks[1].refId, isFalse);
    });

    test('marks tasks done from today\'s sessions only', () {
      final plan = DailyPlan.build(now, [
        _s(PracticeMode.journal, DateTime(2026, 10, 25, 9)),
        _s(PracticeMode.eli5, DateTime(2026, 10, 24, 9)),
      ]);
      expect(plan.tasks.firstWhere((t) => t.mode == PracticeMode.journal).done, isTrue);
      expect(plan.tasks.firstWhere((t) => t.mode == PracticeMode.eli5).done, isFalse);
      expect(plan.doneCount, 1);
    });
  });

  test('ProgressStats covers the period day by day', () {
    final stats = ProgressStats.compute([
      _s(PracticeMode.journal, DateTime(2026, 10, 25, 9)),
      _s(PracticeMode.eli5, DateTime(2026, 10, 20, 9)),
      _s(PracticeMode.eli5, DateTime(2026, 9, 1, 9)), // outside 7 days
    ], now, 7);
    expect(stats.days.length, 7);
    expect(stats.days.last.day, DateTime(2026, 10, 25));
    expect(stats.totalSessions, 2);
    expect(stats.totalMinutes, 2);
    expect(stats.byMode[PracticeMode.eli5], 1);
  });
}
