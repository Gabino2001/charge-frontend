import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Méthode d'exécution d'un bloc (atelier), portée par le bloc.
enum BlockMethod {
  simple('SIMPLE', 'Simple', 'Un exercice à la fois, récupération après chaque série.', Icons.looks_one_rounded),
  superset('SUPERSET', 'Super set', 'Exercices enchaînés sans repos ; récupération à la fin du bloc.', Icons.compare_arrows_rounded),
  circuit('CIRCUIT', 'Circuit', 'Récupération après chaque exercice, puis on passe au suivant.', Icons.loop_rounded),
  cluster('CLUSTER', 'Cluster', 'Série fractionnée en grappes, avec repos intra-série.', Icons.grain_rounded),
  contraste('CONTRASTE', 'Contraste', 'Alternance charge lourde / mouvement explosif.', Icons.bolt_rounded);

  const BlockMethod(this.api, this.label, this.description, this.icon);

  final String api;
  final String label;
  final String description;
  final IconData icon;

  /// Vrai quand la récupération se prend une fois tout le bloc terminé.
  bool get usesBlockRecovery => this == BlockMethod.superset || this == BlockMethod.contraste;

  static BlockMethod fromApi(String? value) {
    for (final BlockMethod m in BlockMethod.values) {
      if (m.api == value) return m;
    }
    return BlockMethod.circuit;
  }
}

enum ContractionRegime {
  concentrique('CONCENTRIQUE', 'Concentrique'),
  excentrique('EXCENTRIQUE', 'Excentrique'),
  isometrique('ISOMETRIQUE', 'Isométrique'),
  pliometrique('PLIOMETRIQUE', 'Pliométrique');

  const ContractionRegime(this.api, this.label);
  final String api;
  final String label;

  static ContractionRegime? fromApi(String? value) {
    for (final ContractionRegime r in ContractionRegime.values) {
      if (r.api == value) return r;
    }
    return null;
  }
}

enum ExercisePhase {
  echauffement('ECHAUFFEMENT'),
  principal('PRINCIPAL');

  const ExercisePhase(this.api);
  final String api;

  static ExercisePhase fromApi(String? value) => value == 'ECHAUFFEMENT' ? ExercisePhase.echauffement : ExercisePhase.principal;
}

enum LoadFeedback {
  tooHeavy('TOO_HEAVY', 'Trop lourd', Icons.trending_up_rounded),
  perfect('PERFECT', 'Charge parfaite', Icons.check_circle_outline_rounded),
  tooLight('TOO_LIGHT', 'Trop léger', Icons.trending_down_rounded);

  const LoadFeedback(this.api, this.label, this.icon);
  final String api;
  final String label;
  final IconData icon;

  static LoadFeedback? fromApi(String? value) {
    for (final LoadFeedback f in LoadFeedback.values) {
      if (f.api == value) return f;
    }
    return null;
  }
}

/// Zone de risque du ratio charge aiguë / chronique (ACWR).
enum AcwrZone {
  low('LOW', 'Sous-charge', AppColors.blueText),
  optimal('OPTIMAL', 'Charge optimale', AppColors.greenText),
  elevated('ELEVATED', 'À surveiller', AppColors.yellow),
  highRisk('HIGH_RISK', 'Risque élevé', AppColors.red),
  insufficient('INSUFFICIENT_DATA', 'Données insuffisantes', AppColors.steel);

  const AcwrZone(this.api, this.label, this.color);
  final String api;
  final String label;
  final Color color;

  static AcwrZone fromApi(String? value) {
    for (final AcwrZone z in AcwrZone.values) {
      if (z.api == value) return z;
    }
    return AcwrZone.insufficient;
  }
}
