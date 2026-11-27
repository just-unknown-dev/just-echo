import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models/content.dart';
import '../data/models/session.dart';
import 'brand.dart';
import 'theme.dart';

/// Max content width so pages read well on tablets, desktop and web.
const double kMaxContentWidth = 760;

/// Scrollable page body, centred and width-limited, with a 16-20px gutter.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.padding, this.controller});

  final List<Widget> children;
  final EdgeInsets? padding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return ListView(
      controller: controller,
      padding: EdgeInsets.zero,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Padding(
              padding: padding ?? EdgeInsets.fromLTRB(wide ? 24 : 16, 8, wide ? 24 : 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Max content width when a page splits into two columns.
const double kMaxWideContentWidth = 1200;

/// Content at least this wide (beside any navigation) gets two columns.
const double kTwoColumnMinWidth = 840;

/// Where a page's sections go: [top] spans the page, [start] and [end] sit
/// side by side on wide screens, and [bottom] spans the page again. On
/// narrow screens everything stacks in [narrow] order (by default top,
/// start, end, bottom).
typedef PageColumns = ({
  List<Widget> top,
  List<Widget> start,
  List<Widget> end,
  List<Widget> bottom,
  List<Widget>? narrow,
});

/// A [PageBody] that splits into two columns when there's room, so wide
/// windows show more at once instead of one narrow strip.
///
/// [builder] says where each section goes; `wide` lets it adjust spacing
/// (e.g. the first header of a column needs no gap above it).
class AdaptivePageBody extends StatelessWidget {
  const AdaptivePageBody({super.key, required this.builder, this.startFlex = 3, this.endFlex = 2, this.controller});

  final PageColumns Function(BuildContext context, bool wide) builder;
  final int startFlex;
  final int endFlex;
  final ScrollController? controller;

  /// Columns for this width, ignoring navigation beside the page.
  static bool isWide(double contentWidth) => contentWidth >= kTwoColumnMinWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = isWide(c.maxWidth);
      final cols = builder(context, wide);
      if (!wide || cols.end.isEmpty) {
        return PageBody(
          controller: controller,
          children: cols.narrow ?? [...cols.top, ...cols.start, ...cols.end, ...cols.bottom],
        );
      }
      Widget column(List<Widget> children) =>
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
      return ListView(
        controller: controller,
        padding: EdgeInsets.zero,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMaxWideContentWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 8, 32, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...cols.top,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: startFlex, child: column(cols.start)),
                        const SizedBox(width: 28),
                        Expanded(flex: endFlex, child: column(cols.end)),
                      ],
                    ),
                    ...cols.bottom,
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Centres and width-limits non-scrolling content.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = kMaxContentWidth});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    // Size to the child vertically, so this also works in bottom bars.
    heightFactor: 1,
    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.top = 28});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: context.text.titleMedium)),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

/// Rounded icon tile in a practice mode's colour.
class ModeAvatar extends StatelessWidget {
  const ModeAvatar(this.mode, {super.key, this.size = 44});
  final PracticeMode mode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.echo.mode(mode);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(EchoIcons.mode(mode), color: c, size: size * 0.52),
    );
  }
}

class DifficultyDots extends StatelessWidget {
  const DifficultyDots(this.difficulty, {super.key});
  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final filled = difficulty.index + 1;
    return Tooltip(
      message: difficulty.label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? context.colors.primary : context.colors.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Small coloured label.
class TagChip extends StatelessWidget {
  const TagChip(this.label, {super.key, this.color, this.icon});
  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: c), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular score indicator, 0-100.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 96, this.label, this.stroke = 9});
  final int score;
  final double size;
  final String? label;
  final double stroke;

  static Color colorFor(BuildContext context, int score) {
    if (score >= 80) return context.echo.success;
    if (score >= 55) return context.colors.primary;
    return context.echo.warning;
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(context, score);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: score / 100),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(
            value: v,
            color: color,
            track: context.colors.outlineVariant,
            stroke: stroke,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${(v * 100).round()}',
                  style: TextStyle(
                    fontSize: size * 0.3,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    height: 1,
                    color: context.colors.onSurface,
                  ),
                ),
                if (label != null)
                  Text(label!, style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color, required this.track, required this.stroke});
  final double value;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    if (value > 0) {
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value, false, p..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color || old.track != track;
}

/// A labelled number, e.g. "142 wpm".
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.hint,
    this.icon,
    this.color,
  });

  final String label;
  final String value;
  final String? unit;
  final String? hint;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: c), const SizedBox(width: 6)],
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: value, style: context.text.headlineSmall),
              if (unit != null)
                TextSpan(
                  text: ' $unit',
                  style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
            ]),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(hint!, style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// A row of metric tiles that wraps on narrow screens.
class MetricGrid extends StatelessWidget {
  const MetricGrid({super.key, required this.children, this.minTileWidth = 150});
  final List<Widget> children;
  final double minTileWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final perRow = math.max(2, (c.maxWidth / minTileWidth).floor()).clamp(2, children.length);
      final w = (c.maxWidth - (perRow - 1) * 10) / perRow;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final child in children) SizedBox(width: w, child: child)],
      );
    },
  );
}

/// Inline notice with an icon.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.color,
    this.title,
    this.action,
  });
  final String text;
  final String? title;
  final IconData icon;
  final Color? color;

  /// Optional button under the text.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(title!, style: context.text.titleSmall),
                  const SizedBox(height: 2),
                ],
                Text(text, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                if (action != null)
                  Padding(padding: const EdgeInsets.only(top: 6), child: action),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The Just Echo app icon with expanding echo rings.
class EchoMark extends StatefulWidget {
  const EchoMark({super.key, this.size = 160, this.animate = true, this.color});
  final double size;
  final bool animate;
  final Color? color;

  @override
  State<EchoMark> createState() => _EchoMarkState();
}

class _EchoMarkState extends State<EchoMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.colors.primary;
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => CustomPaint(
          painter: _EchoPainter(t: widget.animate ? _c.value : 0.35, color: color),
          child: child,
        ),
        child: Center(child: BrandIcon(size: widget.size * 0.42)),
      ),
    );
  }
}

class _EchoPainter extends CustomPainter {
  _EchoPainter({required this.t, required this.color});
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2;
    final minR = size.width * 0.27; // just outside the icon
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      final r = minR + (maxR - minR) * p;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = color.withValues(alpha: (1 - p) * 0.55);
      canvas.drawCircle(c, r, paint);
    }
  }

  @override
  bool shouldRepaint(_EchoPainter old) => old.t != t || old.color != color;
}

/// Friendly placeholder for empty lists.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message, this.action, this.onAction});
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        const EchoMark(size: 110, animate: false),
        const SizedBox(height: 16),
        Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          message,
          style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[
          const SizedBox(height: 16),
          FilledButton.tonal(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}

String relativeDay(DateTime t, DateTime now) {
  final d = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d.weekday - 1];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[d.month - 1]} ${d.day}';
}
