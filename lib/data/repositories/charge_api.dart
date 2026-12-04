import '../../core/api/api_client.dart';
import '../../core/utils/json_helpers.dart';
import '../models/auth.dart';
import '../models/exercise.dart';
import '../models/health.dart';
import '../models/player.dart';
import '../models/program.dart';

/// Toutes les requêtes vers le backend CHARGE., regroupées par domaine.
class ChargeApi {
  ChargeApi(this._c);

  final ApiClient _c;

  // ------------------------------------------------------------ Auth & compte

  Future<AuthResponse> login(String email, String password) async {
    final dynamic r = await _c.post('/api/auth/login', body: <String, dynamic>{'email': email, 'password': password}, auth: false);
    return AuthResponse.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<AuthResponse> register(String fullName, String email, String password) async {
    final dynamic r = await _c.post(
      '/api/auth/register',
      body: <String, dynamic>{'fullName': fullName, 'email': email, 'password': password},
      auth: false,
    );
    return AuthResponse.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<String> forgotPassword(String email) async {
    final dynamic r = await _c.post('/api/auth/forgot-password', body: <String, dynamic>{'email': email}, auth: false);
    return r is Map ? (asString(r['message']) ?? 'Demande envoyée.') : 'Demande envoyée.';
  }

  Future<String> resetPassword(String token, String newPassword) async {
    final dynamic r = await _c.post(
      '/api/auth/reset-password',
      body: <String, dynamic>{'token': token, 'newPassword': newPassword},
      auth: false,
    );
    return r is Map ? (asString(r['message']) ?? 'Mot de passe mis à jour.') : 'Mot de passe mis à jour.';
  }

  Future<void> changePassword(String current, String next) async {
    await _c.patch('/api/account/password', body: <String, dynamic>{'currentPassword': current, 'newPassword': next});
  }

  // ------------------------------------------------------------ Effectif

  Future<List<Player>> players() async => asList(await _c.get('/api/players')).map(Player.fromJson).toList();

  Future<Player> player(int id) async => Player.fromJson((await _c.get('/api/players/$id') as Map).cast<String, dynamic>());

  Future<Player> createPlayer({required String fullName, required String email, required String password, String? poste}) async {
    final dynamic r = await _c.post('/api/players', body: <String, dynamic>{
      'fullName': fullName,
      'email': email,
      'password': password,
      'poste': (poste ?? '').trim().isEmpty ? null : poste!.trim(),
    });
    return Player.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<void> deletePlayer(int id) async => _c.delete('/api/players/$id');

  Future<List<PlayerAlert>> alerts(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/alerts')).map(PlayerAlert.fromJson).toList();

  // ------------------------------------------------------------ Exercices

  Future<List<Exercise>> exercisesForPlayer(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/exercises')).map(Exercise.fromJson).toList();

  Future<Exercise> assignExercise(int playerId, ExerciseAssignment a) async {
    final dynamic r = await _c.post('/api/players/$playerId/exercises', body: a.toJson());
    return Exercise.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<Exercise> updateExercise(int exerciseId, ExerciseAssignment a) async {
    final dynamic r = await _c.put('/api/exercises/$exerciseId', body: a.toJson());
    return Exercise.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<void> deleteExercise(int exerciseId) async => _c.delete('/api/exercises/$exerciseId');

  Future<void> deleteAtelier(int sessionId, int? blockIndex) async {
    await _c.delete('/api/exercises/atelier', query: <String, String>{
      'sessionId': '$sessionId',
      if (blockIndex != null) 'blockIndex': '$blockIndex',
    });
  }

  Future<void> reorderExercises(List<int> orderedIds) async {
    await _c.patch('/api/exercises/reorder', body: <String, dynamic>{'orderedExerciseIds': orderedIds});
  }

  /// Côté joueur : lève une ApiException 428 si le bien-être du jour n'est pas rempli.
  Future<List<Exercise>> myExercises() async => asList(await _c.get('/api/exercises/mine')).map(Exercise.fromJson).toList();

  Future<Exercise> toggleExercise(int exerciseId) async {
    final dynamic r = await _c.patch('/api/exercises/$exerciseId/complete', body: <String, dynamic>{});
    return Exercise.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<Exercise> submitExerciseRpe(int exerciseId, {required int rpe, String? loadFeedback, String? loadComment}) async {
    final dynamic r = await _c.patch('/api/exercises/$exerciseId/rpe', body: <String, dynamic>{
      'rpe': rpe,
      'loadFeedback': loadFeedback,
      'loadComment': loadComment,
    });
    return Exercise.fromJson((r as Map).cast<String, dynamic>());
  }

  // ------------------------------------------------------------ Séances

  Future<List<TrainingSession>> sessionsToday() async =>
      asList(await _c.get('/api/sessions/mine/today')).map(TrainingSession.fromJson).toList();

  Future<List<TrainingSession>> mySessions() async => asList(await _c.get('/api/sessions/mine')).map(TrainingSession.fromJson).toList();

  Future<TrainingSession> submitSessionRpe(int sessionId, {required int rpe, int? durationMinutes, String? comment}) async {
    final dynamic r = await _c.post('/api/sessions/$sessionId/rpe', body: <String, dynamic>{
      'rpe': rpe,
      'durationMinutes': durationMinutes,
      'comment': comment,
    });
    return TrainingSession.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<TrainingSession> updateSessionRpe(int sessionId, {required int rpe, int? durationMinutes, String? comment}) async {
    final dynamic r = await _c.put('/api/sessions/$sessionId/rpe', body: <String, dynamic>{
      'rpe': rpe,
      'durationMinutes': durationMinutes,
      'comment': comment,
    });
    return TrainingSession.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<List<TrainingSession>> sessionsForPlayer(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/sessions')).map(TrainingSession.fromJson).toList();

  Future<TrainingSession> updateWarmup(int sessionId, {String? videoUrl, int? durationMinutes}) async {
    final dynamic r = await _c.patch('/api/sessions/$sessionId/warmup', body: <String, dynamic>{
      'warmupVideoUrl': videoUrl,
      'warmupDurationMinutes': durationMinutes,
    });
    return TrainingSession.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<AcwrSummary> acwr(int playerId) async =>
      AcwrSummary.fromJson((await _c.get('/api/players/$playerId/acwr') as Map).cast<String, dynamic>());

  Future<List<AcwrPoint>> acwrHistory(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/acwr/history')).map(AcwrPoint.fromJson).toList();

  // ------------------------------------------------------------ Bien-être

  Future<({bool submitted, WellnessEntry? today})> wellnessToday() async {
    final dynamic r = await _c.get('/api/wellness/today');
    final Map<String, dynamic> m = (r as Map).cast<String, dynamic>();
    final dynamic today = m['today'];
    return (
      submitted: asBool(m['submittedToday']),
      today: today is Map ? WellnessEntry.fromJson(today.cast<String, dynamic>()) : null,
    );
  }

  Future<WellnessEntry> submitWellness(Map<String, int> answers, String? painLocation) async {
    final dynamic r = await _c.post('/api/wellness', body: <String, dynamic>{
      ...answers,
      'painLocation': (painLocation ?? '').trim().isEmpty ? null : painLocation!.trim(),
    });
    return WellnessEntry.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<List<WellnessEntry>> wellnessForPlayer(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/wellness')).map(WellnessEntry.fromJson).toList();

  // ------------------------------------------------------------ Fiche (1RM)

  Future<List<FicheEntry>> myFiche() async => asList(await _c.get('/api/fiche/mine')).map(FicheEntry.fromJson).toList();

  Future<List<FicheEntry>> ficheForPlayer(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/fiche')).map(FicheEntry.fromJson).toList();

  Future<FicheEntry> addFicheEntry(int playerId, {required String exerciseName, required double weight, required int reps}) async {
    final dynamic r = await _c.post('/api/players/$playerId/fiche', body: <String, dynamic>{
      'exerciseName': exerciseName.trim(),
      'weight': weight,
      'reps': reps,
    });
    return FicheEntry.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<FicheEntry> updateFicheEntry(int entryId, {required double weight, required int reps}) async {
    final dynamic r = await _c.put('/api/fiche/$entryId', body: <String, dynamic>{'weight': weight, 'reps': reps});
    return FicheEntry.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<List<TrendPoint>> ficheHistory(int playerId, String exerciseName) async =>
      asList(await _c.get('/api/players/$playerId/fiche/history', query: <String, String>{'exerciseName': exerciseName}))
          .map(TrendPoint.fromJson)
          .toList();

  // ------------------------------------------------------------ Objectifs & blessures

  Future<List<Goal>> myGoals() async => asList(await _c.get('/api/goals/mine')).map(Goal.fromJson).toList();

  Future<List<Goal>> goalsForPlayer(int playerId) async => asList(await _c.get('/api/players/$playerId/goals')).map(Goal.fromJson).toList();

  Future<Goal> createGoal(int playerId, {required String exerciseName, required double target, String? targetDate}) async {
    final dynamic r = await _c.post('/api/players/$playerId/goals', body: <String, dynamic>{
      'exerciseName': exerciseName.trim(),
      'targetOneRepMax': target,
      'targetDate': targetDate,
    });
    return Goal.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<void> deleteGoal(int goalId) async => _c.delete('/api/goals/$goalId');

  Future<List<Injury>> injuriesForPlayer(int playerId) async =>
      asList(await _c.get('/api/players/$playerId/injuries')).map(Injury.fromJson).toList();

  Future<Injury> createInjury(int playerId, {required String title, String? description, String? startDate}) async {
    final dynamic r = await _c.post('/api/players/$playerId/injuries', body: <String, dynamic>{
      'title': title.trim(),
      'description': (description ?? '').trim().isEmpty ? null : description!.trim(),
      'startDate': startDate,
    });
    return Injury.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<Injury> markInjuryHealed(int injuryId, String endDate) async {
    final dynamic r = await _c.patch('/api/injuries/$injuryId', body: <String, dynamic>{'status': 'RETABLI', 'endDate': endDate});
    return Injury.fromJson((r as Map).cast<String, dynamic>());
  }

  // ------------------------------------------------------------ Programmes

  Future<List<Program>> programs() async => asList(await _c.get('/api/programs')).map(Program.fromJson).toList();

  Future<Program> saveProgram(Program p) async {
    final dynamic r = p.id == null ? await _c.post('/api/programs', body: p.toJson()) : await _c.put('/api/programs/${p.id}', body: p.toJson());
    return Program.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<void> deleteProgram(int id) async => _c.delete('/api/programs/$id');

  Future<AssignResult> assignProgram(int programId, List<int> playerIds) async {
    final dynamic r = await _c.post('/api/programs/$programId/assign', body: <String, dynamic>{'playerIds': playerIds});
    return AssignResult.fromJson((r as Map).cast<String, dynamic>());
  }

  Future<AssignResult> resendProgram(int programId) async {
    final dynamic r = await _c.post('/api/programs/$programId/resend', body: <String, dynamic>{});
    return AssignResult.fromJson((r as Map).cast<String, dynamic>());
  }

  // ------------------------------------------------------------ Notifications

  Future<List<AppNotification>> notifications() async =>
      asList(await _c.get('/api/notifications')).map(AppNotification.fromJson).toList();

  Future<int> unreadCount() async {
    final dynamic r = await _c.get('/api/notifications/unread-count');
    return r is Map ? (asInt(r['count']) ?? 0) : 0;
  }

  Future<void> markNotificationRead(int id) async => _c.patch('/api/notifications/$id/read', body: <String, dynamic>{});
}
