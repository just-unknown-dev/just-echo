import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/content_library.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../../services/analysis/script_markup.dart';

class DrillLibraryScreen extends StatefulWidget {
  const DrillLibraryScreen({super.key, required this.kind});
  final DrillKind kind;

  @override
  State<DrillLibraryScreen> createState() => _DrillLibraryScreenState();
}

class _DrillLibraryScreenState extends State<DrillLibraryScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final mode = PracticeMode.fromDrillKind(widget.kind);
    final categories = ContentLibrary.categoriesOf(widget.kind);
    final drills = ContentLibrary.drillsOf(widget.kind)
        .where((d) => _category == null || d.category == _category)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.label)),
      body: SignalBuilder(
        signal: appState.sessions,
        builder: (context, _, _) {
          final best = appState.bestScores();
          return PageBody(
            children: [
              Text(
                mode.tagline,
                style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = c),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final d in drills)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DrillCard(drill: d, best: best[d.id], mode: mode),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DrillCard extends StatelessWidget {
  const _DrillCard({required this.drill, required this.best, required this.mode});
  final Drill drill;
  final int? best;
  final PracticeMode mode;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push(Routes.drill(drill.id)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(drill.title, style: context.text.titleMedium)),
                if (best != null)
                  TagChip('Best $best', color: ScoreRing.colorFor(context, best!), icon: Icons.star_rounded),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              ScriptMarkup.plainText(drill.text),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TagChip(drill.category, color: context.echo.mode(mode)),
                const SizedBox(width: 10),
                DifficultyDots(drill.difficulty),
                const Spacer(),
                if (drill.source != null)
                  Flexible(
                    child: Text(
                      drill.source!,
                      style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
