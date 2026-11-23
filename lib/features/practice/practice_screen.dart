import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/content_library.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        PracticeMode.pronunciation,
        'Listen to a clear voice, then echo it back. Master word stress, intonation and the words that trip you up.',
        '${ContentLibrary.drillsOf(DrillKind.pronunciation).length} drills',
        () => context.go(Routes.drillLibrary(DrillKind.pronunciation)),
      ),
      (
        PracticeMode.pacing,
        'Mimic famous speeches and everyday conversations to fix rushing, flat delivery and awkward pauses.',
        '${ContentLibrary.drillsOf(DrillKind.pacing).length} passages',
        () => context.go(Routes.drillLibrary(DrillKind.pacing)),
      ),
      (
        PracticeMode.eli5,
        'Get a complex topic, or bring one from your work, and explain it simply in 60 seconds.',
        '${ContentLibrary.topics.length} topics + your own',
        () => context.go(Routes.eli5Picker),
      ),
      (
        PracticeMode.journal,
        'A daily prompt and 2-3 minutes to speak freely. Build natural, unscripted flow.',
        "Today's prompt ready",
        () => context.push(Routes.journal()),
      ),
      (
        PracticeMode.reading,
        'A random paragraph whenever you have a minute. Read it aloud cold to build clear, confident reading.',
        '${ContentLibrary.drillsOf(DrillKind.reading).length} paragraphs',
        () => context.push(Routes.read()),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          children: [
            const SizedBox(height: 12),
            Text('Practice', style: context.text.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Pick a gym for your voice.',
              style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            for (final (mode, description, meta, onTap) in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ModeAvatar(mode, size: 52),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(mode.label, style: context.text.titleMedium),
                                const SizedBox(height: 4),
                                Text(
                                  description,
                                  style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                                ),
                                const SizedBox(height: 10),
                                TagChip(meta, color: context.echo.mode(mode)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right_rounded, color: context.colors.outline),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
