import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../state/player_session_controller.dart';
import '../../../state/toast.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';
import '../../widgets/scales.dart';

/// Ressenti global de la séance (RPE 0-10, durée, commentaire) : envoi ou correction.
class SessionRpeForm extends StatefulWidget {
  const SessionRpeForm({super.key, this.initialRpe, this.initialDuration, this.initialComment, this.isEdit = false, this.onCancel});

  final int? initialRpe;
  final int? initialDuration;
  final String? initialComment;
  final bool isEdit;
  final VoidCallback? onCancel;

  @override
  State<SessionRpeForm> createState() => _SessionRpeFormState();
}

class _SessionRpeFormState extends State<SessionRpeForm> {
  late int? _rpe = widget.initialRpe;
  late final TextEditingController _duration = TextEditingController(text: widget.initialDuration?.toString() ?? '');
  late final TextEditingController _comment = TextEditingController(text: widget.initialComment ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _duration.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_rpe == null) return;
    final PlayerSessionController c = context.read<PlayerSessionController>();
    final int? minutes = parseInt(_duration.text);
    if (_duration.text.trim().isNotEmpty && (minutes == null || minutes <= 0)) {
      setState(() => _error = 'La durée doit être un nombre de minutes positif.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final String? err = await c.submitSessionRpe(
      rpe: _rpe!,
      duration: minutes,
      comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      isEdit: widget.isEdit,
    );
    if (!mounted) return;
    if (err == null) {
      AppToast.show(widget.isEdit ? 'Ressenti corrigé' : 'Ressenti envoyé — bonne récupération 🙌');
      widget.onCancel?.call();
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(widget.isEdit ? 'CORRIGER MON RESSENTI' : 'SÉANCE TERMINÉE 🎉', style: AppText.overline(color: AppColors.greenText)),
          const SizedBox(height: 8),
          Text('Quel effort sur toute la séance ?', style: AppText.display(24, height: 1.2)),
          const SizedBox(height: 18),
          RpeScale(value: _rpe, onChanged: (int v) => setState(() => _rpe = v)),
          const SizedBox(height: 22),
          TextField(
            controller: _duration,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Durée de la séance (min)', prefixIcon: Icon(Icons.timer_outlined), hintText: 'Ex. 75'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _comment,
            maxLines: 3,
            minLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Un mot pour ton préparateur (optionnel)'),
          ),
          if (_error != null) ...<Widget>[const SizedBox(height: 14), InlineMessage(_error!)],
          const SizedBox(height: 18),
          LoadingButton(label: widget.isEdit ? 'Enregistrer' : 'Envoyer mon ressenti', loading: _saving, onPressed: _rpe == null ? null : _send, icon: Icons.send_rounded),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    if (widget.isEdit) {
                      widget.onCancel?.call();
                    } else {
                      context.read<PlayerSessionController>().cancelFinish();
                    }
                  },
            child: Text(widget.isEdit ? 'Annuler' : 'Revenir aux ateliers'),
          ),
        ],
      ),
    );
  }
}
