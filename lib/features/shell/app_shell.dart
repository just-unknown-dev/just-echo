import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/brand.dart';
import '../../core/theme.dart';

/// Tabs: bottom bar on phones, a compact side rail on tablets, and a
/// labelled sidebar (with the streak and today's warm-up) on wide windows.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// From this window width, the rail becomes a labelled sidebar.
  static const sidebarMinWidth = 1100.0;
  static const _sidebarWidth = 232.0;

  static const _items = [
    (Icons.wb_sunny_outlined, Icons.wb_sunny_rounded, 'Today'),
    (Icons.mic_none_rounded, Icons.mic_rounded, 'Practice'),
    (Icons.insights_outlined, Icons.insights_rounded, 'Progress'),
    (Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
  ];

  void _go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 720) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _go,
          destinations: [
            for (final (icon, selected, label) in _items)
              NavigationDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: label),
          ],
        ),
      );
    }
    final sidebar = width >= sidebarMinWidth;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _go,
            extended: sidebar,
            minExtendedWidth: _sidebarWidth,
            // The theme puts labels under icons; the sidebar puts them beside.
            labelType: sidebar ? NavigationRailLabelType.none : null,
            groupAlignment: -0.85,
            leading: sidebar
                ? const _SidebarBrand()
                : const Padding(
                    padding: EdgeInsets.only(top: 12, bottom: 20),
                    child: BrandIcon(size: 44),
                  ),
            trailing: sidebar ? const _SidebarStatus() : null,
            trailingAtBottom: true,
            destinations: [
              for (final (icon, selected, label) in _items)
                NavigationRailDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: Text(label)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ],
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  const _SidebarBrand();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: AppShell._sidebarWidth,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 28),
      child: Row(
        children: [
          const BrandIcon(size: 40),
          const SizedBox(width: 12),
          Flexible(
            child: Text('Just Echo', style: context.text.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    ),
  );
}

/// The streak and today's warm-up, kept in view while browsing other tabs.
class _SidebarStatus extends StatelessWidget {
  const _SidebarStatus();

  @override
  Widget build(BuildContext context) {
    final state = appState;
    return SignalConsumer(
      signals: [state.sessions, state.today],
      builder: (context, _) {
        final streak = state.streak.value;
        final plan = state.plan.value;
        final fire = context.echo.streak;
        final muted = context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
        final lit = streak.current > 0;
        return SizedBox(
          width: AppShell._sidebarWidth,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Card(
              margin: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.go(Routes.today),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              color: lit ? fire : context.colors.outline, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              lit ? '${streak.current}-day streak' : 'No streak yet',
                              style: context.text.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      if (lit && !streak.practicedToday)
                        Padding(
                          padding: const EdgeInsets.only(left: 30, top: 2),
                          child: Text('Practice today to keep it', style: muted),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: plan.complete
                                ? Icon(Icons.check_circle_rounded, color: context.echo.success, size: 22)
                                : CircularProgressIndicator(
                                    value: plan.tasks.isEmpty ? 0 : plan.doneCount / plan.tasks.length,
                                    strokeWidth: 3,
                                    strokeCap: StrokeCap.round,
                                    backgroundColor: context.colors.outlineVariant,
                                  ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              plan.complete
                                  ? 'Warm-up done'
                                  : "Today's warm-up ${plan.doneCount}/${plan.tasks.length}",
                              style: context.text.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
