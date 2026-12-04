import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_exception.dart';
import '../core/utils/format.dart';
import '../data/models/enums.dart';
import '../data/models/exercise.dart';
import '../data/models/health.dart';
import '../data/repositories/charge_api.dart';

/// Un atelier (bloc) de la séance : les exercices enchaînés avant de récupérer.
class BlockGroup {
  BlockGroup({required this.key, required this.items});

  final int key;
  final List<Exercise> items;

  String get label => key == 0 ? 'Exercices' : 'Atelier $key';

  BlockMethod get method => items.isEmpty ? BlockMethod.circuit : items.first.blockMethod;

  int get doneCount => items.where((Exercise e) => e.done).length;

  bool get isComplete => items.isNotEmpty && doneCount == items.length;

  /// Temps de récupération (s) à prendre une fois tout l'atelier terminé.
  /// On prend la première valeur renseignée : le coach peut ne l'avoir saisie que sur un exercice.
  int? get recoverySeconds {
    for (final Exercise e in items) {
      final int? s = e.blockRecoveryTimeSeconds;
      if (s != null && s > 0) return s;
    }
    return null;
  }
}

/// Une séance du jour et ses exercices.
class SessionGroup {
  SessionGroup({required this.session, required this.warmup, required this.main});

  final TrainingSession session;
  final List<Exercise> warmup;
  final List<Exercise> main;

  List<Exercise> get all => <Exercise>[...warmup, ...main];
  int get doneCount => all.where((Exercise e) => e.done).length;
  int get total => all.length;
  double get progress => total == 0 ? 0 : doneCount / total;
  bool get mainDone => main.isNotEmpty && main.every((Exercise e) => e.done);
}

/// Minuteur de récupération (basé sur une heure de fin : survit aux mises en veille).
class RestTimer {
  RestTimer({required this.key, required this.label, required this.endsAt, required this.totalSeconds, this.gateKey});

  final String key;
  final String label;
  final DateTime endsAt;
  final int totalSeconds;

  /// Clé de verrou levée une fois le minuteur écoulé.
  final String? gateKey;

  int get remainingSeconds {
    final int ms = endsAt.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  double get progress => totalSeconds == 0 ? 1 : 1 - (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
}

enum SessionStage { noSession, picker, inProgress, awaitingRpe, completed }

class PlayerSessionController extends ChangeNotifier {
  PlayerSessionController(this._api);

  final ChargeApi _api;

  /// Message à afficher à l'utilisateur (branché sur le SnackBar par l'écran).
  void Function(String message)? onMessage;

  // ---- État chargé depuis l'API ----
  bool checked = false;
  bool wellnessDone = false;
  bool loadingData = false;
  String? loadError;

  List<Exercise> exercises = <Exercise>[];
  List<FicheEntry> fiche = <FicheEntry>[];
  List<Goal> goals = <Goal>[];
  List<TrainingSession> sessions = <TrainingSession>[];

  // ---- État de navigation / de séance ----
  int? _selectedSessionId;
  final Set<int> _validatedSessionIds = <int>{};
  List<int>? _atelierSequence;
  final Set<String> _clearedKeys = <String>{};
  RestTimer? restTimer;

  /// Incrémenté à chaque tick du minuteur : permet de ne redessiner que le décompte, pas tout l'écran.
  final ValueNotifier<int> tick = ValueNotifier<int>(0);

  Timer? _ticker;
  Timer? _polling;
  int? _restoredFor;
  bool _disposed = false;
  bool _active = false;

  // ------------------------------------------------------------ Cycle de vie

  Future<void> start() async {
    _active = true;
    checked = false;
    loadError = null;
    _safeNotify();
    try {
      final ({bool submitted, WellnessEntry? today}) status = await _api.wellnessToday();
      wellnessDone = status.submitted;
      checked = true;
      if (wellnessDone) {
        await loadData(silent: true);
      }
      _startPolling();
    } on ApiException catch (e) {
      checked = true;
      loadError = e.friendly;
    }
    _safeNotify();
  }

  /// Arrête les minuteurs et remet l'état à zéro, sans notifier (appelé au démontage de l'écran).
  void stop() {
    _active = false;
    _ticker?.cancel();
    _polling?.cancel();
    _ticker = null;
    _polling = null;
    checked = false;
    wellnessDone = false;
    loadingData = false;
    loadError = null;
    exercises = <Exercise>[];
    fiche = <FicheEntry>[];
    goals = <Goal>[];
    sessions = <TrainingSession>[];
    _selectedSessionId = null;
    _validatedSessionIds.clear();
    _atelierSequence = null;
    _clearedKeys.clear();
    restTimer = null;
    _restoredFor = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _polling?.cancel();
    tick.dispose();
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------ Chargement

  Future<void> loadData({bool silent = false}) async {
    if (!silent) {
      loadingData = true;
      _safeNotify();
    }
    try {
      final List<dynamic> r = await Future.wait<dynamic>(<Future<dynamic>>[
        _api.myExercises(),
        _api.myFiche(),
        _api.myGoals(),
        _api.sessionsToday(),
      ]);
      if (!_active) return;
      exercises = r[0] as List<Exercise>;
      fiche = r[1] as List<FicheEntry>;
      goals = r[2] as List<Goal>;
      sessions = r[3] as List<TrainingSession>;
      loadError = null;
      await _restoreForActiveSession();
    } on ApiException catch (e) {
      if (e.statusCode == 428) {
        // Le bien-être du jour n'est pas rempli (ou a été réinitialisé) : on repasse par le questionnaire.
        wellnessDone = false;
      } else {
        loadError = e.friendly;
      }
    }
    loadingData = false;
    _safeNotify();
  }

  /// Rafraîchissement manuel (tirer pour actualiser).
  Future<void> refresh() async {
    try {
      final ({bool submitted, WellnessEntry? today}) status = await _api.wellnessToday();
      wellnessDone = status.submitted;
    } on ApiException catch (e) {
      loadError = e.friendly;
      _safeNotify();
      return;
    }
    if (wellnessDone) {
      await loadData(silent: true);
    } else {
      _safeNotify();
    }
  }

  /// Détecte une nouvelle séance envoyée par le préparateur pendant que l'app est ouverte.
  void _startPolling() {
    _polling?.cancel();
    _polling = Timer.periodic(const Duration(seconds: 45), (_) async {
      if (!_active || !wellnessDone) return;
      final int before = sessions.length;
      try {
        final List<dynamic> r = await Future.wait<dynamic>(<Future<dynamic>>[_api.myExercises(), _api.sessionsToday()]);
        if (!_active) return;
        exercises = r[0] as List<Exercise>;
        sessions = r[1] as List<TrainingSession>;
        if (sessions.length > before) {
          onMessage?.call('Nouveaux exercices reçus de ton préparateur 📋');
        }
        _safeNotify();
      } catch (_) {
        // Pas grave : on réessaiera au prochain passage.
      }
    });
  }

  Future<String?> submitWellness(Map<String, int> answers, String? pain) async {
    try {
      await _api.submitWellness(answers, pain);
      wellnessDone = true;
      _safeNotify();
      await loadData();
      return null;
    } on ApiException catch (e) {
      return e.friendly;
    }
  }

  // ------------------------------------------------------------ Séances du jour

  List<SessionGroup> get sessionGroups {
    final Map<int, List<Exercise>> bySession = <int, List<Exercise>>{};
    for (final Exercise e in exercises) {
      final int? sid = e.sessionId;
      if (sid == null) continue;
      bySession.putIfAbsent(sid, () => <Exercise>[]).add(e);
    }
    final List<TrainingSession> ordered = sessions.where((TrainingSession s) => bySession.containsKey(s.id)).toList()
      ..sort((TrainingSession a, TrainingSession b) => a.sessionNumber.compareTo(b.sessionNumber));
    return ordered.map((TrainingSession s) {
      final List<Exercise> items = bySession[s.id]!;
      final List<Exercise> warmup = items.where((Exercise e) => e.isWarmup).toList()..sort(_byOrder);
      final List<Exercise> main = items.where((Exercise e) => !e.isWarmup).toList()..sort(_byOrder);
      return SessionGroup(session: s, warmup: warmup, main: main);
    }).toList();
  }

  static int _byOrder(Exercise a, Exercise b) {
    final int oa = a.orderIndex ?? 1 << 30;
    final int ob = b.orderIndex ?? 1 << 30;
    if (oa != ob) return oa.compareTo(ob);
    return a.id.compareTo(b.id);
  }

  SessionGroup? get activeSession {
    final List<SessionGroup> groups = sessionGroups;
    if (groups.isEmpty) return null;
    if (groups.length == 1) return groups.first;
    final int? id = _selectedSessionId;
    if (id == null) return null;
    for (final SessionGroup g in groups) {
      if (g.session.id == id) return g;
    }
    return null;
  }

  SessionStage get stage {
    final List<SessionGroup> groups = sessionGroups;
    if (groups.isEmpty) return SessionStage.noSession;
    final SessionGroup? g = activeSession;
    if (g == null) return SessionStage.picker;
    if (g.session.isCompleted) return SessionStage.completed;
    if (_validatedSessionIds.contains(g.session.id)) return SessionStage.awaitingRpe;
    return SessionStage.inProgress;
  }

  void openSession(int sessionId) {
    _selectedSessionId = sessionId;
    _restoredFor = null;
    _restoreForActiveSession();
    _safeNotify();
  }

  void closeSession() {
    _selectedSessionId = null;
    _safeNotify();
  }

  // ------------------------------------------------------------ Ateliers & verrouillage

  List<BlockGroup> get blocks {
    final SessionGroup? g = activeSession;
    if (g == null) return <BlockGroup>[];
    final Map<int, List<Exercise>> by = <int, List<Exercise>>{};
    for (final Exercise e in g.main) {
      by.putIfAbsent(e.blockIndex ?? 0, () => <Exercise>[]).add(e);
    }
    final List<int> keys = by.keys.toList()..sort();
    return keys.map((int k) => BlockGroup(key: k, items: by[k]!)).toList();
  }

  /// Ordre de parcours : le joueur choisit librement son premier atelier, la suite s'enchaîne en boucle.
  List<BlockGroup> get orderedBlocks {
    final List<BlockGroup> all = blocks;
    final List<int>? seq = _atelierSequence;
    if (seq == null) return all;
    final Map<int, BlockGroup> byKey = <int, BlockGroup>{for (final BlockGroup b in all) b.key: b};
    return seq.map((int k) => byKey[k]).whereType<BlockGroup>().toList();
  }

  BlockGroup? blockByKey(int key) {
    for (final BlockGroup b in blocks) {
      if (b.key == key) return b;
    }
    return null;
  }

  bool get sequenceChosen => _atelierSequence != null;

  /// Fixe l'ordre de parcours à la première ouverture d'un atelier. Renvoie false si l'atelier est verrouillé.
  bool openBlock(int key) {
    final BlockGroup? group = blockByKey(key);
    if (group == null) return false;
    if (_atelierSequence == null) {
      final List<int> keys = blocks.map((BlockGroup b) => b.key).toList();
      final int start = keys.indexOf(key);
      final List<int> sequence = start >= 0 ? <int>[...keys.sublist(start), ...keys.sublist(0, start)] : keys;
      _atelierSequence = sequence;
      _persistSequence(sequence);
    }
    if (!isBlockUnlocked(group)) {
      _safeNotify();
      return false;
    }
    _safeNotify();
    return true;
  }

  bool isBlockUnlocked(BlockGroup group) {
    if (_atelierSequence == null) return true;
    final List<BlockGroup> all = orderedBlocks;
    final int idx = all.indexWhere((BlockGroup b) => b.key == group.key);
    if (idx <= 0) return true;
    final BlockGroup prev = all[idx - 1];
    if (!prev.isComplete) return false;
    if (prev.recoverySeconds == null) return true;
    return _clearedKeys.contains('${prev.key}');
  }

  /// Raison pour laquelle un atelier est verrouillé (affichée au joueur).
  String lockReason(BlockGroup group) {
    final List<BlockGroup> all = orderedBlocks;
    final int idx = all.indexWhere((BlockGroup b) => b.key == group.key);
    if (idx <= 0) return '';
    final BlockGroup prev = all[idx - 1];
    if (!prev.isComplete) return 'Termine d’abord « ${prev.label} »';
    return 'Récupération en cours après « ${prev.label} »';
  }

  BlockGroup? nextBlock(BlockGroup group) {
    final List<BlockGroup> all = orderedBlocks;
    final int idx = all.indexWhere((BlockGroup b) => b.key == group.key);
    if (idx < 0 || idx >= all.length - 1) return null;
    return all[idx + 1];
  }

  /// En mode circuit / simple / cluster, un exercice n'est accessible que si le précédent est fait et sa récupération écoulée.
  bool isExerciseUnlocked(BlockGroup group, Exercise ex) {
    if (group.method.usesBlockRecovery) return true;
    final int idx = group.items.indexWhere((Exercise i) => i.id == ex.id);
    if (idx <= 0) return true;
    final Exercise prev = group.items[idx - 1];
    if (!prev.done) return false;
    final int? rec = prev.recoveryTimeSeconds;
    if (rec == null || rec <= 0) return true;
    return _clearedKeys.contains('ex-${prev.id}');
  }

  bool isRestingFor(String key) => restTimer?.key == key;

  // ------------------------------------------------------------ Cocher un exercice

  /// Coche / décoche un exercice. Renvoie l'exercice mis à jour (null en cas d'erreur).
  Future<Exercise?> toggle(Exercise ex) async {
    try {
      final Exercise updated = await _api.toggleExercise(ex.id);
      exercises = exercises.map((Exercise e) => e.id == updated.id ? updated : e).toList();
      if (updated.done) {
        HapticFeedback.mediumImpact();
        _handleBlockCompletion(updated);
        _handleExerciseRecovery(updated);
      }
      _safeNotify();
      return updated;
    } on ApiException catch (e) {
      onMessage?.call(e.friendly);
      return null;
    }
  }

  void _handleBlockCompletion(Exercise ex) {
    BlockGroup? group;
    for (final BlockGroup b in blocks) {
      if (b.items.any((Exercise i) => i.id == ex.id)) group = b;
    }
    if (group == null || !group.isComplete) return;
    if (_clearedKeys.contains('${group.key}')) return;
    final int? recovery = group.recoverySeconds;
    final bool hasNext = nextBlock(group) != null;
    if (recovery == null || !hasNext) {
      _markCleared('${group.key}');
      return;
    }
    startRest(key: 'atelier-${group.key}', label: group.label, seconds: recovery, gateKey: '${group.key}');
  }

  void _handleExerciseRecovery(Exercise ex) {
    BlockGroup? group;
    for (final BlockGroup b in blocks) {
      if (b.items.any((Exercise i) => i.id == ex.id)) group = b;
    }
    if (group == null || group.method.usesBlockRecovery) return;
    if (_clearedKeys.contains('ex-${ex.id}')) return;
    final int idx = group.items.indexWhere((Exercise i) => i.id == ex.id);
    final bool isLast = idx == group.items.length - 1;
    final int? rec = ex.recoveryTimeSeconds;
    if (rec == null || rec <= 0 || isLast) {
      _markCleared('ex-${ex.id}');
      return;
    }
    startRest(key: 'ex-${ex.id}', label: ex.title, seconds: rec, gateKey: 'ex-${ex.id}');
  }

  Future<String?> submitExerciseRpe(Exercise ex, {required int rpe, LoadFeedback? feedback, String? comment}) async {
    try {
      final Exercise updated = await _api.submitExerciseRpe(
        ex.id,
        rpe: rpe,
        loadFeedback: feedback?.api,
        loadComment: (comment ?? '').trim().isEmpty ? null : comment!.trim(),
      );
      exercises = exercises.map((Exercise e) => e.id == updated.id ? updated : e).toList();
      _safeNotify();
      return null;
    } on ApiException catch (e) {
      return e.friendly;
    }
  }

  // ------------------------------------------------------------ Minuteur de récupération

  void startRest({required String key, required String label, required int seconds, String? gateKey}) {
    final RestTimer t = RestTimer(
      key: key,
      label: label,
      endsAt: DateTime.now().add(Duration(seconds: seconds)),
      totalSeconds: seconds,
      gateKey: gateKey,
    );
    restTimer = t;
    _persistTimer(t);
    _ensureTicker();
    _safeNotify();
  }

  void _ensureTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final RestTimer? t = restTimer;
      if (t == null) {
        _ticker?.cancel();
        _ticker = null;
        return;
      }
      if (t.remainingSeconds <= 0) {
        _finishRest(t);
      } else {
        tick.value++;
      }
    });
  }

  void _finishRest(RestTimer t) {
    _ticker?.cancel();
    _ticker = null;
    restTimer = null;
    _clearPersistedTimer();
    final String? gate = t.gateKey;
    if (gate != null) _markCleared(gate);
    HapticFeedback.heavyImpact();
    onMessage?.call('Récupération terminée — c’est reparti 💪');
    _safeNotify();
  }

  void _clearRest() {
    _ticker?.cancel();
    _ticker = null;
    restTimer = null;
    _clearPersistedTimer();
  }

  void _markCleared(String key) {
    _clearedKeys.add(key);
    _persistCleared();
  }

  // ------------------------------------------------------------ Fin de séance & RPE

  /// Le joueur valide sa séance (tous les exercices principaux sont faits) : on passe au ressenti.
  void finishSession() {
    final SessionGroup? g = activeSession;
    if (g == null || !g.mainDone) return;
    _clearRest();
    _validatedSessionIds.add(g.session.id);
    _safeNotify();
  }

  /// Revenir aux ateliers si le joueur a validé trop vite, tant que le ressenti n'est pas envoyé.
  void cancelFinish() {
    final SessionGroup? g = activeSession;
    if (g == null) return;
    _validatedSessionIds.remove(g.session.id);
    _safeNotify();
  }

  Future<String?> submitSessionRpe({required int rpe, int? duration, String? comment, required bool isEdit}) async {
    final SessionGroup? g = activeSession;
    if (g == null) return 'Aucune séance sélectionnée.';
    try {
      final TrainingSession updated = isEdit
          ? await _api.updateSessionRpe(g.session.id, rpe: rpe, durationMinutes: duration, comment: comment)
          : await _api.submitSessionRpe(g.session.id, rpe: rpe, durationMinutes: duration, comment: comment);
      sessions = sessions.map((TrainingSession s) => s.id == updated.id ? updated : s).toList();
      if (!isEdit) _clearPersistedSession(g.session.id);
      _safeNotify();
      return null;
    } on ApiException catch (e) {
      return e.friendly;
    }
  }

  // ------------------------------------------------------------ Charges suggérées

  /// Charge suggérée : %RM × 1RM de l'exercice de référence (nom exact), sinon la charge fixe du coach.
  double? suggestedWeight(Exercise ex) {
    final int? pct = ex.percentRm;
    final String? ref = ex.referenceExerciseName;
    if (pct != null && pct > 0 && ref != null) {
      final String target = ref.trim().toLowerCase();
      for (final FicheEntry f in fiche) {
        if (f.exerciseName.trim().toLowerCase() == target) {
          final double raw = f.oneRepMax * pct / 100;
          return (raw / 2.5).round() * 2.5;
        }
      }
    }
    return ex.loadKg;
  }

  // ------------------------------------------------------------ Persistance locale

  String _k(int sessionId, String suffix) => 'charge:session:$sessionId:$suffix';

  Future<void> _persistSequence(List<int> sequence) async {
    final int? id = activeSession?.session.id;
    if (id == null) return;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_k(id, 'sequence'), jsonEncode(sequence));
    } catch (_) {}
  }

  Future<void> _persistCleared() async {
    final int? id = activeSession?.session.id;
    if (id == null) return;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_k(id, 'cleared'), jsonEncode(_clearedKeys.toList()));
    } catch (_) {}
  }

  Future<void> _persistTimer(RestTimer t) async {
    final int? id = activeSession?.session.id;
    if (id == null) return;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(
        _k(id, 'timer'),
        jsonEncode(<String, dynamic>{
          'key': t.key,
          'label': t.label,
          'endsAt': t.endsAt.millisecondsSinceEpoch,
          'total': t.totalSeconds,
          'gate': t.gateKey,
        }),
      );
    } catch (_) {}
  }

  Future<void> _clearPersistedTimer() async {
    final int? id = activeSession?.session.id;
    if (id == null) return;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.remove(_k(id, 'timer'));
    } catch (_) {}
  }

  Future<void> _clearPersistedSession(int sessionId) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.remove(_k(sessionId, 'sequence'));
      await p.remove(_k(sessionId, 'cleared'));
      await p.remove(_k(sessionId, 'timer'));
    } catch (_) {}
  }

  /// Restaure l'ordre choisi, les verrous levés et un minuteur en cours (après fermeture de l'app).
  Future<void> _restoreForActiveSession() async {
    final int? id = activeSession?.session.id;
    if (id == null || _restoredFor == id) return;
    _restoredFor = id;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();

      final String? seqRaw = p.getString(_k(id, 'sequence'));
      if (seqRaw != null) {
        _atelierSequence = (jsonDecode(seqRaw) as List<dynamic>).map((dynamic v) => (v as num).toInt()).toList();
      }

      final String? clearedRaw = p.getString(_k(id, 'cleared'));
      if (clearedRaw != null) {
        _clearedKeys
          ..clear()
          ..addAll((jsonDecode(clearedRaw) as List<dynamic>).map((dynamic v) => '$v'));
      }

      final String? timerRaw = p.getString(_k(id, 'timer'));
      if (timerRaw != null) {
        final Map<String, dynamic> t = (jsonDecode(timerRaw) as Map<String, dynamic>);
        final DateTime endsAt = DateTime.fromMillisecondsSinceEpoch((t['endsAt'] as num).toInt());
        final String? gate = t['gate'] as String?;
        if (endsAt.isAfter(DateTime.now())) {
          restTimer = RestTimer(
            key: t['key'] as String,
            label: t['label'] as String,
            endsAt: endsAt,
            totalSeconds: (t['total'] as num).toInt(),
            gateKey: gate,
          );
          _ensureTicker();
        } else {
          if (gate != null) _markCleared(gate);
          await p.remove(_k(id, 'timer'));
        }
      }
    } catch (_) {
      // Données locales corrompues : on repart simplement sans état restauré.
    }
    _safeNotify();
  }

  // ------------------------------------------------------------ Libellé d'en-tête

  String get todayLabel => Fmt.dayLong(DateTime.now());
}
