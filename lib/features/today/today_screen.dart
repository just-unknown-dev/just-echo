import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../../services/habits/habits.dart';
import '../shared/session_tile.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  static String routeFor(PlanTask task) => switch (task.mode) {
    PracticeMode.pronunciation || PracticeMode.pacing => Routes.drill(task.refId),
    PracticeMode.eli5 => Routes.eli5Topic(task.refId),
    PracticeMode.journal => Routes.journal(promptId: task.refId),
    PracticeMode.reading => Routes.read(id: task.refId),
  };

  @override
  Widget build(BuildContext context) {
    final state = appState;
    return Scaffold(
      body: SafeArea(
        child: SignalConsumer(
          signals: [state.sessions, state.today],
          builder: (context, _) {
            final plan = state.plan.value;
            final streak = state.streak.value;
            final recent = state.sessions.value.take(3).toList();
            return PageBody(
              children: [
                const SizedBox(height: 12),
                _Header(streak: streak, now: state.now()),
                const SizedBox(height: 20),
                _PlanCard(plan: plan),
                const SizedBox(height: 12),
                const _RandomParagraphCard(),
                const SectionHeader('Quick practice'),
                const _ModeGrid(),
                SectionHeader(
                  'Recent',
                  action: recent.isEmpty ? null : 'See all',
                  onAction: () => context.go(Routes.history),
                ),
                if (recent.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Your recordings will show up here. Start with today\'s plan above.',
                        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Column(
                      children: [
                        for (final s in recent) SessionTile(session: s, now: state.now()),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streak, required this.now});
  final StreakInfo streak;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final hour = now.hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}',
                style: context.text.labelLarge?.copyWith(color: context.colors.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(greeting, style: context.text.headlineMedium),
            ],
          ),
        ),
        _StreakBadge(streak: streak),
      ],
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streak});
  final StreakInfo streak;

  @override
  Widget build(BuildContext context) {
    final c = context.echo.streak;
    final lit = streak.current > 0;
    return Tooltip(
      message: lit
          ? '${streak.current}-day streak${streak.practicedToday ? '' : ' - practice today to keep it'}'
          : 'Practice today to start a streak',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: lit ? c.withValues(alpha: 0.14) : context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              color: lit ? (streak.practicedToday ? c : c.withValues(alpha: 0.55)) : context.colors.outline,
              size: 22,
            ),
            const SizedBox(width: 4),
            Text('${streak.current}', style: context.text.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final DailyPlan plan;

  @override
  Widget build(BuildContext context) {
    final done = plan.doneCount;
    final total = plan.tasks.length;
    return Card(
      color: context.colors.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Today's warm-up", style: context.text.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        plan.complete
                            ? 'All done. Nice work - see you tomorrow.'
                            : 'About ${plan.totalMinutes} minutes · $done of $total done',
                        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: done / total,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: context.colors.outlineVariant,
                      ),
                      plan.complete
                          ? Icon(Icons.check_rounded, color: context.colors.primary)
                          : Text('$done/$total', style: context.text.labelLarge),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final task in plan.tasks) _PlanRow(task: task),
          ],
        ),
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.task});
  final PlanTask task;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: () => context.push(TodayScreen.routeFor(task)),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          ModeAvatar(task.mode, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: context.text.titleSmall?.copyWith(
                    decoration: task.done ? TextDecoration.lineThrough : null,
                    color: task.done ? context.colors.onSurfaceVariant : null,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${task.subtitle} · ${task.minutes} min',
                  style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          task.done
              ? Icon(Icons.check_circle_rounded, color: context.echo.success)
              : Icon(Icons.play_circle_fill_rounded, color: context.echo.mode(task.mode), size: 30),
        ],
      ),
    ),
  );
}

/// One tap to a fresh paragraph, whatever the plan says.
class _RandomParagraphCard extends StatelessWidget {
  const _RandomParagraphCard();

  @override
  Widget build(BuildContext context) {
    const mode = PracticeMode.reading;
    final color = context.echo.mode(mode);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.read()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              const ModeAvatar(mode, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Random paragraph', style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Read a fresh passage aloud, any time. About a minute.',
                      style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.shuffle_rounded, color: color),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeGrid extends StatelessWidget {
  const _ModeGrid();

  static void open(BuildContext context, PracticeMode mode) {
    switch (mode) {
      case PracticeMode.pronunciation:
        context.go(Routes.drillLibrary(DrillKind.pronunciation));
      case PracticeMode.pacing:
        context.go(Routes.drillLibrary(DrillKind.pacing));
      case PracticeMode.eli5:
        context.go(Routes.eli5Picker);
      case PracticeMode.journal:
        context.push(Routes.journal());
      case PracticeMode.reading:
        context.push(Routes.read());
    }
  }

  /// Read aloud has its own card above the grid.
  static final _modes = [for (final m in PracticeMode.values) if (m != PracticeMode.reading) m];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = c.maxWidth >= 640 ? 4 : 2;
      final w = (c.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final mode in _modes)
            SizedBox(
              width: w,
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => open(context, mode),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ModeAvatar(mode, size: 38),
                        const SizedBox(height: 12),
                        Text(mode.label, style: context.text.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(
                          mode.tagline,
                          style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
