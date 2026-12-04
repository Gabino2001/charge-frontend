import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../state/player_session_controller.dart';

/// Bandeau de récupération : compte à rebours circulaire, visible tant que le minuteur tourne.
class RestTimerBar extends StatelessWidget {
  const RestTimerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.read<PlayerSessionController>();
    // `select` ne reconstruit que lorsqu'un minuteur démarre ou se termine ; le décompte, lui, suit `tick`.
    final RestTimer? t = context.select<PlayerSessionController, RestTimer?>((PlayerSessionController ctrl) => ctrl.restTimer);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: t == null
          ? const SizedBox(width: double.infinity)
          : ValueListenableBuilder<int>(
              valueListenable: c.tick,
              builder: (BuildContext context, int _, Widget? child) => _Bar(timer: t),
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.timer});

  final RestTimer timer;

  @override
  Widget build(BuildContext context) {
    final int remaining = timer.remainingSeconds;
    return Semantics(
      liveRegion: true,
      label: 'Récupération, $remaining secondes restantes',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: AppColors.surfaceAlt,
          border: Border(top: BorderSide(color: AppColors.green, width: 2)),
        ),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: CircularProgressIndicator(
                        value: timer.progress,
                        strokeWidth: 5,
                        color: AppColors.green,
                        backgroundColor: AppColors.border,
                      ),
                    ),
                    Text(Fmt.clock(remaining), style: AppText.mono(13)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('RÉCUPÉRATION', style: AppText.overline(color: AppColors.greenText)),
                    const SizedBox(height: 2),
                    Text(timer.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.display(17)),
                    Text('La suite se débloque à la fin du compte à rebours.', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(12, color: AppColors.steel)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
