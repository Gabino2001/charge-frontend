import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/pdf_export.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/exercise.dart';
import '../../../data/models/health.dart';
import '../../../data/models/player.dart';
import '../../../data/repositories/charge_api.dart';
import '../../../state/toast.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';
import '../../widgets/fiche_widgets.dart';
import '../../widgets/scales.dart';
import '../../widgets/trend_chart.dart';
import 'exercise_spec_sheet.dart';
import 'player_detail_sheets.dart';

/// Dossier d'un joueur : suivi (bien-être, charge, blessures, objectifs), fiche 1RM et séances.
class PlayerDetailScreen extends StatefulWidget {
  const PlayerDetailScreen({super.key, required this.playerId});

  final int playerId;

  @override
  State<PlayerDetailScreen> createState() => _PlayerDetailScreenState();
}

class _PlayerDetailScreenState extends State<PlayerDetailScreen> {
  late final ChargeApi _api = context.read<ChargeApi>();

  Player? _player;
  List<Exercise> _exercises = <Exercise>[];
  List<FicheEntry> _fiche = <FicheEntry>[];
  List<WellnessEntry> _wellness = <WellnessEntry>[];
  List<TrainingSession> _sessions = <TrainingSession>[];
  List<PlayerAlert> _alerts = <PlayerAlert>[];
  List<Injury> _injuries = <Injury>[];
  List<Goal> _goals = <Goal>[];
  AcwrSummary? _acwr;
  List<AcwrPoint> _acwrHistory = <AcwrPoint>[];
  List<TrendPoint> _oneRmTrend = <TrendPoint>[];
  String? _selectedFiche;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<T> _safe<T>(Future<T> f, T fallback) async {
    try {
      return await f;
    } on ApiException {
      return fallback;
    }
  }

  Future<void> _loadAll() async {
    final int id = widget.playerId;
    try {
      final Player player = await _api.player(id);
      final List<dynamic> r = await Future.wait<dynamic>(<Future<dynamic>>[
        _safe<List<Exercise>>(_api.exercisesForPlayer(id), <Exercise>[]),
        _safe<List<FicheEntry>>(_api.ficheForPlayer(id), <FicheEntry>[]),
        _safe<List<WellnessEntry>>(_api.wellnessForPlayer(id), <WellnessEntry>[]),
        _safe<List<TrainingSession>>(_api.sessionsForPlayer(id), <TrainingSession>[]),
        _safe<List<PlayerAlert>>(_api.alerts(id), <PlayerAlert>[]),
        _safe<List<Injury>>(_api.injuriesForPlayer(id), <Injury>[]),
        _safe<List<Goal>>(_api.goalsForPlayer(id), <Goal>[]),
        _safe<AcwrSummary?>(_api.acwr(id), null),
        _safe<List<AcwrPoint>>(_api.acwrHistory(id), <AcwrPoint>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _player = player;
        _exercises = r[0] as List<Exercise>;
        _fiche = r[1] as List<FicheEntry>;
        _wellness = r[2] as List<WellnessEntry>;
        _sessions = r[3] as List<TrainingSession>;
        _alerts = r[4] as List<PlayerAlert>;
        _injuries = r[5] as List<Injury>;
        _goals = r[6] as List<Goal>;
        _acwr = r[7] as AcwrSummary?;
        _acwrHistory = r[8] as List<AcwrPoint>;
        _error = null;
        _loading = false;
      });
      if (_selectedFiche == null && _fiche.isNotEmpty) {
        _selectFiche(_fiche.first.exerciseName);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.friendly;
          _loading = false;
        });
      }
    }
  }

  Future<void> _selectFiche(String name) async {
    setState(() => _selectedFiche = name);
    final List<TrendPoint> pts = await _safe<List<TrendPoint>>(_api.ficheHistory(widget.playerId, name), <TrendPoint>[]);
    if (mounted && _selectedFiche == name) setState(() => _oneRmTrend = pts);
  }

  Future<void> _reloadExercises() async {
    final List<Exercise> ex = await _safe<List<Exercise>>(_api.exercisesForPlayer(widget.playerId), <Exercise>[]);
    final List<TrainingSession> ss = await _safe<List<TrainingSession>>(_api.sessionsForPlayer(widget.playerId), <TrainingSession>[]);
    if (mounted) {
      setState(() {
        _exercises = ex;
        _sessions = ss;
      });
    }
  }

  List<String> get _ficheNames => _fiche.map((FicheEntry f) => f.exerciseName).toList();

  // ------------------------------------------------------------ Actions

  Future<void> _assignExercise() async {
    final ExerciseSpec? spec = await showExerciseSpecSheet(context, referenceNames: _ficheNames, title: 'Nouvel exercice');
    if (spec == null || !mounted) return;
    final ExercisePlacement? place = await showPlacementSheet(context);
    if (place == null) return;
    try {
      await _api.assignExercise(
        widget.playerId,
        ExerciseAssignment(spec: spec, scheduledFor: place.date, blockMethod: place.method, blockIndex: place.blockIndex, blockRecoveryTimeSeconds: place.blockRecovery),
      );
      AppToast.show('Exercice envoyé');
      _reloadExercises();
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _editExercise(Exercise ex) async {
    final ExerciseSpec? spec = await showExerciseSpecSheet(context, initial: ExerciseSpec.fromExercise(ex), referenceNames: _ficheNames, title: 'Modifier l’exercice');
    if (spec == null || !mounted) return;
    final ExercisePlacement? place = await showPlacementSheet(
      context,
      initial: ExercisePlacement(date: ex.scheduledFor.isEmpty ? Fmt.today() : ex.scheduledFor, method: ex.blockMethod, blockIndex: ex.blockIndex, blockRecovery: ex.blockRecoveryTimeSeconds),
    );
    if (place == null) return;
    try {
      await _api.updateExercise(
        ex.id,
        ExerciseAssignment(spec: spec, scheduledFor: place.date, blockMethod: place.method, blockIndex: place.blockIndex, blockRecoveryTimeSeconds: place.blockRecovery),
      );
      AppToast.show('Exercice modifié');
      _reloadExercises();
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _deleteExercise(Exercise ex) async {
    final bool ok = await confirmDialog(context, title: 'Supprimer « ${ex.title} » ?', message: 'Le joueur ne le verra plus.', confirmLabel: 'Supprimer', destructive: true);
    if (!ok) return;
    try {
      await _api.deleteExercise(ex.id);
      if (mounted) setState(() => _exercises = _exercises.where((Exercise e) => e.id != ex.id).toList());
      AppToast.show('Exercice supprimé');
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _deleteAtelier(int sessionId, int? blockIndex, String label) async {
    final bool ok = await confirmDialog(context, title: 'Supprimer $label ?', message: 'Tous les exercices de cet atelier seront retirés de la séance du joueur.', confirmLabel: 'Supprimer', destructive: true);
    if (!ok) return;
    try {
      await _api.deleteAtelier(sessionId, blockIndex);
      AppToast.show('Atelier supprimé');
      _reloadExercises();
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _addFicheTest({FicheEntry? editing}) async {
    final bool? ok = await showFicheTestSheet(context, playerId: widget.playerId, editing: editing, knownNames: _ficheNames);
    if (ok == true) {
      AppToast.show(editing == null ? 'Charges calculées' : 'Test corrigé');
      final List<FicheEntry> f = await _safe<List<FicheEntry>>(_api.ficheForPlayer(widget.playerId), <FicheEntry>[]);
      if (!mounted) return;
      setState(() => _fiche = f);
      if (_selectedFiche != null) _selectFiche(_selectedFiche!);
    }
  }

  Future<void> _addInjury() async {
    final bool? ok = await showInjurySheet(context, playerId: widget.playerId);
    if (ok == true) {
      AppToast.show('Blessure enregistrée');
      final List<Injury> i = await _safe<List<Injury>>(_api.injuriesForPlayer(widget.playerId), <Injury>[]);
      if (mounted) setState(() => _injuries = i);
    }
  }

  Future<void> _healInjury(Injury i) async {
    try {
      await _api.markInjuryHealed(i.id, Fmt.today());
      AppToast.show('Joueur marqué rétabli');
      final List<Injury> list = await _safe<List<Injury>>(_api.injuriesForPlayer(widget.playerId), <Injury>[]);
      if (mounted) setState(() => _injuries = list);
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _addGoal() async {
    final bool? ok = await showGoalSheet(context, playerId: widget.playerId, knownNames: _ficheNames);
    if (ok == true) {
      AppToast.show('Objectif fixé');
      final List<Goal> g = await _safe<List<Goal>>(_api.goalsForPlayer(widget.playerId), <Goal>[]);
      if (mounted) setState(() => _goals = g);
    }
  }

  Future<void> _deleteGoal(Goal g) async {
    try {
      await _api.deleteGoal(g.id);
      if (mounted) setState(() => _goals = _goals.where((Goal x) => x.id != g.id).toList());
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _editWarmup(TrainingSession s) async {
    final bool? ok = await showWarmupSheet(context, sessionId: s.id, videoUrl: s.warmupVideoUrl, minutes: s.warmupDurationMinutes);
    if (ok == true) {
      AppToast.show('Échauffement mis à jour');
      _reloadExercises();
    }
  }

  Future<void> _exportPdf() async {
    final Player? p = _player;
    if (p == null) return;
    try {
      await shareReportPdf(player: p, wellness: _wellness, sessions: _sessions, fiche: _fiche, injuries: _injuries, goals: _goals);
    } catch (_) {
      AppToast.error('Impossible de créer le PDF.');
    }
  }

  // ------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(appBar: AppBar(), body: const SkeletonList(count: 5));
    }
    if (_error != null || _player == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorState(message: _error ?? 'Joueur introuvable.', onRetry: () {
          setState(() => _loading = true);
          _loadAll();
        }),
      );
    }
    final Player p = _player!;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(p.fullName.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: <Widget>[IconButton(tooltip: 'Exporter le rapport PDF', icon: const Icon(Icons.picture_as_pdf_outlined), onPressed: _exportPdf)],
          bottom: TabBar(
            indicatorColor: AppColors.red,
            labelColor: AppColors.chalk,
            unselectedLabelColor: AppColors.steel,
            dividerColor: AppColors.border,
            labelStyle: AppText.display(14, letterSpacing: 1),
            unselectedLabelStyle: AppText.display(14, letterSpacing: 1),
            tabs: const <Widget>[Tab(text: 'SUIVI'), Tab(text: 'FICHE'), Tab(text: 'SÉANCES')],
          ),
        ),
        body: TabBarView(children: <Widget>[_trackingTab(p), _ficheTab(), _sessionsTab()]),
      ),
    );
  }

  Widget _scroll(List<Widget> children) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ResponsiveCenter(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: children,
        ),
      ),
    );
  }

  // ---- Onglet Suivi

  Widget _trackingTab(Player p) {
    WellnessEntry? todayEntry;
    for (final WellnessEntry w in _wellness) {
      if (w.entryDate == Fmt.today()) todayEntry = w;
    }
    final WellnessEntry? today = todayEntry;
    final List<WellnessEntry> chrono = _wellness.reversed.toList();
    final List<TrainingSession> rated = _sessions.where((TrainingSession s) => s.rpe != null).toList()..sort((TrainingSession a, TrainingSession b) => a.sessionDate.compareTo(b.sessionDate));

    return _scroll(<Widget>[
      AppCard(
        child: Row(
          children: <Widget>[
            Avatar(p.initials, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(p.fullName, style: AppText.display(20)),
                  if ((p.poste ?? '').isNotEmpty) MutedText(p.poste!),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: <Widget>[
                    AcwrBadge(zone: p.acwrZone, ratio: p.acwrRatio),
                    Tag(p.wellnessSubmittedToday ? 'Check-in fait' : 'Check-in manquant', icon: Icons.favorite_rounded, color: p.wellnessSubmittedToday ? AppColors.greenText : AppColors.yellow),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
      if (_alerts.isNotEmpty) ...<Widget>[
        const SectionHeader('Alertes'),
        for (final PlayerAlert a in _alerts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              accent: a.severity == 'HIGH' ? AppColors.red : AppColors.yellow,
              child: Row(
                children: <Widget>[
                  Icon(a.type == 'DOULEUR' ? Icons.healing_rounded : Icons.battery_alert_rounded, color: a.severity == 'HIGH' ? AppColors.red : AppColors.yellow),
                  const SizedBox(width: 12),
                  Expanded(child: Text(a.message, style: AppText.body(14, height: 1.4))),
                ],
              ),
            ),
          ),
      ],
      const SectionHeader('Charge d’entraînement (ACWR)'),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (_acwr != null)
              Row(
                children: <Widget>[
                  Expanded(child: _Metric(label: 'RATIO', value: Fmt.ratio(_acwr!.ratio), color: AcwrZone.fromApi(_acwr!.zone).color)),
                  Expanded(child: _Metric(label: 'AIGUË 7 J', value: Fmt.ratio(_acwr!.acuteLoad))),
                  Expanded(child: _Metric(label: 'CHRONIQUE 28 J', value: Fmt.ratio(_acwr!.chronicLoad))),
                ],
              ),
            const SizedBox(height: 12),
            TrendChart(
              points: _acwrHistory.where((AcwrPoint a) => a.ratio != null).map((AcwrPoint a) => TrendPoint(a.date, a.ratio!)).toList(),
              color: AppColors.blueText,
              minY: 0,
              maxY: 2.2,
              decimals: 1,
              bands: const <(double, double, Color)>[(0.8, 1.3, AppColors.green), (1.5, 2.2, AppColors.red)],
              emptyLabel: 'Pas assez de séances pour calculer le ratio.',
            ),
            const SizedBox(height: 6),
            const MutedText('Zone verte : 0,8 à 1,3 (charge optimale). Au-delà de 1,5 : risque de blessure élevé.', size: 12),
          ],
        ),
      ),
      const SectionHeader('Bien-être'),
      AppCard(
        child: today == null
            ? const MutedText('Aucun check-in aujourd’hui.')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _WellnessBar(label: 'Humeur', value: today.mood),
                  _WellnessBar(label: 'Sommeil', value: today.sleep),
                  _WellnessBar(label: 'Énergie', value: today.fatigue),
                  _WellnessBar(label: 'Douleurs', value: today.soreness),
                  _WellnessBar(label: 'Détente', value: today.stress),
                  if ((today.painLocation ?? '').isNotEmpty) ...<Widget>[const SizedBox(height: 8), Tag('Douleur : ${today.painLocation}', icon: Icons.healing_rounded, color: AppColors.red)],
                ],
              ),
      ),
      const SizedBox(height: 12),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('MOYENNE DU CHECK-IN (1 À 5)', style: AppText.overline()),
            const SizedBox(height: 8),
            TrendChart(points: chrono.map((WellnessEntry w) => TrendPoint(w.entryDate, w.average)).toList(), color: AppColors.green, minY: 1, maxY: 5, emptyLabel: 'Pas encore de check-in.'),
          ],
        ),
      ),
      const SectionHeader('Ressenti des séances (RPE)'),
      AppCard(
        child: TrendChart(points: rated.map((TrainingSession s) => TrendPoint(s.sessionDate, s.rpe!.toDouble())).toList(), color: AppColors.yellow, minY: 0, maxY: 10, decimals: 0, emptyLabel: 'Aucun RPE pour l’instant.'),
      ),
      SectionHeader('Blessures', trailing: TextButton.icon(onPressed: _addInjury, icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Déclarer'))),
      if (_injuries.isEmpty) const AppCard(child: MutedText('Aucune blessure enregistrée.')),
      for (final Injury i in _injuries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            accent: i.isActive ? AppColors.red : AppColors.green,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(i.title, style: AppText.display(17)),
                      if ((i.description ?? '').isNotEmpty) MutedText(i.description!),
                      const SizedBox(height: 6),
                      Text(i.isActive ? 'Depuis le ${Fmt.dayYear(i.startDate)}' : '${Fmt.dayShort(i.startDate)} → ${Fmt.dayYear(i.endDate)}', style: AppText.body(12, color: AppColors.steel)),
                    ],
                  ),
                ),
                if (i.isActive) TextButton(onPressed: () => _healInjury(i), child: const Text('Rétabli')) else const Tag('Rétabli', icon: Icons.check_rounded, color: AppColors.greenText),
              ],
            ),
          ),
        ),
      SectionHeader('Objectifs', trailing: TextButton.icon(onPressed: _addGoal, icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Fixer'))),
      if (_goals.isEmpty) const AppCard(child: MutedText('Aucun objectif fixé.')),
      for (final Goal g in _goals) Padding(padding: const EdgeInsets.only(bottom: 8), child: GoalCard(goal: g, onDelete: () => _deleteGoal(g))),
    ]);
  }

  // ---- Onglet Fiche

  Widget _ficheTab() {
    return Stack(
      children: <Widget>[
        _scroll(<Widget>[
          if (_fiche.isEmpty)
            SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.calculate_outlined,
                title: 'Aucun test',
                message: 'Saisis un test (poids × reps) pour calculer son 1RM et son tableau de charges.',
                action: FilledButton.icon(onPressed: () => _addFicheTest(), icon: const Icon(Icons.add_rounded), label: const Text('NOUVEAU TEST')),
              ),
            )
          else ...<Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('PROGRESSION DU 1RM — ${(_selectedFiche ?? '').toUpperCase()}', style: AppText.overline()),
                  const SizedBox(height: 8),
                  TrendChart(points: _oneRmTrend, color: AppColors.blueText, unit: ' kg', emptyLabel: 'Un seul test pour l’instant.'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final FicheEntry f in _fiche)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FicheCard(
                  entry: f,
                  selected: f.exerciseName == _selectedFiche,
                  onTap: () => _selectFiche(f.exerciseName),
                  actions: <Widget>[IconButton(tooltip: 'Corriger le test', icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _addFicheTest(editing: f))],
                ),
              ),
          ],
        ]),
        if (_fiche.isNotEmpty)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'fiche-fab',
              onPressed: () => _addFicheTest(),
              backgroundColor: AppColors.red,
              foregroundColor: AppColors.chalk,
              icon: const Icon(Icons.add_rounded),
              label: Text('TEST', style: AppText.display(15, letterSpacing: 1)),
            ),
          ),
      ],
    );
  }

  // ---- Onglet Séances

  Widget _sessionsTab() {
    final Map<String, List<Exercise>> bySession = <String, List<Exercise>>{};
    for (final Exercise e in _exercises) {
      final String key = e.sessionId != null ? 's${e.sessionId}' : 'd${e.scheduledFor}';
      bySession.putIfAbsent(key, () => <Exercise>[]).add(e);
    }
    final List<MapEntry<String, List<Exercise>>> groups = bySession.entries.toList()
      ..sort((MapEntry<String, List<Exercise>> a, MapEntry<String, List<Exercise>> b) {
        final int d = b.value.first.scheduledFor.compareTo(a.value.first.scheduledFor);
        return d != 0 ? d : (b.value.first.sessionNumber ?? 1).compareTo(a.value.first.sessionNumber ?? 1);
      });

    return Stack(
      children: <Widget>[
        _scroll(<Widget>[
          if (groups.isEmpty)
            SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.fitness_center_outlined,
                title: 'Aucun exercice envoyé',
                message: 'Assigne un programme depuis l’onglet Programmes, ou ajoute un exercice à la main.',
                action: FilledButton.icon(onPressed: _assignExercise, icon: const Icon(Icons.add_rounded), label: const Text('AJOUTER UN EXERCICE')),
              ),
            ),
          for (final MapEntry<String, List<Exercise>> g in groups) _sessionGroup(g.value),
        ]),
        if (groups.isNotEmpty)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'ex-fab',
              onPressed: _assignExercise,
              backgroundColor: AppColors.red,
              foregroundColor: AppColors.chalk,
              icon: const Icon(Icons.add_rounded),
              label: Text('EXERCICE', style: AppText.display(15, letterSpacing: 1)),
            ),
          ),
      ],
    );
  }

  TrainingSession? _findSession(int? id) {
    for (final TrainingSession s in _sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  Widget _sessionGroup(List<Exercise> items) {
    final Exercise first = items.first;
    final int? sessionId = first.sessionId;
    final TrainingSession? session = _findSession(sessionId);
    final String title = <String>[Fmt.dayYear(first.scheduledFor), if ((first.sessionNumber ?? 1) > 1) 'séance ${first.sessionNumber}'].join(' · ');
    final int done = items.where((Exercise e) => e.done).length;

    final List<Exercise> warmup = items.where((Exercise e) => e.isWarmup).toList();
    final Map<int, List<Exercise>> byBlock = <int, List<Exercise>>{};
    for (final Exercise e in items.where((Exercise e) => !e.isWarmup)) {
      byBlock.putIfAbsent(e.blockIndex ?? 0, () => <Exercise>[]).add(e);
    }
    final List<int> blockKeys = byBlock.keys.toList()..sort();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: first.scheduledFor == Fmt.today(),
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            title: Text(title.toUpperCase(), style: AppText.display(18)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: <Widget>[
                  Expanded(child: ProgressBar(value: items.isEmpty ? 0 : done / items.length, height: 6)),
                  const SizedBox(width: 10),
                  Text('$done/${items.length}', style: AppText.mono(11, color: AppColors.steel, weight: FontWeight.w400)),
                ],
              ),
            ),
            children: <Widget>[
              if (session != null) ...<Widget>[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (session.rpe != null) Tag('RPE ${session.rpe}', color: RpeScale.colorFor(session.rpe!), mono: true),
                    if (session.durationMinutes != null) Tag('${session.durationMinutes} min', icon: Icons.timer_outlined, color: AppColors.steel),
                    if (session.trainingLoad != null) Tag('Charge ${session.trainingLoad}', icon: Icons.speed_rounded, color: AppColors.steel),
                    ActionChip(
                      avatar: const Icon(Icons.whatshot_rounded, size: 16, color: AppColors.yellow),
                      label: Text(session.warmupDurationMinutes != null ? 'Échauffement ${session.warmupDurationMinutes} min' : 'Échauffement'),
                      onPressed: () => _editWarmup(session),
                    ),
                  ],
                ),
                if ((session.comment ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: MutedText('« ${session.comment} »')),
                const SizedBox(height: 10),
              ],
              if (warmup.isNotEmpty) ...<Widget>[
                Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('ÉCHAUFFEMENT', style: AppText.overline(color: AppColors.yellow)))),
                for (final Exercise e in warmup) _exerciseRow(e),
              ],
              for (final int k in blockKeys) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 0, 4),
                  child: Row(
                    children: <Widget>[
                      Text((k == 0 ? 'EXERCICES' : 'ATELIER $k'), style: AppText.overline(color: AppColors.blueText)),
                      const SizedBox(width: 8),
                      MethodTag(byBlock[k]!.first.blockMethod),
                      const Spacer(),
                      if (sessionId != null)
                        IconButton(
                          tooltip: 'Supprimer l’atelier',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_sweep_outlined, size: 20, color: AppColors.steel),
                          onPressed: () => _deleteAtelier(sessionId, k == 0 ? null : k, k == 0 ? 'ces exercices' : 'l’atelier $k'),
                        ),
                    ],
                  ),
                ),
                for (final Exercise e in byBlock[k]!) _exerciseRow(e),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _exerciseRow(Exercise e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(e.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 20, color: e.done ? AppColors.green : AppColors.steel)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(e.title, style: AppText.display(16)),
                const SizedBox(height: 6),
                ExerciseTags(spec: ExerciseSpec.fromExercise(e)),
                if (e.done && e.exerciseRpe != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: <Widget>[
                    Tag('Effort ${e.exerciseRpe}/10', icon: Icons.speed_rounded, color: RpeScale.colorFor(e.exerciseRpe!)),
                    if (e.loadFeedback != null) Tag(e.loadFeedback!.label, icon: e.loadFeedback!.icon, color: AppColors.blueText),
                  ]),
                  if ((e.loadComment ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: MutedText('« ${e.loadComment} »', size: 12)),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            color: AppColors.surfaceAlt,
            tooltip: 'Actions',
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.steel),
            onSelected: (String v) => v == 'edit' ? _editExercise(e) : _deleteExercise(e),
            itemBuilder: (BuildContext c) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'edit', child: Text('Modifier')),
              PopupMenuItem<String>(value: 'delete', child: Text('Supprimer', style: TextStyle(color: AppColors.red))),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color = AppColors.chalk});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[Text(value, style: AppText.mono(22, color: color)), const SizedBox(height: 2), Text(label, style: AppText.overline())],
    );
  }
}

class _WellnessBar extends StatelessWidget {
  const _WellnessBar({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    const List<Color> colors = <Color>[AppColors.red, Color(0xFFE5834D), AppColors.yellow, Color(0xFF8DB35A), AppColors.green];
    final Color c = colors[(value.clamp(1, 5)) - 1];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          SizedBox(width: 84, child: Text(label, style: AppText.body(13, color: AppColors.steel))),
          Expanded(child: ProgressBar(value: value / 5, color: c, height: 8)),
          const SizedBox(width: 10),
          Text('$value/5', style: AppText.mono(12, color: c)),
        ],
      ),
    );
  }
}
