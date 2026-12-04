import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/exercise.dart';
import '../../../data/models/health.dart';
import '../../../state/auth_controller.dart';
import '../../../state/player_session_controller.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';
import '../../widgets/scales.dart';
import '../../widgets/video_preview.dart';
import 'exercise_card.dart';
import 'session_rpe_form.dart';
import 'wellness_flow.dart';

/// Onglet « Séance » du joueur : check-in, choix de séance, ateliers, ressenti.
class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.watch<PlayerSessionController>();
    final String first = Fmt.firstName(context.read<AuthController>().fullName);

    Widget body;
    if (!c.checked) {
      body = const _LoadingBody();
    } else if (c.loadError != null && !c.wellnessDone) {
      body = ErrorState(message: c.loadError!, onRetry: c.start);
    } else if (!c.wellnessDone) {
      body = const WellnessFlow();
    } else if (c.loadingData && c.sessions.isEmpty) {
      body = const _LoadingBody();
    } else if (c.loadError != null && c.sessions.isEmpty) {
      body = ErrorState(message: c.loadError!, onRetry: c.refresh);
    } else {
      body = switch (c.stage) {
        SessionStage.noSession => const _NoSession(),
        SessionStage.picker => const _SessionPicker(),
        SessionStage.inProgress => const _SessionOverview(),
        SessionStage.awaitingRpe => const SessionRpeForm(),
        SessionStage.completed => const _SessionRecap(),
      };
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.red,
          backgroundColor: AppColors.surfaceAlt,
          onRefresh: () async => c.checked ? c.refresh() : c.start(),
          child: ResponsiveCenter(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: <Widget>[
                if (c.checked && c.wellnessDone) ...<Widget>[
                  Text('${Fmt.greeting()}${first.isEmpty ? '' : ' $first'}'.toUpperCase(), style: AppText.display(30, height: 1.1)),
                  const SizedBox(height: 4),
                  Text(c.todayLabel, style: AppText.body(14, color: AppColors.steel)),
                  const SizedBox(height: 20),
                ],
                AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: KeyedSubtree(key: ValueKey<String>('${c.wellnessDone}-${c.stage.name}-${c.activeSession?.session.id}'), child: body)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: <Widget>[
        Skeleton(height: 36, width: 220),
        SizedBox(height: 20),
        Skeleton(height: 120, radius: 16),
        SizedBox(height: 12),
        Skeleton(height: 96, radius: 16),
        SizedBox(height: 12),
        Skeleton(height: 96, radius: 16),
      ],
    );
  }
}

class _NoSession extends StatelessWidget {
  const _NoSession();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const SizedBox(height: 24),
        EmptyState(
          icon: Icons.event_available_rounded,
          color: AppColors.blueText,
          title: 'Rien de prévu aujourd’hui',
          message: 'Ton préparateur n’a pas encore envoyé de séance. Tu seras prévenu dès qu’elle arrive — tire pour actualiser.',
          action: OutlinedButton.icon(
            onPressed: () => context.go('/player/fiche'),
            icon: const Icon(Icons.calculate_rounded),
            label: const Text('VOIR MA FICHE 1RM'),
          ),
        ),
      ],
    );
  }
}

class _SessionPicker extends StatelessWidget {
  const _SessionPicker();

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.watch<PlayerSessionController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Tu as ${c.sessionGroups.length} séances aujourd’hui. Laquelle commences-tu ?', style: AppText.body(15, color: AppColors.steel, height: 1.4)),
        const SizedBox(height: 14),
        for (final SessionGroup g in c.sessionGroups)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              onTap: () => c.openSession(g.session.id),
              accent: g.session.isCompleted ? AppColors.green : AppColors.blue,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: Text('SÉANCE ${g.session.sessionNumber}', style: AppText.display(22))),
                      if (g.session.isCompleted) const Tag('Terminée', icon: Icons.check_rounded, color: AppColors.greenText) else const Icon(Icons.chevron_right_rounded, color: AppColors.steel),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ProgressBar(value: g.progress, color: g.session.isCompleted ? AppColors.green : AppColors.blue),
                  const SizedBox(height: 8),
                  Text('${g.doneCount} / ${g.total} exercices', style: AppText.mono(12, color: AppColors.steel, weight: FontWeight.w400)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SessionOverview extends StatelessWidget {
  const _SessionOverview();

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.watch<PlayerSessionController>();
    final SessionGroup? g = c.activeSession;
    if (g == null) return const SizedBox.shrink();
    final List<BlockGroup> blocks = c.sequenceChosen ? c.orderedBlocks : c.blocks;
    final bool multiple = c.sessionGroups.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (multiple)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: c.closeSession, icon: const Icon(Icons.arrow_back_rounded, size: 18), label: const Text('Toutes les séances')),
          ),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text('SÉANCE ${g.session.sessionNumber}', style: AppText.display(24))),
                  Text('${g.doneCount}/${g.total}', style: AppText.mono(18)),
                ],
              ),
              const SizedBox(height: 12),
              ProgressBar(value: g.progress, height: 10),
              const SizedBox(height: 10),
              Text(
                g.doneCount == 0 ? 'C’est parti, un atelier à la fois.' : (g.progress >= 1 ? 'Tout est coché, bravo !' : 'Continue, tu avances bien.'),
                style: AppText.body(13, color: AppColors.steel),
              ),
            ],
          ),
        ),
        if (g.warmup.isNotEmpty || (g.session.warmupVideoUrl ?? '').isNotEmpty) ...<Widget>[
          const SectionHeader('Échauffement'),
          _WarmupCard(group: g),
        ],
        SectionHeader('Ateliers', trailing: Text('${blocks.length}', style: AppText.mono(12, color: AppColors.steel))),
        if (!c.sequenceChosen && blocks.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('Choisis l’atelier par lequel tu commences : la suite s’enchaîne ensuite automatiquement.', style: AppText.body(13, color: AppColors.steel, height: 1.4)),
          ),
        for (final BlockGroup b in blocks) _BlockTile(block: b),
        const SizedBox(height: 20),
        LoadingButton(
          label: 'Terminer la séance',
          icon: Icons.flag_rounded,
          color: AppColors.green,
          onPressed: g.mainDone ? c.finishSession : null,
        ),
        if (!g.mainDone)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Coche tous les exercices des ateliers pour valider ta séance.', textAlign: TextAlign.center, style: AppText.body(12, color: AppColors.steel)),
          ),
      ],
    );
  }
}

class _BlockTile extends StatelessWidget {
  const _BlockTile({required this.block});

  final BlockGroup block;

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.watch<PlayerSessionController>();
    final bool unlocked = c.isBlockUnlocked(block);
    final bool done = block.isComplete;
    final int? rest = block.recoverySeconds;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: unlocked ? 1 : 0.55,
        child: AppCard(
          accent: done ? AppColors.green : (unlocked ? AppColors.red : AppColors.border),
          onTap: () {
            if (c.openBlock(block.key)) {
              context.push('/player/block/${block.key}');
            } else {
              c.onMessage?.call(c.lockReason(block));
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(block.label.toUpperCase(), style: AppText.display(20))),
                  if (done)
                    const Icon(Icons.check_circle_rounded, color: AppColors.green)
                  else if (!unlocked)
                    const Icon(Icons.lock_outline_rounded, color: AppColors.steel)
                  else
                    const Icon(Icons.chevron_right_rounded, color: AppColors.steel),
                ],
              ),
              const SizedBox(height: 8),
              Text(block.items.map((Exercise e) => e.title).join('  +  '), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.body(13, color: AppColors.steel, height: 1.4)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  MethodTag(block.method),
                  Tag('${block.doneCount}/${block.items.length}', icon: Icons.checklist_rounded, color: done ? AppColors.greenText : AppColors.chalk, mono: true),
                  if (rest != null) Tag('Récup ${Fmt.restLabel(rest)}', icon: Icons.hourglass_bottom_rounded, color: AppColors.green),
                ],
              ),
              if (!unlocked) ...<Widget>[
                const SizedBox(height: 10),
                Text(c.lockReason(block), style: AppText.body(12, color: AppColors.yellow)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WarmupCard extends StatefulWidget {
  const _WarmupCard({required this.group});

  final SessionGroup group;

  @override
  State<_WarmupCard> createState() => _WarmupCardState();
}

class _WarmupCardState extends State<_WarmupCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final SessionGroup g = widget.group;
    final int done = g.warmup.where((Exercise e) => e.done).length;
    final int? minutes = g.session.warmupDurationMinutes ?? (g.warmup.isNotEmpty ? g.warmup.first.warmupDurationMinutes : null);
    return AppCard(
      accent: AppColors.yellow,
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          InkWell(
            onTap: g.warmup.isEmpty ? null : () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.whatshot_rounded, color: AppColors.yellow),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('ÉCHAUFFEMENT', style: AppText.display(18)),
                        const SizedBox(height: 2),
                        Text(
                          <String>[if (minutes != null) '$minutes min', if (g.warmup.isNotEmpty) '$done/${g.warmup.length} faits'].join(' · '),
                          style: AppText.body(12, color: AppColors.steel),
                        ),
                      ],
                    ),
                  ),
                  if (g.warmup.isNotEmpty) Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.steel),
                ],
              ),
            ),
          ),
          if ((g.session.warmupVideoUrl ?? '').isNotEmpty)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: VideoPreview(url: g.session.warmupVideoUrl!, label: 'Vidéo d’échauffement')),
          if (_open)
            for (final Exercise e in g.warmup)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: PlayerExerciseCard(exercise: e, askRpe: false),
              ),
          if (_open) const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _SessionRecap extends StatefulWidget {
  const _SessionRecap();

  @override
  State<_SessionRecap> createState() => _SessionRecapState();
}

class _SessionRecapState extends State<_SessionRecap> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final PlayerSessionController c = context.watch<PlayerSessionController>();
    final SessionGroup? g = c.activeSession;
    if (g == null) return const SizedBox.shrink();
    final TrainingSession s = g.session;

    if (_editing) {
      return SessionRpeForm(
        isEdit: true,
        initialRpe: s.rpe,
        initialDuration: s.durationMinutes,
        initialComment: s.comment,
        onCancel: () => setState(() => _editing = false),
      );
    }

    final int? rpe = s.rpe;
    final Color color = rpe == null ? AppColors.steel : RpeScale.colorFor(rpe);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (c.sessionGroups.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: c.closeSession, icon: const Icon(Icons.arrow_back_rounded, size: 18), label: const Text('Toutes les séances')),
          ),
        AppCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: AppColors.green.o(0.16), shape: BoxShape.circle),
                child: const Icon(Icons.emoji_events_rounded, color: AppColors.greenText, size: 32),
              ),
              const SizedBox(height: 14),
              Text('SÉANCE ${s.sessionNumber} TERMINÉE', style: AppText.display(24)),
              const SizedBox(height: 6),
              Text('Ton préparateur a reçu ton ressenti. Bonne récupération !', textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.steel, height: 1.4)),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(child: _Stat(label: 'EFFORT', value: rpe == null ? '—' : '$rpe/10', color: color)),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: 'DURÉE', value: s.durationMinutes == null ? '—' : '${s.durationMinutes} min')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: 'CHARGE', value: s.trainingLoad == null ? '—' : '${s.trainingLoad}')),
                ],
              ),
              if ((s.comment ?? '').isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text('« ${s.comment} »', textAlign: TextAlign.center, style: AppText.body(13, color: AppColors.steel, height: 1.4)),
              ],
              const SizedBox(height: 18),
              OutlinedButton.icon(onPressed: () => setState(() => _editing = true), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('CORRIGER MON RESSENTI')),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color = AppColors.chalk});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: <Widget>[
          Text(value, style: AppText.mono(18, color: color)),
          const SizedBox(height: 4),
          Text(label, style: AppText.overline()),
        ],
      ),
    );
  }
}
