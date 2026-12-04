import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/exercise.dart';
import '../../widgets/common.dart';

/// Feuille d'édition de la prescription d'un exercice (programme ou assignation directe).
/// Renvoie l'exercice édité, ou null si l'utilisateur annule.
Future<ExerciseSpec?> showExerciseSpecSheet(
  BuildContext context, {
  ExerciseSpec? initial,
  List<String> referenceNames = const <String>[],
  String title = 'Exercice',
}) {
  return showAppSheet<ExerciseSpec>(
    context,
    builder: (BuildContext ctx) => _ExerciseSpecSheet(initial: initial, referenceNames: referenceNames, title: title),
  );
}

class _ExerciseSpecSheet extends StatefulWidget {
  const _ExerciseSpecSheet({required this.initial, required this.referenceNames, required this.title});

  final ExerciseSpec? initial;
  final List<String> referenceNames;
  final String title;

  @override
  State<_ExerciseSpecSheet> createState() => _ExerciseSpecSheetState();
}

class _ExerciseSpecSheetState extends State<_ExerciseSpecSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final ExerciseSpec _s = widget.initial?.copy() ?? ExerciseSpec();

  late final TextEditingController _title = TextEditingController(text: _s.title);
  late final TextEditingController _sets = TextEditingController(text: _s.sets?.toString() ?? '');
  late final TextEditingController _reps = TextEditingController(text: _s.reps ?? '');
  late final TextEditingController _pct = TextEditingController(text: _s.percentRm?.toString() ?? '');
  late final TextEditingController _rest = TextEditingController(text: _s.recoveryTimeSeconds?.toString() ?? '');
  late final TextEditingController _video = TextEditingController(text: _s.videoUrl ?? '');
  late final TextEditingController _consigne = TextEditingController(text: _s.consigne ?? '');
  late final TextEditingController _tempo = TextEditingController(text: _s.tempo ?? '');
  late final TextEditingController _load = TextEditingController(text: _s.loadKg == null ? '' : _s.loadKg.toString());
  late final TextEditingController _iso = TextEditingController(text: _s.isoHoldSeconds?.toString() ?? '');
  late final TextEditingController _cluster = TextEditingController(text: _s.repsPerCluster?.toString() ?? '');
  late final TextEditingController _intra = TextEditingController(text: _s.intraRestSeconds?.toString() ?? '');
  late String? _reference = _s.referenceExerciseName;
  late ContractionRegime? _regime = _s.regime;

  bool get _hasAdvanced => _s.tempo != null || _s.regime != null || _s.loadKg != null || _s.repsPerCluster != null || _s.intraRestSeconds != null;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[_title, _sets, _reps, _pct, _rest, _video, _consigne, _tempo, _load, _iso, _cluster, _intra]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ExerciseSpec out = ExerciseSpec(
      title: _title.text.trim(),
      referenceExerciseName: _reference,
      sets: parseInt(_sets.text),
      reps: _reps.text.trim().isEmpty ? null : _reps.text.trim(),
      percentRm: parseInt(_pct.text),
      recoveryTimeSeconds: parseInt(_rest.text),
      videoUrl: _video.text.trim().isEmpty ? null : _video.text.trim(),
      consigne: _consigne.text.trim().isEmpty ? null : _consigne.text.trim(),
      tempo: _tempo.text.trim().isEmpty ? null : _tempo.text.trim(),
      loadKg: parseDouble(_load.text),
      regime: _regime,
      isoHoldSeconds: _regime == ContractionRegime.isometrique ? parseInt(_iso.text) : null,
      repsPerCluster: parseInt(_cluster.text),
      intraRestSeconds: parseInt(_intra.text),
    );
    Navigator.of(context).pop(out);
  }

  String? _optInt(String? v, {int min = 0, int? max}) {
    final String t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final int? n = int.tryParse(t);
    if (n == null) return 'Nombre entier';
    if (n < min) return 'Min. $min';
    if (max != null && n > max) return 'Max. $max';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(widget.title.toUpperCase(), style: AppText.display(24)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nom de l’exercice *', hintText: 'Ex. Squat arrière'),
              validator: (String? v) => (v ?? '').trim().isEmpty ? 'Donne un nom à l’exercice.' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _sets,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Séries'),
                    validator: (String? v) => _optInt(v, min: 1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _reps,
                    decoration: const InputDecoration(labelText: 'Reps', hintText: '8 ou 30 s'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _pct,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '% du 1RM', suffixText: '%'),
                    validator: (String? v) => _optInt(v, max: 100),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _rest,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Récup (s)', suffixText: 's'),
                    validator: (String? v) => _optInt(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              value: widget.referenceNames.contains(_reference) ? _reference : null,
              isExpanded: true,
              dropdownColor: AppColors.surfaceAlt,
              decoration: InputDecoration(
                labelText: '1RM de référence',
                helperText: widget.referenceNames.isEmpty ? 'Ajoute d’abord un test dans la fiche du joueur.' : 'Sert à calculer la charge à partir du % du 1RM.',
              ),
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(value: null, child: Text('Aucun')),
                for (final String n in widget.referenceNames) DropdownMenuItem<String?>(value: n, child: Text(n)),
              ],
              onChanged: (String? v) => setState(() => _reference = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _consigne,
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Consigne d’exécution', hintText: 'Critère d’arrêt, placement…'),
            ),
            TextFormField(
              controller: _video,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Lien vidéo (YouTube…)', prefixIcon: Icon(Icons.play_circle_outline_rounded)),
            ),
            const SizedBox(height: 8),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: _hasAdvanced,
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: Text('OPTIONS AVANCÉES', style: AppText.overline()),
                children: <Widget>[
                  TextFormField(
                    controller: _tempo,
                    decoration: const InputDecoration(labelText: 'Tempo (4 temps)', hintText: '3-1-1-0'),
                    validator: (String? v) {
                      final String t = (v ?? '').trim();
                      if (t.isEmpty) return null;
                      return RegExp(r'^[0-9Xx]-[0-9Xx]-[0-9Xx]-[0-9Xx]$').hasMatch(t) ? null : 'Format attendu : 3-1-1-0';
                    },
                  ),
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: Text('Régime de contraction', style: AppText.body(13, color: AppColors.steel))),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final ContractionRegime r in ContractionRegime.values)
                        ChoiceChip(
                          label: Text(r.label),
                          selected: _regime == r,
                          showCheckmark: false,
                          selectedColor: AppColors.blue.o(0.3),
                          onSelected: (bool on) => setState(() => _regime = on ? r : null),
                        ),
                    ],
                  ),
                  if (_regime == ContractionRegime.isometrique) ...<Widget>[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _iso,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Durée du maintien (s)', suffixText: 's'),
                      validator: (String? v) => _optInt(v, min: 1),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _load,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Charge fixe (kg)', helperText: 'Utilisée si aucun 1RM de référence', suffixText: 'kg'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _cluster,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Reps / grappe'),
                          validator: (String? v) => _optInt(v, min: 1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _intra,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Repos intra (s)', suffixText: 's'),
                          validator: (String? v) => _optInt(v, min: 1),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LoadingButton(label: 'Enregistrer l’exercice', onPressed: _save, icon: Icons.check_rounded),
          ],
        ),
      ),
    );
  }
}
