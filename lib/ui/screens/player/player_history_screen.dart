import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/exercise.dart';
import '../../../data/models/health.dart';
import '../../../data/repositories/charge_api.dart';
import '../../widgets/common.dart';
import '../../widgets/scales.dart';
import '../../widgets/trend_chart.dart';

/// Historique des séances passées avec courbe d'effort et détail des exercices.
class PlayerHistoryScreen extends StatefulWidget {
  const PlayerHistoryScreen({super.key});

  @override
  State<PlayerHistoryScreen> createState() => _PlayerHistoryScreenState();
}

class _PlayerHistoryScreenState extends State<PlayerHistoryScreen> {
  List<TrainingSession> _sessions = <TrainingSession>[];
  List<Exercise> _exercises = <Exercise>[];
  bool _loading = true;
  String? _error;
  int? _expanded;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ChargeApi api = context.read<ChargeApi>();
    try {
      final List<TrainingSession> sessions = await api.mySessions();
      List<Exercise> exercises = <Exercise>[];
      try {
        exercises = await api.myExercises();
      } on ApiException {
        // 428 : bien-être du jour non rempli, on affiche l'historique sans le détail des exercices.
      }
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _exercises = exercises;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.friendly;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String today = Fmt.today();
    final List<TrainingSession> past = _sessions.where((TrainingSession s) => s.sessionDate != today).toList()
      ..sort((TrainingSession a, TrainingSession b) {
        final int d = b.sessionDate.compareTo(a.sessionDate);
        return d != 0 ? d : b.sessionNumber.compareTo(a.sessionNumber);
      });
    final List<TrainingSession> rated = past.where((TrainingSession s) => s.rpe != null).toList().reversed.toList();
    final double? avg = rated.isEmpty ? null : rated.fold<double>(0, (double a, TrainingSession s) => a + s.rpe!) / rated.length;

    return Scaffold(
      appBar: AppBar(title: const Text('HISTORIQUE')),
      body: _loading
          ? const SkeletonList()
          : _error != null
              ? ErrorState(message: _error!, onRetry: () {
                  setState(() => _loading = true);
                  _load();
                })
              : past.isEmpty
                  ? const EmptyState(icon: Icons.history_rounded, title: 'Aucune séance passée', message: 'Tes séances terminées apparaîtront ici avec ton ressenti.')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ResponsiveCenter(
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                          children: <Widget>[
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(child: _Kpi(label: 'SÉANCES', value: '${past.length}')),
                                      Expanded(child: _Kpi(label: 'EFFORT MOYEN', value: avg == null ? '—' : '${Fmt.ratio(avg)}/10')),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  TrendChart(
                                    points: rated.map((TrainingSession s) => TrendPoint(s.sessionDate, s.rpe!.toDouble())).toList(),
                                    color: AppColors.yellow,
                                    minY: 0,
                                    maxY: 10,
                                    height: 140,
                                    decimals: 0,
                                    emptyLabel: 'Pas encore d’effort noté.',
                                  ),
                                ],
                              ),
                            ),
                            const SectionHeader('Séances passées'),
                            for (final TrainingSession s in past) _SessionRow(
                              session: s,
                              items: _exercises.where((Exercise e) => e.sessionId == s.id).toList(),
                              expanded: _expanded == s.id,
                              onToggle: () => setState(() => _expanded = _expanded == s.id ? null : s.id),
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[Text(label, style: AppText.overline()), const SizedBox(height: 4), Text(value, style: AppText.mono(24))],
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.items, required this.expanded, required this.onToggle});

  final TrainingSession session;
  final List<Exercise> items;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final int done = items.where((Exercise e) => e.done).length;
    final int? rpe = session.rpe;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: <Widget>[
            InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(<String>[Fmt.dayYear(session.sessionDate), if (session.sessionNumber > 1) 'séance ${session.sessionNumber}'].join(' · '), style: AppText.display(16)),
                          const SizedBox(height: 4),
                          Text(
                            <String>[if (items.isNotEmpty) '$done/${items.length} exercices', if (session.durationMinutes != null) '${session.durationMinutes} min'].join(' · '),
                            style: AppText.body(12, color: AppColors.steel),
                          ),
                        ],
                      ),
                    ),
                    if (rpe != null) Tag('RPE $rpe', color: RpeScale.colorFor(rpe), mono: true),
                    const SizedBox(width: 6),
                    Icon(expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.steel),
                  ],
                ),
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Divider(),
                    const SizedBox(height: 10),
                    if ((session.comment ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('« ${session.comment} »', style: AppText.body(13, color: AppColors.steel))),
                    if (items.isEmpty) Text('Détail des exercices indisponible.', style: AppText.body(13, color: AppColors.steel)),
                    for (final Exercise e in items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: <Widget>[
                            Icon(e.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: e.done ? AppColors.green : AppColors.steel),
                            const SizedBox(width: 10),
                            Expanded(child: Text(e.title, style: AppText.body(14))),
                            if (e.exerciseRpe != null) Text('RPE ${e.exerciseRpe}', style: AppText.mono(11, color: AppColors.steel)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
