import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/health.dart';
import '../../../state/player_session_controller.dart';
import '../../../state/toast.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';
import '../../widgets/scales.dart';

/// Check-in quotidien : une question par écran, avance toute seule, puis zone douloureuse optionnelle.
class WellnessFlow extends StatefulWidget {
  const WellnessFlow({super.key});

  @override
  State<WellnessFlow> createState() => _WellnessFlowState();
}

class _WellnessFlowState extends State<WellnessFlow> {
  static const List<String> _zones = <String>['Cou', 'Épaule', 'Dos', 'Hanche', 'Genou', 'Cuisse', 'Ischios', 'Mollet', 'Cheville', 'Poignet'];

  int _step = 0;
  final Map<String, int> _answers = <String, int>{};
  final Set<String> _selectedZones = <String>{};
  final TextEditingController _other = TextEditingController();
  bool _saving = false;
  String? _error;
  Timer? _advance;

  int get _total => wellnessQuestions.length + 1;

  @override
  void dispose() {
    _advance?.cancel();
    _other.dispose();
    super.dispose();
  }

  void _answer(WellnessQuestion q, int value) {
    setState(() => _answers[q.id] = value);
    _advance?.cancel();
    _advance = Timer(const Duration(milliseconds: 320), () {
      if (mounted && _step == wellnessQuestions.indexOf(q)) setState(() => _step++);
    });
  }

  Future<void> _submit() async {
    final PlayerSessionController c = context.read<PlayerSessionController>();
    final List<String> parts = <String>[..._selectedZones, if (_other.text.trim().isNotEmpty) _other.text.trim()];
    setState(() {
      _saving = true;
      _error = null;
    });
    final String? err = await c.submitWellness(_answers, parts.isEmpty ? null : parts.join(', '));
    if (!mounted) return;
    if (err == null) {
      AppToast.show('Merci ! Bonne séance 💪');
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool last = _step >= wellnessQuestions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('CHECK-IN DU JOUR', style: AppText.overline(color: AppColors.yellow)),
        const SizedBox(height: 6),
        Text('Avant de commencer', style: AppText.display(28)),
        const SizedBox(height: 6),
        Text('Cinq questions rapides pour que ton préparateur adapte la séance.', style: AppText.body(14, color: AppColors.steel, height: 1.4)),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            for (int i = 0; i < _total; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < _step ? AppColors.green : (i == _step ? AppColors.yellow : AppColors.surfaceAlt),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (Widget child, Animation<double> a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(a), child: child),
          ),
          child: KeyedSubtree(key: ValueKey<int>(_step), child: last ? _painStep() : _questionStep(wellnessQuestions[_step])),
        ),
        const SizedBox(height: 12),
        if (_step > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: _saving ? null : () => setState(() => _step--), icon: const Icon(Icons.arrow_back_rounded, size: 18), label: const Text('Question précédente')),
          ),
      ],
    );
  }

  Widget _questionStep(WellnessQuestion q) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('QUESTION ${_step + 1} / ${wellnessQuestions.length}', style: AppText.overline()),
          const SizedBox(height: 10),
          Text(q.label, style: AppText.display(24, height: 1.2)),
          const SizedBox(height: 22),
          WellnessScale(question: q, value: _answers[q.id], onChanged: (int v) => _answer(q, v)),
          if (_answers[q.id] != null) ...<Widget>[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => setState(() => _step++), child: const Text('Suivant')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _painStep() {
    final bool ready = wellnessQuestions.every((WellnessQuestion q) => _answers.containsKey(q.id));
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('DERNIÈRE ÉTAPE', style: AppText.overline()),
          const SizedBox(height: 10),
          Text('Une zone douloureuse ?', style: AppText.display(24)),
          const SizedBox(height: 6),
          Text('Optionnel. Touche les zones concernées.', style: AppText.body(14, color: AppColors.steel)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String z in _zones)
                FilterChip(
                  label: Text(z),
                  selected: _selectedZones.contains(z),
                  showCheckmark: false,
                  selectedColor: AppColors.red.o(0.25),
                  side: BorderSide(color: _selectedZones.contains(z) ? AppColors.red : AppColors.border),
                  onSelected: (bool on) => setState(() => on ? _selectedZones.add(z) : _selectedZones.remove(z)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _other,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Autre précision (optionnel)'),
          ),
          if (_error != null) ...<Widget>[const SizedBox(height: 14), InlineMessage(_error!)],
          const SizedBox(height: 20),
          if (!ready) const InlineMessage('Il reste des questions sans réponse : reviens en arrière pour les compléter.', kind: InlineKind.info),
          if (!ready) const SizedBox(height: 12),
          LoadingButton(label: 'Valider et voir ma séance', loading: _saving, onPressed: ready ? _submit : null, icon: Icons.check_rounded),
        ],
      ),
    );
  }
}
