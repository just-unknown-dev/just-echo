import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models/session.dart';
import '../../services/habits/habits.dart';
import '../shared/session_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  PracticeMode? _filter;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('All recordings')),
    body: SignalBuilder(
      signal: appState.sessions,
      builder: (context, all, _) {
        final sessions = all.where((s) => _filter == null || s.mode == _filter).toList();
        final groups = <DateTime, List<PracticeSession>>{};
        for (final s in sessions) {
          groups.putIfAbsent(dayOf(s.createdAt), () => []).add(s);
        }
        final now = appState.now();
        return PageBody(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                  ),
                  for (final m in PracticeMode.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(EchoIcons.mode(m), size: 16, color: context.echo.mode(m)),
                        label: Text(m.label),
                        selected: _filter == m,
                        onSelected: (_) => setState(() => _filter = m),
                      ),
                    ),
                ],
              ),
            ),
            if (sessions.isEmpty)
              EmptyState(
                title: 'Nothing here yet',
                message: 'Your recordings will be listed here, newest first.',
                action: 'Start practicing',
                onAction: () => context.go(Routes.practice),
              ),
            for (final entry in groups.entries) ...[
              SectionHeader(relativeDay(entry.key, now), top: 20),
              Card(
                child: Column(
                  children: [
                    for (final s in entry.value) SessionTile(session: s, now: now, showDay: false),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}
