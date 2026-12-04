import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/exercise.dart';
import '../../../state/player_session_controller.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';
import 'exercise_card.dart';
import 'rest_timer_bar.dart';

/// Détail d'un atelier : ses exercices, verrouillés dans l'ordre quand la méthode l'impose.
class BlockScreen extends StatelessWidget {
  const BlockScreen({super.key, required this.blockKey});

  final int blockKey;

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.watch<PlayerSessionController>();
    final BlockGroup? block = c.blockByKey(blockKey);

    if (block == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Atelier introuvable',
          message: 'Cette séance a peut-être été modifiée par ton préparateur.',
          action: OutlinedButton(onPressed: () => context.canPop() ? context.pop() : context.go('/player'), child: const Text('RETOUR À LA SÉANCE')),
        ),
      );
    }

    final BlockGroup? next = c.nextBlock(block);
    final int? rest = block.recoverySeconds;
    return Scaffold(
      appBar: AppBar(
        title: Text(block.label.toUpperCase()),
        actions: <Widget>[Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: Text('${block.doneCount}/${block.items.length}', style: AppText.mono(15))))],
      ),
      bottomNavigationBar: const RestTimerBar(),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: <Widget>[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  MethodTag(block.method),
                  if (rest != null) Tag('Récup fin d’atelier ${Fmt.restLabel(rest)}', icon: Icons.hourglass_bottom_rounded, color: AppColors.green),
                ],
              ),
              const SizedBox(height: 6),
              Text(block.method.description, style: AppText.body(13, color: AppColors.steel, height: 1.4)),
              const SizedBox(height: 14),
              ProgressBar(value: block.items.isEmpty ? 0 : block.doneCount / block.items.length),
              const SizedBox(height: 16),
              for (int i = 0; i < block.items.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PlayerExerciseCard(
                    exercise: block.items[i],
                    index: i + 1,
                    locked: !c.isExerciseUnlocked(block, block.items[i]),
                    lockReason: _reason(c, block, i),
                  ),
                ),
              if (block.isComplete) ...<Widget>[
                const SizedBox(height: 8),
                const InlineDone(),
                const SizedBox(height: 12),
                if (next != null)
                  LoadingButton(
                    label: c.isBlockUnlocked(next) ? 'Atelier suivant' : 'Récupération en cours…',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: c.isBlockUnlocked(next)
                        ? () {
                            c.openBlock(next.key);
                            context.pushReplacement('/player/block/${next.key}');
                          }
                        : null,
                  )
                else
                  LoadingButton(label: 'Retour à la séance', icon: Icons.flag_rounded, color: AppColors.green, onPressed: () => context.pop()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _reason(PlayerSessionController c, BlockGroup block, int i) {
    if (i == 0 || c.isExerciseUnlocked(block, block.items[i])) return null;
    final Exercise prev = block.items[i - 1];
    return prev.done ? 'Récupération en cours après « ${prev.title} »' : 'Termine d’abord « ${prev.title} »';
  }
}

class InlineDone extends StatelessWidget {
  const InlineDone({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.green.o(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.green.o(0.5))),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle_rounded, color: AppColors.greenText),
          const SizedBox(width: 10),
          Expanded(child: Text('Atelier terminé, bien joué !', style: AppText.body(14, weight: FontWeight.w600))),
        ],
      ),
    );
  }
}
