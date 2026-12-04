import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import 'common.dart';

class ShellDestination {
  const ShellDestination({required this.label, required this.icon, required this.selectedIcon});

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Coquille de navigation : barre en bas sur téléphone, rail latéral sur tablette / web.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
    this.overlay,
  });

  final StatefulNavigationShell navigationShell;
  final List<ShellDestination> destinations;

  /// Bandeau affiché au-dessus de la navigation (ex. minuteur de récupération).
  final Widget? overlay;

  void _onSelect(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.of(context).size.width >= 760;
    final Widget content = Column(
      children: <Widget>[
        Expanded(child: navigationShell),
        if (overlay != null) overlay!,
      ],
    );

    if (wide) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            SafeArea(
              child: NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelect,
                labelType: NavigationRailLabelType.all,
                leading: const Padding(padding: EdgeInsets.fromLTRB(0, 16, 0, 24), child: Brand(size: 18)),
                destinations: <NavigationRailDestination>[
                  for (final ShellDestination d in destinations)
                    NavigationRailDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: Text(d.label.toUpperCase())),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      body: content,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onSelect,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: <Widget>[
            for (final ShellDestination d in destinations)
              NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.label.toUpperCase()),
          ],
        ),
      ),
    );
  }
}
