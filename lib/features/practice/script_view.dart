import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models/content.dart';
import '../../services/analysis/script_markup.dart';
import '../../services/analysis/text_utils.dart';

/// Drill text with emphasis, pause marks, tappable focus words and the
/// word currently being spoken by the reference voice.
class ScriptView extends StatefulWidget {
  const ScriptView({
    super.key,
    required this.tokens,
    required this.focusWords,
    required this.accent,
    this.activeIndex = -1,
    this.showPauses = false,
    this.fontSize = 22,
  });

  final List<ScriptToken> tokens;
  final List<FocusWord> focusWords;
  final Accent accent;
  final int activeIndex;
  final bool showPauses;
  final double fontSize;

  @override
  State<ScriptView> createState() => _ScriptViewState();
}

class _ScriptViewState extends State<ScriptView> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  FocusWord? _focusFor(String token) {
    final n = normalizeWord(token);
    for (final f in widget.focusWords) {
      if (normalizeWord(f.word) == n) return f;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final base = TextStyle(
      fontSize: widget.fontSize,
      height: 1.6,
      fontWeight: FontWeight.w500,
      color: context.colors.onSurface,
    );
    final muted = context.colors.outline;
    final spans = <InlineSpan>[];

    for (var i = 0; i < widget.tokens.length; i++) {
      final t = widget.tokens[i];
      final focus = _focusFor(t.text);
      final active = i == widget.activeIndex;
      final passed = widget.activeIndex >= 0 && i < widget.activeIndex;

      TapGestureRecognizer? tap;
      if (focus != null) {
        tap = TapGestureRecognizer()..onTap = () => showFocusWordSheet(context, focus, widget.accent);
        _recognizers.add(tap);
      }

      spans.add(TextSpan(
        text: t.text,
        recognizer: tap,
        style: base.copyWith(
          fontWeight: t.emphasis ? FontWeight.w800 : base.fontWeight,
          color: active
              ? context.colors.onPrimary
              : t.emphasis
                  ? context.colors.primary
                  : (passed ? context.colors.onSurface.withValues(alpha: 0.55) : base.color),
          backgroundColor: active ? context.colors.primary : null,
          decoration: focus != null ? TextDecoration.underline : null,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: context.colors.primary,
          decorationThickness: 2,
        ),
      ));

      if (widget.showPauses && t.pauseAfter != PauseMark.none) {
        spans.add(TextSpan(
          text: t.pauseAfter == PauseMark.long ? '  ||' : '  |',
          style: base.copyWith(color: muted, fontWeight: FontWeight.w300),
        ));
      }
      spans.add(TextSpan(text: ' ', style: base));
    }

    return Text.rich(TextSpan(children: spans));
  }
}

Future<void> showFocusWordSheet(BuildContext context, FocusWord f, Accent accent) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.word, style: context.text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                f.stressFor(accent),
                style: context.text.headlineSmall?.copyWith(color: context.colors.primary, letterSpacing: 1),
              ),
              for (final (other, stress) in f.otherStresses(accent)) ...[
                const SizedBox(height: 4),
                Text(
                  '${other.short}: $stress',
                  style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ],
              if (accent == Accent.india && f.inStress == null) ...[
                const SizedBox(height: 8),
                Text(
                  'Indian English follows the UK stress here.'
                  '${f.word.toLowerCase().contains('r') ? ' Most Indian speakers also sound the r that UK English drops, so it is fine to say it.' : ''}',
                  style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ],
              if (f.tip.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.tips_and_updates_outlined, color: context.colors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(f.tip, style: context.text.bodyLarge)),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'CAPITALS show the stressed syllable.',
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
