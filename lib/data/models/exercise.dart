import '../../core/utils/json_helpers.dart';
import 'enums.dart';

/// Exercice reçu par un joueur (réponse du backend).
class Exercise {
  Exercise({
    required this.id,
    required this.title,
    required this.referenceExerciseName,
    required this.sets,
    required this.reps,
    required this.tempo,
    required this.regime,
    required this.isoHoldSeconds,
    required this.repsPerCluster,
    required this.intraRestSeconds,
    required this.loadKg,
    required this.videoUrl,
    required this.consigne,
    required this.scheduledFor,
    required this.done,
    required this.playerId,
    required this.completedAt,
    required this.recoveryTimeSeconds,
    required this.blockMethod,
    required this.phase,
    required this.warmupDurationMinutes,
    required this.blockIndex,
    required this.blockRecoveryTimeSeconds,
    required this.exerciseRpe,
    required this.sessionId,
    required this.sessionNumber,
    required this.percentRm,
    required this.loadFeedback,
    required this.loadComment,
    required this.orderIndex,
  });

  final int id;
  final String title;
  final String? referenceExerciseName;
  final int? sets;
  final String? reps;
  final String? tempo;
  final ContractionRegime? regime;
  final int? isoHoldSeconds;
  final int? repsPerCluster;
  final int? intraRestSeconds;
  final double? loadKg;
  final String? videoUrl;
  final String? consigne;
  final String scheduledFor;
  final bool done;
  final int playerId;
  final DateTime? completedAt;
  final int? recoveryTimeSeconds;
  final BlockMethod blockMethod;
  final ExercisePhase phase;
  final int? warmupDurationMinutes;
  final int? blockIndex;
  final int? blockRecoveryTimeSeconds;
  final int? exerciseRpe;
  final int? sessionId;
  final int? sessionNumber;
  final int? percentRm;
  final LoadFeedback? loadFeedback;
  final String? loadComment;
  final int? orderIndex;

  bool get isWarmup => phase == ExercisePhase.echauffement;

  factory Exercise.fromJson(Map<String, dynamic> j) {
    return Exercise(
      id: asInt(j['id']) ?? 0,
      title: asString(j['title']) ?? '',
      referenceExerciseName: asString(j['referenceExerciseName']),
      sets: asInt(j['sets']),
      reps: asString(j['reps']),
      tempo: asString(j['tempo']),
      regime: ContractionRegime.fromApi(asString(j['regime'])),
      isoHoldSeconds: asInt(j['isoHoldSeconds']),
      repsPerCluster: asInt(j['repsPerCluster']),
      intraRestSeconds: asInt(j['intraRestSeconds']),
      loadKg: asDouble(j['loadKg']),
      videoUrl: asString(j['videoUrl']),
      consigne: asString(j['consigne']),
      scheduledFor: asString(j['scheduledFor']) ?? '',
      done: asBool(j['done']),
      playerId: asInt(j['playerId']) ?? 0,
      completedAt: asDateTime(j['completedAt']),
      recoveryTimeSeconds: asInt(j['recoveryTimeSeconds']),
      blockMethod: BlockMethod.fromApi(asString(j['blockMethod'])),
      phase: ExercisePhase.fromApi(asString(j['phase'])),
      warmupDurationMinutes: asInt(j['warmupDurationMinutes']),
      blockIndex: asInt(j['blockIndex']),
      blockRecoveryTimeSeconds: asInt(j['blockRecoveryTimeSeconds']),
      exerciseRpe: asInt(j['exerciseRpe']),
      sessionId: asInt(j['sessionId']),
      sessionNumber: asInt(j['sessionNumber']),
      percentRm: asInt(j['percentRm']),
      loadFeedback: LoadFeedback.fromApi(asString(j['loadFeedback'])),
      loadComment: asString(j['loadComment']),
      orderIndex: asInt(j['orderIndex']),
    );
  }
}

/// Prescription d'un exercice (champs communs à un exercice de programme et à un exercice assigné).
/// Classe mutable utilisée par les formulaires.
class ExerciseSpec {
  ExerciseSpec({
    this.title = '',
    this.referenceExerciseName,
    this.sets,
    this.reps,
    this.tempo,
    this.regime,
    this.isoHoldSeconds,
    this.repsPerCluster,
    this.intraRestSeconds,
    this.loadKg,
    this.videoUrl,
    this.consigne,
    this.recoveryTimeSeconds,
    this.percentRm,
  });

  String title;
  String? referenceExerciseName;
  int? sets;
  String? reps;
  String? tempo;
  ContractionRegime? regime;
  int? isoHoldSeconds;
  int? repsPerCluster;
  int? intraRestSeconds;
  double? loadKg;
  String? videoUrl;
  String? consigne;
  int? recoveryTimeSeconds;
  int? percentRm;

  ExerciseSpec copy() => ExerciseSpec(
        title: title,
        referenceExerciseName: referenceExerciseName,
        sets: sets,
        reps: reps,
        tempo: tempo,
        regime: regime,
        isoHoldSeconds: isoHoldSeconds,
        repsPerCluster: repsPerCluster,
        intraRestSeconds: intraRestSeconds,
        loadKg: loadKg,
        videoUrl: videoUrl,
        consigne: consigne,
        recoveryTimeSeconds: recoveryTimeSeconds,
        percentRm: percentRm,
      );

  factory ExerciseSpec.fromExercise(Exercise e) => ExerciseSpec(
        title: e.title,
        referenceExerciseName: e.referenceExerciseName,
        sets: e.sets,
        reps: e.reps,
        tempo: e.tempo,
        regime: e.regime,
        isoHoldSeconds: e.isoHoldSeconds,
        repsPerCluster: e.repsPerCluster,
        intraRestSeconds: e.intraRestSeconds,
        loadKg: e.loadKg,
        videoUrl: e.videoUrl,
        consigne: e.consigne,
        recoveryTimeSeconds: e.recoveryTimeSeconds,
        percentRm: e.percentRm,
      );

  factory ExerciseSpec.fromJson(Map<String, dynamic> j) => ExerciseSpec(
        title: asString(j['title']) ?? '',
        referenceExerciseName: asString(j['referenceExerciseName']),
        sets: asInt(j['sets']),
        reps: asString(j['reps']),
        tempo: asString(j['tempo']),
        regime: ContractionRegime.fromApi(asString(j['regime'])),
        isoHoldSeconds: asInt(j['isoHoldSeconds']),
        repsPerCluster: asInt(j['repsPerCluster']),
        intraRestSeconds: asInt(j['intraRestSeconds']),
        loadKg: asDouble(j['loadKg']),
        videoUrl: asString(j['videoUrl']),
        consigne: asString(j['consigne']),
        recoveryTimeSeconds: asInt(j['recoveryTimeSeconds']),
        percentRm: asInt(j['percentRm']),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title.trim(),
        'referenceExerciseName': _nullIfBlank(referenceExerciseName),
        'sets': sets,
        'reps': _nullIfBlank(reps),
        'tempo': _nullIfBlank(tempo),
        'regime': regime?.api,
        'isoHoldSeconds': isoHoldSeconds,
        'repsPerCluster': repsPerCluster,
        'intraRestSeconds': intraRestSeconds,
        'loadKg': loadKg,
        'videoUrl': _nullIfBlank(videoUrl),
        'consigne': _nullIfBlank(consigne),
        'recoveryTimeSeconds': recoveryTimeSeconds,
        'percentRm': percentRm,
      };
}

String? _nullIfBlank(String? s) {
  if (s == null) return null;
  final String t = s.trim();
  return t.isEmpty ? null : t;
}

/// Corps d'une requête « assigner / modifier un exercice » côté préparateur.
class ExerciseAssignment {
  ExerciseAssignment({
    required this.spec,
    this.scheduledFor,
    this.blockMethod = BlockMethod.circuit,
    this.blockIndex,
    this.blockRecoveryTimeSeconds,
  });

  final ExerciseSpec spec;
  final String? scheduledFor;
  final BlockMethod blockMethod;
  final int? blockIndex;
  final int? blockRecoveryTimeSeconds;

  Map<String, dynamic> toJson() => <String, dynamic>{
        ...spec.toJson(),
        'scheduledFor': scheduledFor,
        'blockMethod': blockMethod.api,
        'blockIndex': blockIndex,
        'blockRecoveryTimeSeconds': blockRecoveryTimeSeconds,
      };
}
