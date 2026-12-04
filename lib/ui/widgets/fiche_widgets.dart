import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models/health.dart';
import 'common.dart';
import 'plate_stack.dart';
import 'rm_chips.dart';

/// Carte d'une entrée de fiche : 1RM, disques, test d'origine et tableau de charges.
class FicheCard extends StatelessWidget {
  const FicheCard({super.key, required this.entry, this.actions, this.onTap, this.selected = false});

  final FicheEntry entry;
  final List<Widget>? actions;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: selected ? AppColors.blueText : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(entry.exerciseName.toUpperCase(), style: AppText.display(18)),
                    const SizedBox(height: 2),
                    Text('Test : ${Fmt.kg(entry.weight)} kg × ${entry.reps} · ${Fmt.dayYearFrom(entry.testedAt)}', style: AppText.body(12, color: AppColors.steel)),
                  ],
                ),
              ),
              if (actions != null) ...actions!,
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(Fmt.kg(entry.oneRepMax), style: AppText.mono(38)),
              const SizedBox(width: 6),
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('kg · 1RM', style: AppText.body(13, color: AppColors.steel))),
              const Spacer(),
              Flexible(child: SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true, child: PlateStack(weight: entry.oneRepMax))),
            ],
          ),
          if (entry.rmTable.isNotEmpty) ...<Widget>[const SizedBox(height: 14), RmChips(table: entry.rmTable)],
        ],
      ),
    );
  }
}

/// Carte d'un objectif de 1RM avec barre de progression.
class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.goal, this.onDelete});

  final Goal goal;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final int pct = goal.progressPercent ?? 0;
    final Color color = goal.achieved ? AppColors.green : AppColors.blue;
    return AppCard(
      accent: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(goal.exerciseName.toUpperCase(), style: AppText.display(17))),
              if (goal.achieved) const Tag('Atteint', icon: Icons.emoji_events_rounded, color: AppColors.greenText),
              if (onDelete != null) IconButton(tooltip: 'Supprimer l’objectif', onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, color: AppColors.steel)),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(value: pct / 100, color: color),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text('${Fmt.kg(goal.currentOneRepMax)} / ${Fmt.kg(goal.targetOneRepMax)} kg', style: AppText.mono(12)),
              const Spacer(),
              Text(<String>['$pct%', if (goal.targetDate != null) 'avant le ${Fmt.dayShort(goal.targetDate)}'].join(' · '), style: AppText.body(12, color: AppColors.steel)),
            ],
          ),
        ],
      ),
    );
  }
}
