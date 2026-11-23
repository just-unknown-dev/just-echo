import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models/analysis.dart';

/// Transcript with highlighted fillers, unclear words, jargon, rushed
/// stretches and restarts. Tap a word to hear it.
class TranscriptView extends StatefulWidget {
  const TranscriptView({super.key, required this.words, required this.positionMs, this.onTapWord});

  final List<TranscriptWord> words;

  /// Current playback position, or -1 when not playing.
  final int positionMs;
  final ValueChanged<int>? onTapWord;

  @override
  State<TranscriptView> createState() => _TranscriptViewState();
}

class _TranscriptViewState extends State<TranscriptView> {
  late List<TapGestureRecognizer> _taps = _build();

  List<TapGestureRecognizer> _build() => [
    for (final w in widget.words) TapGestureRecognizer()..onTap = () => widget.onTapWord?.call(w.startMs),
  ];

  @override
  void didUpdateWidget(TranscriptView old) {
    super.didUpdateWidget(old);
    if (old.words != widget.words) {
      for (final t in _taps) {
        t.dispose();
      }
      _taps = _build();
    }
  }

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final base = context.text.bodyLarge!.copyWith(height: 1.75);
    final spans = <InlineSpan>[];
    for (var i = 0; i < widget.words.length; i++) {
      final w = widget.words[i];
      final current = widget.positionMs >= w.startMs && widget.positionMs < w.endMs + 80;
      var style = base;
      switch (w.tag) {
        case WordTag.filler:
          style = style.copyWith(
            backgroundColor: echo.marker(MarkerType.filler).withValues(alpha: 0.25),
            fontStyle: FontStyle.italic,
          );
        case WordTag.mumbled:
          style = style.copyWith(
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.wavy,
            decorationColor: echo.marker(MarkerType.mumble),
          );
        case WordTag.jargon:
          style = style.copyWith(backgroundColor: echo.marker(MarkerType.jargon).withValues(alpha: 0.22));
        case WordTag.rushed:
          style = style.copyWith(
            decoration: TextDecoration.underline,
            decorationColor: echo.marker(MarkerType.rushed),
            decorationThickness: 2,
          );
        case WordTag.repeat:
          style = style.copyWith(backgroundColor: echo.marker(MarkerType.backtrack).withValues(alpha: 0.2));
        case WordTag.none:
          break;
      }
      if (current) {
        style = style.copyWith(
          color: context.colors.onPrimary,
          backgroundColor: context.colors.primary,
        );
      }
      spans.add(TextSpan(text: w.text, style: style, recognizer: _taps[i]));
      spans.add(TextSpan(text: ' ', style: base));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(children: spans)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _Key('Filler', echo.marker(MarkerType.filler)),
            _Key('Unclear', echo.marker(MarkerType.mumble)),
            _Key('Rushed', echo.marker(MarkerType.rushed)),
            _Key('Restart', echo.marker(MarkerType.backtrack)),
            if (widget.words.any((w) => w.tag == WordTag.jargon)) _Key('Jargon', echo.marker(MarkerType.jargon)),
          ],
        ),
      ],
    );
  }
}

/// The drill script coloured by how each word came out.
class ScriptComparisonView extends StatefulWidget {
  const ScriptComparisonView({super.key, required this.results, this.onTapWord});
  final List<ScriptWordResult> results;
  final ValueChanged<int>? onTapWord;

  @override
  State<ScriptComparisonView> createState() => _ScriptComparisonViewState();
}

class _ScriptComparisonViewState extends State<ScriptComparisonView> {
  late final List<TapGestureRecognizer?> _taps = [
    for (final r in widget.results)
      r.atMs == null ? null : (TapGestureRecognizer()..onTap = () => widget.onTapWord?.call(r.atMs!)),
  ];

  @override
  void dispose() {
    for (final t in _taps) {
      t?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final base = context.text.bodyLarge!.copyWith(height: 1.8, fontSize: 18, fontWeight: FontWeight.w500);
    final spans = <InlineSpan>[];
    for (var i = 0; i < widget.results.length; i++) {
      final r = widget.results[i];
      final style = switch (r.match) {
        ScriptMatch.correct => base.copyWith(color: echo.success),
        ScriptMatch.mumbled => base.copyWith(
          color: echo.marker(MarkerType.mumble),
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.wavy,
          decorationColor: echo.marker(MarkerType.mumble),
        ),
        ScriptMatch.swapped => base.copyWith(
          color: echo.marker(MarkerType.swapped),
          fontWeight: FontWeight.w800,
        ),
        ScriptMatch.missed => base.copyWith(
          color: echo.marker(MarkerType.missed),
          decoration: TextDecoration.lineThrough,
        ),
      };
      spans.add(TextSpan(text: r.expected, style: style, recognizer: _taps[i]));
      if (r.match == ScriptMatch.swapped && r.heard != null) {
        spans.add(TextSpan(
          text: ' (${r.heard})',
          style: base.copyWith(fontSize: 13, color: context.colors.onSurfaceVariant, fontWeight: FontWeight.w400),
        ));
      }
      spans.add(TextSpan(text: ' ', style: base));
    }
    final counts = {for (final m in ScriptMatch.values) m: widget.results.where((r) => r.match == m).length};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(children: spans)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _Key('Clear ${counts[ScriptMatch.correct]}', echo.success),
            _Key('Unclear ${counts[ScriptMatch.mumbled]}', echo.marker(MarkerType.mumble)),
            _Key('Different ${counts[ScriptMatch.swapped]}', echo.marker(MarkerType.swapped)),
            _Key('Skipped ${counts[ScriptMatch.missed]}', echo.marker(MarkerType.missed)),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 5),
      Text(label, style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant)),
    ],
  );
}
