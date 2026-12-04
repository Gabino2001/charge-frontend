import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/exercise.dart';
import '../../../state/player_session_controller.dart';
import '../../../state/toast.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';
import '../../widgets/scales.dart';

/// Ressenti juste après un exercice : effort (RPE 0-10) + avis sur la charge (optionnel).
Future<void> showExerciseRpeSheet(BuildContext context, Exercise ex) {
  return showAppSheet<void>(context, builder: (BuildContext ctx) => _ExerciseRpeSheet(exercise: ex));
}

class _ExerciseRpeSheet extends StatefulWidget {
  const _ExerciseRpeSheet({required this.exercise});

  final Exercise exercise;

  @override
  State<_ExerciseRpeSheet> createState() => _ExerciseRpeSheetState();
}

class _ExerciseRpeSheetState extends State<_ExerciseRpeSheet> {
  int? _rpe;
  LoadFeedback? _feedback;
  final TextEditingController _comment = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_rpe == null) return;
    final PlayerSessionController c = context.read<PlayerSessionController>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final String? err = await c.submitExerciseRpe(widget.exercise, rpe: _rpe!, feedback: _feedback, comment: _comment.text);
    if (!mounted) return;
    if (err == null) {
      AppToast.show('Ressenti enregistré');
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('EXERCICE VALIDÉ ✓', style: AppText.overline(color: AppColors.greenText)),
          const SizedBox(height: 4),
          Text(widget.exercise.title, style: AppText.display(24)),
          const SizedBox(height: 6),
          Text('Comment c’était ? Ton préparateur adaptera ta charge.', style: AppText.body(14, color: AppColors.steel)),
          const SizedBox(height: 20),
          RpeScale(value: _rpe, onChanged: (int v) => setState(() => _rpe = v)),
          const SizedBox(height: 24),
          Text('LA CHARGE ÉTAIT…', style: AppText.overline()),
          const SizedBox(height: 10),
          LoadFeedbackPicker(value: _feedback, onChanged: (LoadFeedback? f) => setState(() => _feedback = f)),
          const SizedBox(height: 14),
          TextField(
            controller: _comment,
            maxLength: 300,
            maxLines: 2,
            minLines: 1,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Un commentaire ? (optionnel)', hintText: 'Ex. : je pouvais encore faire 2 ou 3 reps'),
          ),
          if (_error != null) ...<Widget>[const SizedBox(height: 8), InlineMessage(_error!)],
          const SizedBox(height: 12),
          LoadingButton(label: 'Envoyer mon ressenti', loading: _saving, onPressed: _rpe == null ? null : _send, icon: Icons.send_rounded),
          const SizedBox(height: 4),
          TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Plus tard')),
        ],
      ),
    );
  }
}
