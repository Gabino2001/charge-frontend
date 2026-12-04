import '../../core/utils/json_helpers.dart';
import 'enums.dart';
import 'exercise.dart';

class WarmupItem {
  WarmupItem({this.title = '', this.sets, this.reps, this.videoUrl, this.consigne});

  String title;
  int? sets;
  String? reps;
  String? videoUrl;
  String? consigne;

  factory WarmupItem.fromJson(Map<String, dynamic> j) => WarmupItem(
        title: asString(j['title']) ?? '',
        sets: asInt(j['sets']),
        reps: asString(j['reps']),
        videoUrl: asString(j['videoUrl']),
        consigne: asString(j['consigne']),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title.trim(),
        'sets': sets,
        'reps': (reps ?? '').trim().isEmpty ? null : reps!.trim(),
        'videoUrl': (videoUrl ?? '').trim().isEmpty ? null : videoUrl!.trim(),
        'consigne': (consigne ?? '').trim().isEmpty ? null : consigne!.trim(),
      };
}

class ProgramBlock {
  ProgramBlock({
    this.method = BlockMethod.circuit,
    this.label,
    this.recoveryTimeSeconds,
    List<ExerciseSpec>? exercises,
  }) : exercises = exercises ?? <ExerciseSpec>[];

  BlockMethod method;
  String? label;
  int? recoveryTimeSeconds;
  List<ExerciseSpec> exercises;

  factory ProgramBlock.fromJson(Map<String, dynamic> j) => ProgramBlock(
        method: BlockMethod.fromApi(asString(j['blockMethod'])),
        label: asString(j['label']),
        recoveryTimeSeconds: asInt(j['recoveryTimeSeconds']),
        exercises: asList(j['exercises']).map(ExerciseSpec.fromJson).toList(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'blockMethod': method.api,
        'label': (label ?? '').trim().isEmpty ? null : label!.trim(),
        'recoveryTimeSeconds': recoveryTimeSeconds,
        'exercises': exercises.map((ExerciseSpec e) => e.toJson()).toList(),
      };
}

/// Un programme (modèle de séance) réutilisable par le préparateur.
class Program {
  Program({
    this.id,
    this.name = '',
    this.description,
    this.warmupDurationMinutes,
    List<WarmupItem>? warmup,
    List<ProgramBlock>? blocks,
  })  : warmup = warmup ?? <WarmupItem>[],
        blocks = blocks ?? <ProgramBlock>[];

  int? id;
  String name;
  String? description;
  int? warmupDurationMinutes;
  List<WarmupItem> warmup;
  List<ProgramBlock> blocks;

  factory Program.fromJson(Map<String, dynamic> j) => Program(
        id: asInt(j['id']),
        name: asString(j['name']) ?? '',
        description: asString(j['description']),
        warmupDurationMinutes: asInt(j['warmupDurationMinutes']),
        warmup: asList(j['warmupExercises']).map(WarmupItem.fromJson).toList(),
        blocks: asList(j['blocks']).map(ProgramBlock.fromJson).toList(),
      );

  /// Copie profonde (pour l'édition sans toucher à la liste affichée, ou pour dupliquer).
  Program copy({bool asNew = false, String? newName}) {
    return Program(
      id: asNew ? null : id,
      name: newName ?? name,
      description: description,
      warmupDurationMinutes: warmupDurationMinutes,
      warmup: warmup
          .map((WarmupItem w) => WarmupItem(title: w.title, sets: w.sets, reps: w.reps, videoUrl: w.videoUrl, consigne: w.consigne))
          .toList(),
      blocks: blocks
          .map((ProgramBlock b) => ProgramBlock(
                method: b.method,
                label: b.label,
                recoveryTimeSeconds: b.recoveryTimeSeconds,
                exercises: b.exercises.map((ExerciseSpec e) => e.copy()).toList(),
              ))
          .toList(),
    );
  }

  int get exerciseCount => blocks.fold<int>(0, (int sum, ProgramBlock b) => sum + b.exercises.length);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        'description': (description ?? '').trim().isEmpty ? null : description!.trim(),
        'warmupDurationMinutes': warmup.isEmpty && warmupDurationMinutes == null ? null : warmupDurationMinutes,
        'warmupExercises': warmup.map((WarmupItem w) => w.toJson()).toList(),
        'blocks': blocks.map((ProgramBlock b) => b.toJson()).toList(),
      };
}

class AssignResult {
  AssignResult({required this.playersCount, required this.exercisesCreatedPerPlayer});

  final int playersCount;
  final int exercisesCreatedPerPlayer;

  factory AssignResult.fromJson(Map<String, dynamic> j) => AssignResult(
        playersCount: asInt(j['playersCount']) ?? 0,
        exercisesCreatedPerPlayer: asInt(j['exercisesCreatedPerPlayer']) ?? 0,
      );
}
