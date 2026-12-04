import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models/enums.dart';
import '../../data/models/exercise.dart';
import 'common.dart';

/// Badge de la zone de risque ACWR (ratio charge aiguë / chronique).
class AcwrBadge extends StatelessWidget {
  const AcwrBadge({super.key, required this.zone, required this.ratio, this.compact = false});

  final AcwrZone zone;
  final double? ratio;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (zone == AcwrZone.insufficient) return const SizedBox.shrink();
    return Tag(
      compact ? Fmt.ratio(ratio) : '${Fmt.ratio(ratio)} · ${zone.label}',
      icon: zone == AcwrZone.highRisk ? Icons.warning_amber_rounded : Icons.speed_rounded,
      color: zone.color,
      mono: false,
    );
  }
}

/// Étiquettes des paramètres de prescription d'un exercice (séries, tempo, régime, %RM…).
class ExerciseTags extends StatelessWidget {
  const ExerciseTags({super.key, required this.spec, this.suggestedKg});

  final ExerciseSpec spec;
  final double? suggestedKg;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tags = <Widget>[];
    if (spec.sets != null || (spec.reps ?? '').isNotEmpty) {
      final String sets = spec.sets != null ? '${spec.sets}' : '';
      final String reps = (spec.reps ?? '').isNotEmpty ? spec.reps! : '';
      final String label = sets.isNotEmpty && reps.isNotEmpty ? '$sets × $reps' : (sets.isNotEmpty ? '$sets séries' : '$reps reps');
      tags.add(Tag(label, icon: Icons.repeat_rounded, color: AppColors.chalk, mono: true));
    }
    if (spec.percentRm != null && spec.percentRm! > 0) {
      tags.add(Tag('${spec.percentRm}% RM', icon: Icons.percent_rounded, color: AppColors.blueText));
    }
    if (suggestedKg != null) {
      tags.add(Tag('${Fmt.kg(suggestedKg)} kg', icon: Icons.fitness_center_rounded, color: AppColors.yellow, mono: true));
    }
    if ((spec.tempo ?? '').isNotEmpty) {
      tags.add(Tag('Tempo ${spec.tempo}', icon: Icons.timer_outlined, color: AppColors.steel, mono: true));
    }
    if (spec.regime != null) {
      String r = spec.regime!.label;
      if (spec.regime == ContractionRegime.isometrique && spec.isoHoldSeconds != null) r = '$r ${spec.isoHoldSeconds} s';
      tags.add(Tag(r, icon: Icons.bolt_rounded, color: AppColors.steel));
    }
    if (spec.repsPerCluster != null) {
      final String rest = spec.intraRestSeconds != null ? ' · ${spec.intraRestSeconds} s' : '';
      tags.add(Tag('Grappes de ${spec.repsPerCluster}$rest', icon: Icons.grain_rounded, color: AppColors.steel));
    }
    if (spec.recoveryTimeSeconds != null && spec.recoveryTimeSeconds! > 0) {
      tags.add(Tag('Récup ${Fmt.restLabel(spec.recoveryTimeSeconds!)}', icon: Icons.hourglass_bottom_rounded, color: AppColors.green));
    }
    if (tags.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 6, runSpacing: 6, children: tags);
  }
}

/// Étiquette colorée de la méthode d'un bloc.
class MethodTag extends StatelessWidget {
  const MethodTag(this.method, {super.key});

  final BlockMethod method;

  @override
  Widget build(BuildContext context) => Tag(method.label, icon: method.icon, color: AppColors.blueText);
}

/// Petit titre de texte standard réutilisable.
class MutedText extends StatelessWidget {
  const MutedText(this.text, {super.key, this.size = 13, this.align});

  final String text;
  final double size;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(text, textAlign: align, style: AppText.body(size, color: AppColors.steel, height: 1.4));
}
