import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models/analysis.dart';
import '../../data/models/session.dart';
import '../../services/habits/habits.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _period = 7;

  @override
  Widget build(BuildContext context) {
    final state = appState;
    return Scaffold(
      body: SafeArea(
        child: SignalConsumer(
          signals: [state.sessions, state.today],
          builder: (context, _) {
            final sessions = state.sessions.value;
            final streak = state.streak.value;
            final stats = ProgressStats.compute(sessions, state.now(), _period);
            return AdaptivePageBody(
              startFlex: 2,
              endFlex: 3,
              builder: (context, wide) {
                final top = <Widget>[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Text('Progress', style: context.text.headlineMedium)),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 7, label: Text('7 days')),
                          ButtonSegment(value: 30, label: Text('30 days')),
                        ],
                        selected: {_period},
                        showSelectedIcon: false,
                        onSelectionChanged: (s) => setState(() => _period = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ];
                final streakCard = _StreakCard(streak: streak, today: state.today.value);
                if (sessions.isEmpty) {
                  return (
                    top: top,
                    start: [
                      streakCard,
                      EmptyState(
                        title: 'No practice yet',
                        message: 'Finish your first drill and your trends will appear here.',
                        action: 'Go to today\'s plan',
                        onAction: () => context.go(Routes.today),
                      ),
                    ],
                    end: const <Widget>[],
                    bottom: const <Widget>[],
                    narrow: null,
                  );
                }
                final summary = <Widget>[
                  const SectionHeader('Summary'),
                  MetricGrid(children: [
                    MetricTile(
                      label: 'Sessions',
                      value: '${stats.totalSessions}',
                      icon: Icons.mic_rounded,
                    ),
                    MetricTile(
                      label: 'Time practiced',
                      value: stats.totalMinutes.toStringAsFixed(stats.totalMinutes < 10 ? 1 : 0),
                      unit: 'min',
                      icon: Icons.timer_outlined,
                    ),
                    MetricTile(
                      label: 'Average score',
                      value: stats.avgScore == null ? '-' : stats.avgScore!.round().toString(),
                      hint: stats.scoreChange == null
                          ? null
                          : '${stats.scoreChange! >= 0 ? '+' : ''}${stats.scoreChange!.round()} vs earlier',
                      icon: Icons.emoji_events_outlined,
                      color: context.echo.success,
                    ),
                    MetricTile(
                      label: 'Fillers',
                      value: stats.avgFillersPerMinute == null ? '-' : stats.avgFillersPerMinute!.toStringAsFixed(1),
                      unit: '/min',
                      hint: 'Lower is better',
                      icon: Icons.chat_bubble_outline_rounded,
                      color: context.echo.marker(MarkerType.filler),
                    ),
                  ]),
                ];
                final charts = <Widget>[
                  // Beside the streak card on wide screens, so no gap above.
                  SectionHeader('Score', top: wide ? 0 : 28),
                  _ChartCard(
                    child: _LineChart(
                      days: stats.days,
                      value: (d) => d.score,
                      color: context.echo.success,
                      minY: 0,
                      maxY: 100,
                      interval: 25,
                    ),
                  ),
                  const SectionHeader('Fillers per minute'),
                  _ChartCard(
                    caption: 'Journal and ELI5 sessions. Lower is better.',
                    child: _LineChart(
                      days: stats.days,
                      value: (d) => d.fillersPerMinute,
                      color: context.echo.marker(MarkerType.filler),
                      minY: 0,
                    ),
                  ),
                  const SectionHeader('Pace'),
                  _ChartCard(
                    caption: 'Shaded band: the comfortable 120-160 words a minute.',
                    child: _LineChart(
                      days: stats.days,
                      value: (d) => d.wpm,
                      color: context.colors.primary,
                      minY: 60,
                      maxY: 220,
                      interval: 40,
                      band: (120, 160),
                    ),
                  ),
                  const SectionHeader('Minutes practiced'),
                  _ChartCard(child: _MinutesChart(days: stats.days)),
                ];
                final byType = <Widget>[
                  const SectionHeader('By practice type'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          for (final mode in PracticeMode.values)
                            ListTile(
                              leading: ModeAvatar(mode, size: 36),
                              title: Text(mode.label, style: context.text.titleSmall),
                              trailing: Text('${stats.byMode[mode] ?? 0}', style: context.text.titleMedium),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => context.go(Routes.history),
                    icon: const Icon(Icons.history_rounded),
                    label: Text('All recordings (${sessions.length})'),
                  ),
                ];
                return (
                  top: top,
                  start: [streakCard, ...summary, ...byType],
                  end: charts,
                  bottom: const <Widget>[],
                  // Phones keep the charts before the per-type counts.
                  narrow: [...top, streakCard, ...summary, ...charts, ...byType],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak, required this.today});
  final StreakInfo streak;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = context.echo.streak;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_fire_department_rounded, color: c, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        streak.current == 1 ? '1 day streak' : '${streak.current} day streak',
                        style: context.text.titleLarge,
                      ),
                      Text(
                        streak.practicedToday
                            ? 'Best: ${streak.best} days'
                            : streak.current > 0
                                ? 'Practice today to keep it going'
                                : 'Practice today to start one',
                        style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Heatmap(days: streak.days, today: today),
          ],
        ),
      ),
    );
  }
}

/// The last 12 weeks, one square per day.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days, required this.today});
  final Set<DateTime> days;
  final DateTime today;

  static const weeks = 12;

  @override
  Widget build(BuildContext context) {
    final c = context.echo.streak;
    // Start on the Monday 11 weeks before this week's Monday.
    final thisMonday = DateTime(today.year, today.month, today.day - (today.weekday - 1));
    final start = DateTime(thisMonday.year, thisMonday.month, thisMonday.day - 7 * (weeks - 1));
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 4.0;
        final cell = math.min(22.0, (box.maxWidth - 24 - gap * (weeks - 1)) / weeks);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                for (final l in const ['M', '', 'W', '', 'F', '', 'S'])
                  SizedBox(
                    height: cell + gap,
                    width: 20,
                    child: Text(l, style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant)),
                  ),
              ],
            ),
            for (var w = 0; w < weeks; w++)
              Padding(
                padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : gap),
                child: Column(
                  children: [
                    for (var d = 0; d < 7; d++)
                      Builder(builder: (context) {
                        final day = DateTime(start.year, start.month, start.day + w * 7 + d);
                        final future = day.isAfter(today);
                        final done = days.contains(day);
                        return Container(
                          width: cell,
                          height: cell,
                          margin: const EdgeInsets.only(bottom: gap),
                          decoration: BoxDecoration(
                            color: future
                                ? Colors.transparent
                                : done
                                    ? c
                                    : context.colors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(5),
                            border: day == today ? Border.all(color: context.colors.onSurface, width: 1.5) : null,
                          ),
                        );
                      }),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.child, this.caption});
  final Widget child;
  final String? caption;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 180, child: child),
          if (caption != null)
            Padding(
              padding: const EdgeInsets.only(left: 10, top: 8),
              child: Text(caption!, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
            ),
        ],
      ),
    ),
  );
}

String _dayLabel(DateTime d, int total) {
  if (total <= 7) return const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1];
  return '${d.day}';
}

class _LineChart extends StatelessWidget {
  const _LineChart({
    required this.days,
    required this.value,
    required this.color,
    this.minY,
    this.maxY,
    this.band,
    this.interval,
  });

  final double? interval;
  final List<DayStat> days;
  final double? Function(DayStat) value;
  final Color color;
  final double? minY;
  final double? maxY;
  final (double, double)? band;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[
      for (var i = 0; i < days.length; i++)
        if (value(days[i]) != null) FlSpot(i.toDouble(), value(days[i])!),
    ];
    if (spots.isEmpty) {
      return Center(
        child: Text('Not enough data yet', style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
      );
    }
    final ys = spots.map((s) => s.y);
    final top = maxY ?? (ys.reduce(math.max) * 1.25 + 1).ceilToDouble();
    final labelEvery = days.length <= 7 ? 1 : 5;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (days.length - 1).toDouble(),
        minY: minY ?? 0,
        maxY: top,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (_) => FlLine(color: context.colors.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        rangeAnnotations: band == null
            ? const RangeAnnotations()
            : RangeAnnotations(horizontalRangeAnnotations: [
                HorizontalRangeAnnotation(y1: band!.$1, y2: band!.$2, color: color.withValues(alpha: 0.08)),
              ]),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: interval,
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(meta.formattedValue, style: context.text.labelSmall),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 26,
              getTitlesWidget: (v, meta) {
                final i = v.round();
                if (i < 0 || i >= days.length || (days.length - 1 - i) % labelEvery != 0) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(_dayLabel(days[i].day, days.length), style: context.text.labelSmall),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => context.colors.inverseSurface,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  s.y.toStringAsFixed(s.y < 10 ? 1 : 0),
                  TextStyle(color: context.colors.onInverseSurface, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 3,
            dotData: FlDotData(
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 3.5,
                color: color,
                strokeWidth: 2,
                strokeColor: context.colors.surfaceContainerLow,
              ),
            ),
            // The target band already shades the chart; skip the fill then.
            belowBarData: BarAreaData(show: band == null, color: color.withValues(alpha: 0.08)),
          ),
        ],
      ),
    );
  }
}

class _MinutesChart extends StatelessWidget {
  const _MinutesChart({required this.days});
  final List<DayStat> days;

  @override
  Widget build(BuildContext context) {
    final maxMin = days.map((d) => d.minutes).fold(0.0, math.max);
    final labelEvery = days.length <= 7 ? 1 : 5;
    return BarChart(
      BarChartData(
        maxY: math.max(5, (maxMin * 1.2).ceilToDouble()),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: context.colors.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(meta.formattedValue, style: context.text.labelSmall),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              getTitlesWidget: (v, meta) {
                final i = v.round();
                if (i < 0 || i >= days.length || (days.length - 1 - i) % labelEvery != 0) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(_dayLabel(days[i].day, days.length), style: context.text.labelSmall),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => context.colors.inverseSurface,
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              '${rod.toY.toStringAsFixed(1)} min',
              TextStyle(color: context.colors.onInverseSurface, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: days[i].minutes,
                width: days.length <= 7 ? 22 : 7,
                color: context.colors.primary,
                borderRadius: BorderRadius.circular(5),
              ),
            ]),
        ],
      ),
    );
  }
}
