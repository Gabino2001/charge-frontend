import '../../core/utils/json_helpers.dart';
import 'enums.dart';

class Player {
  Player({
    required this.id,
    required this.fullName,
    required this.poste,
    required this.initials,
    required this.exercisesDone,
    required this.exercisesTotal,
    required this.wellnessSubmittedToday,
    required this.rpeSubmittedToday,
    required this.hasActiveAlerts,
    required this.acwrRatio,
    required this.acwrZone,
  });

  final int id;
  final String fullName;
  final String? poste;
  final String initials;
  final int exercisesDone;
  final int exercisesTotal;
  final bool wellnessSubmittedToday;
  final bool rpeSubmittedToday;
  final bool hasActiveAlerts;
  final double? acwrRatio;
  final AcwrZone acwrZone;

  factory Player.fromJson(Map<String, dynamic> j) {
    final String name = asString(j['fullName']) ?? '';
    return Player(
      id: asInt(j['id']) ?? 0,
      fullName: name,
      poste: asString(j['poste']),
      initials: asString(j['initials']) ?? (name.isEmpty ? '?' : name[0].toUpperCase()),
      exercisesDone: asInt(j['exercisesDone']) ?? 0,
      exercisesTotal: asInt(j['exercisesTotal']) ?? 0,
      wellnessSubmittedToday: asBool(j['wellnessSubmittedToday']),
      rpeSubmittedToday: asBool(j['rpeSubmittedToday']),
      hasActiveAlerts: asBool(j['hasActiveAlerts']),
      acwrRatio: asDouble(j['acwrRatio']),
      acwrZone: AcwrZone.fromApi(asString(j['acwrZone'])),
    );
  }

  /// Plus le score est haut, plus le joueur demande l'attention du préparateur aujourd'hui.
  int get attentionScore {
    int score = 0;
    if (hasActiveAlerts) score += 8;
    if (acwrZone == AcwrZone.highRisk) score += 6;
    if (acwrZone == AcwrZone.elevated) score += 3;
    if (!wellnessSubmittedToday) score += 2;
    return score;
  }

  double get progress => exercisesTotal == 0 ? 0 : exercisesDone / exercisesTotal;
}

class PlayerAlert {
  PlayerAlert({required this.type, required this.message, required this.severity});

  final String type;
  final String message;
  final String severity;

  factory PlayerAlert.fromJson(Map<String, dynamic> j) => PlayerAlert(
        type: asString(j['type']) ?? '',
        message: asString(j['message']) ?? '',
        severity: asString(j['severity']) ?? 'LOW',
      );
}
