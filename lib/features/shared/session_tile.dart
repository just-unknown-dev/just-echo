import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models/session.dart';
import '../../services/analysis/text_utils.dart';

/// One past session in a list.
class SessionTile extends StatelessWidget {
  const SessionTile({super.key, required this.session, required this.now, this.showDay = true});

  final PracticeSession session;
  final DateTime now;
  final bool showDay;

  @override
  Widget build(BuildContext context) {
    final score = session.analysis?.metrics.overallScore;
    final t = session.createdAt;
    final time = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return ListTile(
      onTap: session.id == null ? null : () => context.push(Routes.session(session.id!)),
      leading: ModeAvatar(session.mode, size: 40),
      title: Text(session.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall),
      subtitle: Text(
        '${showDay ? '${relativeDay(t, now)}, ' : ''}$time · ${formatClock(session.durationMs)}',
        style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
      ),
      trailing: score == null || (session.analysis?.metrics.wordCount ?? 0) == 0
          ? const Icon(Icons.chevron_right_rounded)
          : Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: ScoreRing.colorFor(context, score).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                '$score',
                style: context.text.titleSmall?.copyWith(color: ScoreRing.colorFor(context, score)),
              ),
            ),
    );
  }
}
