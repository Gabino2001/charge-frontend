import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../state/notifications_controller.dart';
import '../../widgets/app_shell.dart';

/// Navigation du préparateur : Effectif · Programmes · Compte.
class CoachShell extends StatefulWidget {
  const CoachShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<CoachShell> createState() => _CoachShellState();
}

class _CoachShellState extends State<CoachShell> {
  late final NotificationsController _notifications = context.read<NotificationsController>();

  static const List<ShellDestination> _destinations = <ShellDestination>[
    ShellDestination(label: 'Effectif', icon: Icons.groups_outlined, selectedIcon: Icons.groups_rounded),
    ShellDestination(label: 'Programmes', icon: Icons.view_agenda_outlined, selectedIcon: Icons.view_agenda_rounded),
    ShellDestination(label: 'Compte', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _notifications.start());
  }

  @override
  void dispose() {
    _notifications.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(navigationShell: widget.navigationShell, destinations: _destinations);
  }
}
