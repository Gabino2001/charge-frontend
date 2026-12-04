import '../../core/utils/json_helpers.dart';

// ---------------------------------------------------------------- Bien-être

class WellnessEntry {
  WellnessEntry({
    required this.id,
    required this.entryDate,
    required this.mood,
    required this.sleep,
    required this.fatigue,
    required this.soreness,
    required this.stress,
    required this.painLocation,
  });

  final int id;
  final String entryDate;
  final int mood;
  final int sleep;
  final int fatigue;
  final int soreness;
  final int stress;
  final String? painLocation;

  double get average => (mood + sleep + fatigue + soreness + stress) / 5;

  factory WellnessEntry.fromJson(Map<String, dynamic> j) => WellnessEntry(
        id: asInt(j['id']) ?? 0,
        entryDate: asString(j['entryDate']) ?? '',
        mood: asInt(j['mood']) ?? 0,
        sleep: asInt(j['sleep']) ?? 0,
        fatigue: asInt(j['fatigue']) ?? 0,
        soreness: asInt(j['soreness']) ?? 0,
        stress: asInt(j['stress']) ?? 0,
        painLocation: asString(j['painLocation']),
      );
}

class WellnessQuestion {
  const WellnessQuestion(this.id, this.label, this.low, this.high, this.emoji);

  final String id;
  final String label;
  final String low;
  final String high;
  final String emoji;
}

const List<WellnessQuestion> wellnessQuestions = <WellnessQuestion>[
  WellnessQuestion('mood', "Comment te sens-tu aujourd'hui ?", 'Pas top', 'Excellent', '🙂'),
  WellnessQuestion('sleep', 'As-tu bien dormi cette nuit ?', 'Mauvaise nuit', 'Très bien dormi', '😴'),
  WellnessQuestion('fatigue', 'Ton niveau de fatigue ?', 'Épuisé', "Plein d'énergie", '⚡'),
  WellnessQuestion('soreness', 'As-tu mal quelque part ?', 'Beaucoup mal', 'Aucune douleur', '💪'),
  WellnessQuestion('stress', 'Ton niveau de stress ?', 'Très stressé', 'Détendu', '🧘'),
];

// ---------------------------------------------------------------- Séances & RPE

class TrainingSession {
  TrainingSession({
    required this.id,
    required this.sessionDate,
    required this.sessionNumber,
    required this.status,
    required this.rpe,
    required this.durationMinutes,
    required this.trainingLoad,
    required this.comment,
    required this.completedAt,
    required this.warmupVideoUrl,
    required this.warmupDurationMinutes,
  });

  final int id;
  final String sessionDate;
  final int sessionNumber;
  final String status;
  final int? rpe;
  final int? durationMinutes;
  final int? trainingLoad;
  final String? comment;
  final DateTime? completedAt;
  final String? warmupVideoUrl;
  final int? warmupDurationMinutes;

  bool get isCompleted => status == 'COMPLETED';

  factory TrainingSession.fromJson(Map<String, dynamic> j) => TrainingSession(
        id: asInt(j['id']) ?? 0,
        sessionDate: asString(j['sessionDate']) ?? '',
        sessionNumber: asInt(j['sessionNumber']) ?? 1,
        status: asString(j['status']) ?? 'IN_PROGRESS',
        rpe: asInt(j['rpe']),
        durationMinutes: asInt(j['durationMinutes']),
        trainingLoad: asInt(j['trainingLoad']),
        comment: asString(j['comment']),
        completedAt: asDateTime(j['completedAt']),
        warmupVideoUrl: asString(j['warmupVideoUrl']),
        warmupDurationMinutes: asInt(j['warmupDurationMinutes']),
      );
}

/// Échelle de Borg CR10 : 0 = repos total, 10 = effort maximal.
const Map<int, String> rpeLabels = <int, String>{
  0: 'Repos',
  1: 'Très très facile',
  2: 'Facile',
  3: 'Modéré',
  4: 'Un peu dur',
  5: 'Dur',
  6: 'Dur',
  7: 'Très dur',
  8: 'Très dur',
  9: 'Très très dur',
  10: 'Maximal',
};

// ---------------------------------------------------------------- Fiche & objectifs

class RmEntry {
  RmEntry(this.percentage, this.weight);

  final int percentage;
  final double weight;

  factory RmEntry.fromJson(Map<String, dynamic> j) => RmEntry(asInt(j['percentage']) ?? 0, asDouble(j['weight']) ?? 0);
}

class FicheEntry {
  FicheEntry({
    required this.id,
    required this.exerciseName,
    required this.weight,
    required this.reps,
    required this.oneRepMax,
    required this.rmTable,
    required this.testedAt,
  });

  final int id;
  final String exerciseName;
  final double weight;
  final int reps;
  final double oneRepMax;
  final List<RmEntry> rmTable;
  final DateTime? testedAt;

  factory FicheEntry.fromJson(Map<String, dynamic> j) => FicheEntry(
        id: asInt(j['id']) ?? 0,
        exerciseName: asString(j['exerciseName']) ?? '',
        weight: asDouble(j['weight']) ?? 0,
        reps: asInt(j['reps']) ?? 0,
        oneRepMax: asDouble(j['oneRepMax']) ?? 0,
        rmTable: asList(j['rmTable']).map(RmEntry.fromJson).toList(),
        testedAt: asDateTime(j['testedAt']),
      );
}

class TrendPoint {
  TrendPoint(this.date, this.value);

  final String date;
  final double value;

  factory TrendPoint.fromJson(Map<String, dynamic> j) => TrendPoint(asString(j['date']) ?? '', asDouble(j['value']) ?? 0);
}

class Goal {
  Goal({
    required this.id,
    required this.exerciseName,
    required this.targetOneRepMax,
    required this.targetDate,
    required this.currentOneRepMax,
    required this.progressPercent,
    required this.achieved,
  });

  final int id;
  final String exerciseName;
  final double targetOneRepMax;
  final String? targetDate;
  final double? currentOneRepMax;
  final int? progressPercent;
  final bool achieved;

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        id: asInt(j['id']) ?? 0,
        exerciseName: asString(j['exerciseName']) ?? '',
        targetOneRepMax: asDouble(j['targetOneRepMax']) ?? 0,
        targetDate: asString(j['targetDate']),
        currentOneRepMax: asDouble(j['currentOneRepMax']),
        progressPercent: asInt(j['progressPercent']),
        achieved: asBool(j['achieved']),
      );
}

// ---------------------------------------------------------------- Blessures

class Injury {
  Injury({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.startDate,
    required this.endDate,
  });

  final int id;
  final String title;
  final String? description;
  final String status;
  final String? startDate;
  final String? endDate;

  bool get isActive => status != 'RETABLI';

  factory Injury.fromJson(Map<String, dynamic> j) => Injury(
        id: asInt(j['id']) ?? 0,
        title: asString(j['title']) ?? '',
        description: asString(j['description']),
        status: asString(j['status']) ?? 'EN_COURS',
        startDate: asString(j['startDate']),
        endDate: asString(j['endDate']),
      );
}

// ---------------------------------------------------------------- ACWR

class AcwrSummary {
  AcwrSummary({required this.acuteLoad, required this.chronicLoad, required this.ratio, required this.zone});

  final double? acuteLoad;
  final double? chronicLoad;
  final double? ratio;
  final String zone;

  factory AcwrSummary.fromJson(Map<String, dynamic> j) => AcwrSummary(
        acuteLoad: asDouble(j['acuteLoad']),
        chronicLoad: asDouble(j['chronicLoad']),
        ratio: asDouble(j['ratio']),
        zone: asString(j['zone']) ?? 'INSUFFICIENT_DATA',
      );
}

class AcwrPoint {
  AcwrPoint(this.date, this.ratio);

  final String date;
  final double? ratio;

  factory AcwrPoint.fromJson(Map<String, dynamic> j) => AcwrPoint(asString(j['date']) ?? '', asDouble(j['ratio']));
}

// ---------------------------------------------------------------- Notifications

class AppNotification {
  AppNotification({required this.id, required this.message, required this.read, required this.relatedExerciseId, required this.createdAt});

  final int id;
  final String message;
  final bool read;
  final int? relatedExerciseId;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: asInt(j['id']) ?? 0,
        message: asString(j['message']) ?? '',
        read: asBool(j['read']),
        relatedExerciseId: asInt(j['relatedExerciseId']),
        createdAt: asDateTime(j['createdAt']),
      );
}
