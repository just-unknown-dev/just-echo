import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models/analysis.dart';
import 'theme.dart';

/// Scrolling bars of the live microphone level while recording.
class LiveWaveform extends StatelessWidget {
  const LiveWaveform({super.key, required this.levels, this.height = 72, this.color});

  final List<double> levels;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(
      painter: _LivePainter(
        levels: levels,
        count: levels.length,
        color: color ?? context.colors.primary,
        idle: context.colors.outlineVariant,
      ),
    ),
  );
}

class _LivePainter extends CustomPainter {
  _LivePainter({required this.levels, required this.count, required this.color, required this.idle});
  final List<double> levels;
  final int count; // forces repaint as the shared list grows
  final Color color;
  final Color idle;

  static const bar = 4.0, gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final slots = (size.width / (bar + gap)).floor();
    final mid = size.height / 2;
    final paint = Paint()..strokeCap = StrokeCap.round..strokeWidth = bar;
    final start = math.max(0, levels.length - slots);
    for (var i = 0; i < slots; i++) {
      final idx = start + i;
      final x = i * (bar + gap) + bar / 2;
      if (idx >= levels.length) {
        paint.color = idle;
        canvas.drawLine(Offset(x, mid - 1.5), Offset(x, mid + 1.5), paint);
        continue;
      }
      final v = math.pow(levels[idx], 1.4).toDouble();
      final h = math.max(3.0, v * size.height * 0.95);
      paint.color = color.withValues(alpha: 0.35 + 0.65 * levels[idx]);
      canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_LivePainter old) => true;
}

/// Full-recording waveform with coloured markers, playback progress and
/// tap/drag to seek: the "highlight reel" timeline.
class MarkerWaveform extends StatelessWidget {
  const MarkerWaveform({
    super.key,
    required this.levels,
    required this.levelIntervalMs,
    required this.durationMs,
    required this.positionMs,
    required this.markers,
    this.onSeek,
    this.height = 96,
    this.selectedMs,
  });

  final List<double> levels;
  final int levelIntervalMs;
  final int durationMs;
  final int positionMs;
  final List<SpeechMarker> markers;
  final ValueChanged<int>? onSeek;
  final double height;
  final int? selectedMs;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    return LayoutBuilder(
      builder: (context, c) {
        void seekAt(double dx) {
          if (onSeek == null || durationMs <= 0) return;
          final ms = (dx / c.maxWidth * durationMs).clamp(0, durationMs).round();
          onSeek!(ms);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => seekAt(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
          child: SizedBox(
            height: height,
            width: c.maxWidth,
            child: CustomPaint(
              painter: _ReelPainter(
                levels: levels,
                levelIntervalMs: levelIntervalMs,
                durationMs: durationMs,
                positionMs: positionMs,
                markers: markers,
                markerColor: echo.marker,
                base: echo.waveform,
                played: echo.waveformPlayed,
                playhead: context.colors.onSurface,
                selectedMs: selectedMs,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReelPainter extends CustomPainter {
  _ReelPainter({
    required this.levels,
    required this.levelIntervalMs,
    required this.durationMs,
    required this.positionMs,
    required this.markers,
    required this.markerColor,
    required this.base,
    required this.played,
    required this.playhead,
    this.selectedMs,
  });

  final List<double> levels;
  final int levelIntervalMs;
  final int durationMs;
  final int positionMs;
  final List<SpeechMarker> markers;
  final Color Function(MarkerType) markerColor;
  final Color base;
  final Color played;
  final Color playhead;
  final int? selectedMs;

  static const markerBand = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (durationMs <= 0) return;
    final waveTop = markerBand;
    final waveH = size.height - markerBand - 4;
    final mid = waveTop + waveH / 2;
    double xOf(int ms) => (ms / durationMs * size.width).clamp(0, size.width);

    // Shaded spans for pauses/freezes/rushed stretches behind the bars.
    for (final m in markers) {
      if (m.durationMs <= 0) continue;
      if (m.type != MarkerType.pause && m.type != MarkerType.freeze && m.type != MarkerType.rushed) continue;
      final rect = Rect.fromLTRB(xOf(m.atMs), waveTop, xOf(m.atMs + m.durationMs), waveTop + waveH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = markerColor(m.type).withValues(alpha: 0.13),
      );
    }

    // Bars, downsampled to the width.
    const bar = 3.0, gap = 2.0;
    final slots = math.max(1, (size.width / (bar + gap)).floor());
    final playedX = xOf(positionMs);
    final paint = Paint()..strokeCap = StrokeCap.round..strokeWidth = bar;
    for (var i = 0; i < slots; i++) {
      final x = i * (bar + gap) + bar / 2;
      double v = 0;
      if (levels.isNotEmpty) {
        final a = (i / slots * levels.length).floor();
        final b = math.max(a + 1, ((i + 1) / slots * levels.length).floor());
        for (var k = a; k < b && k < levels.length; k++) {
          v = math.max(v, levels[k]);
        }
      }
      final h = math.max(2.5, math.pow(v, 1.3) * waveH);
      paint.color = x <= playedX ? played : base;
      canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), paint);
    }

    // Marker pins above the bars.
    for (final m in markers) {
      final x = xOf(m.atMs);
      final c = markerColor(m.type);
      final selected = selectedMs != null && (selectedMs! - m.atMs).abs() < 30;
      canvas.drawLine(
        Offset(x, markerBand - 2),
        Offset(x, waveTop + waveH),
        Paint()
          ..color = c.withValues(alpha: selected ? 0.9 : 0.35)
          ..strokeWidth = selected ? 2 : 1,
      );
      canvas.drawCircle(Offset(x, markerBand / 2), selected ? 6 : 4.5, Paint()..color = c);
    }

    // Playhead.
    if (positionMs > 0) {
      canvas.drawLine(
        Offset(playedX, markerBand - 4),
        Offset(playedX, size.height),
        Paint()
          ..color = playhead
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_ReelPainter old) =>
      old.positionMs != positionMs ||
      old.markers != markers ||
      old.levels != levels ||
      old.selectedMs != selectedMs ||
      old.base != base;
}
