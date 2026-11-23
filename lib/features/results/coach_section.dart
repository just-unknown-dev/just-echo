import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models/analysis.dart';
import '../../services/analysis/text_utils.dart';

/// Recovery Coach and other tips, each with phrases to try.
class CoachSection extends StatelessWidget {
  const CoachSection({super.key, required this.tips, this.onJump});

  final List<CoachTip> tips;
  final ValueChanged<int>? onJump;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final tip in tips)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _TipCard(tip: tip, onJump: onJump),
        ),
    ],
  );
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip, this.onJump});
  final CoachTip tip;
  final ValueChanged<int>? onJump;

  Color _color(BuildContext context) => switch (tip.kind) {
    TipKind.praise => context.echo.success,
    TipKind.recovery => context.echo.marker(MarkerType.freeze),
    TipKind.filler => context.echo.marker(MarkerType.filler),
    TipKind.pace => context.echo.marker(MarkerType.rushed),
    TipKind.clarity => context.echo.marker(MarkerType.mumble),
    TipKind.pronunciation => context.echo.marker(MarkerType.swapped),
    TipKind.jargon => context.echo.marker(MarkerType.jargon),
    TipKind.structure => context.colors.primary,
  };

  @override
  Widget build(BuildContext context) {
    final c = _color(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                  child: Icon(EchoIcons.tip(tip.kind), color: c, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip.kind.label.toUpperCase(),
                          style: context.text.labelSmall?.copyWith(color: c, letterSpacing: 0.8, fontWeight: FontWeight.w700)),
                      Text(tip.title, style: context.text.titleMedium),
                    ],
                  ),
                ),
                if (tip.atMs != null && onJump != null)
                  TextButton.icon(
                    onPressed: () => onJump!(tip.atMs!),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(formatClock(tip.atMs!)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(tip.body, style: context.text.bodyMedium),
            if (tip.phrases.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Try saying', style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in tip.phrases)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('"$p"', style: context.text.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
