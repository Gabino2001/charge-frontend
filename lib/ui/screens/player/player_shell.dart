import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../state/player_session_controller.dart';
import '../../../state/toast.dart';
import '../../widgets/app_shell.dart';
import 'rest_timer_bar.dart';

/// Navigation du joueur : Séance · Ma fiche · Historique · Compte.
class PlayerShell extends StatefulWidget {
  const PlayerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<PlayerShell> createState() => _PlayerShellState();
}

class _PlayerShellState extends State<PlayerShell> {
  late final PlayerSessionController _controller = context.read<PlayerSessionController>();

  static const List<ShellDestination> _destinations = <ShellDestination>[
    ShellDestination(label: 'Séance', icon: Icons.fitness_center_outlined, selectedIcon: Icons.fitness_center_rounded),
    ShellDestination(label: 'Ma fiche', icon: Icons.calculate_outlined, selectedIcon: Icons.calculate_rounded),
    ShellDestination(label: 'Historique', icon: Icons.history_rounded, selectedIcon: Icons.history_rounded),
    ShellDestination(label: 'Compte', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _controller.onMessage = (String m) => AppToast.show(m);
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.start());
  }

  @override
  void dispose() {
    _controller.onMessage = null;
    _controller.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      navigationShell: widget.navigationShell,
      destinations: _destinations,
      overlay: const RestTimerBar(),
    );
  }
}
