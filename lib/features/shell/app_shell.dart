import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/brand.dart';

/// Tabs: bottom bar on phones, side rail on tablets, desktop and web.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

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
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _go,
            extended: false,
            groupAlignment: -0.85,
            leading: const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 20),
              child: BrandIcon(size: 44),
            ),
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
