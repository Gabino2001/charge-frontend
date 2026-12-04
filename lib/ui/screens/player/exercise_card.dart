import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/exercise.dart';
import '../../../state/player_session_controller.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';
import '../../widgets/plate_stack.dart';
import '../../widgets/video_preview.dart';
import 'exercise_rpe_sheet.dart';

/// Carte d'un exercice côté joueur : case à cocher, prescription, charge suggérée, consigne, vidéo, ressenti.
class PlayerExerciseCard extends StatefulWidget {
  const PlayerExerciseCard({super.key, required this.exercise, this.locked = false, this.lockReason, this.askRpe = true, this.index});

  final Exercise exercise;
  final bool locked;
  final String? lockReason;

  /// Demande le ressenti juste après avoir coché (désactivé pour l'échauffement).
  final bool askRpe;
  final int? index;

  @override
  State<PlayerExerciseCard> createState() => _PlayerExerciseCardState();
}

class _PlayerExerciseCardState extends State<PlayerExerciseCard> {
  bool _busy = false;
  bool _showVideo = false;

  Future<void> _toggle() async {
    final PlayerSessionController c = context.read<PlayerSessionController>();
    final Exercise ex = widget.exercise;
    if (widget.locked) {
      HapticFeedback.lightImpact();
      c.onMessage?.call(widget.lockReason ?? 'Cet exercice est verrouillé pour le moment.');
      return;
    }
    if (ex.done) {
      final bool ok = await confirmDialog(
        context,
        title: 'Décocher cet exercice ?',
        message: 'Il repassera « à faire » et ton préparateur ne le verra plus comme terminé.',
        confirmLabel: 'Décocher',
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = true);
    final Exercise? updated = await c.toggle(ex);
    if (!mounted) return;
    setState(() => _busy = false);
    if (updated != null && updated.done && widget.askRpe && updated.exerciseRpe == null) {
      await showExerciseRpeSheet(context, updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Exercise ex = widget.exercise;
    final PlayerSessionController c = context.read<PlayerSessionController>();
    final double? weight = c.suggestedWeight(ex);
    final bool hasVideo = (ex.videoUrl ?? '').isNotEmpty;
    final Color accent = ex.done ? AppColors.green : (widget.locked ? AppColors.border : AppColors.blue);

    return Opacity(
      opacity: widget.locked ? 0.55 : 1,
      child: AppCard(
        accent: accent,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _CheckButton(done: ex.done, locked: widget.locked, busy: _busy, onTap: _toggle, title: ex.title),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (widget.index != null) Text('EXERCICE ${widget.index}', style: AppText.overline()),
                      Text(
                        ex.title,
                        style: AppText.display(20, height: 1.15).copyWith(decoration: ex.done ? TextDecoration.lineThrough : null, decorationColor: AppColors.steel),
                      ),
                      if (widget.locked && (widget.lockReason ?? '').isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.steel),
                            const SizedBox(width: 6),
                            Expanded(child: Text(widget.lockReason!, style: AppText.body(12, color: AppColors.steel))),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasVideo)
                  IconButton(
                    tooltip: _showVideo ? 'Masquer la vidéo' : 'Voir la vidéo de démo',
                    onPressed: () => setState(() => _showVideo = !_showVideo),
                    icon: Icon(_showVideo ? Icons.videocam_off_outlined : Icons.play_circle_outline_rounded, color: AppColors.blueText),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ExerciseTags(spec: _displaySpec(ex)),
            if (weight != null && weight > 0) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: PlateStack(weight: weight)),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text('${Fmt.kg(weight)} kg', style: AppText.mono(16)),
                        Text('par côté : ${Fmt.kg(((weight - 20) / 2) < 0 ? 0 : (weight - 20) / 2)}', style: AppText.body(11, color: AppColors.steel)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if ((ex.consigne ?? '').isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.yellow.o(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.yellow.o(0.3))),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.tips_and_updates_outlined, size: 18, color: AppColors.yellow),
                    const SizedBox(width: 10),
                    Expanded(child: Text(ex.consigne!, style: AppText.body(13, height: 1.45))),
                  ],
                ),
              ),
            ],
            if (_showVideo && hasVideo) ...<Widget>[
              const SizedBox(height: 12),
              VideoPreview(url: ex.videoUrl!),
            ],
            if (ex.done) ...<Widget>[
              const SizedBox(height: 12),
              _Feedback(exercise: ex, onRate: () => showExerciseRpeSheet(context, ex)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Prescription affichée en étiquettes ; la charge est montrée à part (disques à charger).
ExerciseSpec _displaySpec(Exercise ex) {
  final ExerciseSpec spec = ExerciseSpec.fromExercise(ex);
  spec.loadKg = null;
  return spec;
}

class _CheckButton extends StatelessWidget {
  const _CheckButton({required this.done, required this.locked, required this.busy, required this.onTap, required this.title});

  final bool done;
  final bool locked;
  final bool busy;
  final VoidCallback onTap;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: done,
      label: done ? '$title, terminé' : '$title, à faire',
      child: GestureDetector(
        onTap: busy ? null : onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppColors.green : Colors.transparent,
                border: Border.all(color: done ? AppColors.green : (locked ? AppColors.border : AppColors.steel), width: 2.4),
              ),
              child: busy
                  ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.chalk))
                  : (done
                      ? const Icon(Icons.check_rounded, color: AppColors.chalk, size: 24)
                      : (locked ? const Icon(Icons.lock_outline_rounded, color: AppColors.steel, size: 18) : null)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.exercise, required this.onRate});

  final Exercise exercise;
  final VoidCallback onRate;

  @override
  Widget build(BuildContext context) {
    if (exercise.exerciseRpe == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: onRate,
          icon: const Icon(Icons.speed_rounded, size: 18),
          label: const Text('NOTER MON RESSENTI'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42), textStyle: AppText.display(13, letterSpacing: 0.8)),
        ),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        Tag('Effort ${exercise.exerciseRpe}/10', icon: Icons.speed_rounded, color: AppColors.greenText),
        if (exercise.loadFeedback != null) Tag(exercise.loadFeedback!.label, icon: exercise.loadFeedback!.icon, color: AppColors.blueText),
        if ((exercise.loadComment ?? '').isNotEmpty) Tag('« ${exercise.loadComment} »', icon: Icons.chat_bubble_outline_rounded, color: AppColors.steel),
      ],
    );
  }
}
