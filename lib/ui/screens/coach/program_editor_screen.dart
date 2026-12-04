import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/exercise.dart';
import '../../../data/models/program.dart';
import '../../../data/repositories/charge_api.dart';
import '../../../state/toast.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';
import 'exercise_spec_sheet.dart';

/// Création / édition d'un programme : infos, échauffement, ateliers (méthode, récup, exercices).
class ProgramEditorScreen extends StatefulWidget {
  const ProgramEditorScreen({super.key, this.initial});

  final Program? initial;

  @override
  State<ProgramEditorScreen> createState() => _ProgramEditorScreenState();
}

class _ProgramEditorScreenState extends State<ProgramEditorScreen> {
  late final Program _p = widget.initial ?? Program(blocks: <ProgramBlock>[ProgramBlock()]);
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  bool get _isEdit => _p.id != null;

  void _touch(VoidCallback fn) => setState(() {
        fn();
        _dirty = true;
      });

  void _move<T>(List<T> list, int index, int delta) {
    final int target = index + delta;
    if (target < 0 || target >= list.length) return;
    _touch(() {
      final T item = list.removeAt(index);
      list.insert(target, item);
    });
  }

  Future<void> _addExercise(ProgramBlock b) async {
    final ExerciseSpec? s = await showExerciseSpecSheet(context, title: 'Nouvel exercice');
    if (s != null) _touch(() => b.exercises.add(s));
  }

  Future<void> _editExercise(ProgramBlock b, int i) async {
    final ExerciseSpec? s = await showExerciseSpecSheet(context, initial: b.exercises[i], title: 'Modifier l’exercice');
    if (s != null) _touch(() => b.exercises[i] = s);
  }

  Future<void> _editWarmup(int? index) async {
    final WarmupItem? w = await showAppSheet<WarmupItem>(context, builder: (BuildContext ctx) => _WarmupSheet(initial: index == null ? null : _p.warmup[index]));
    if (w == null) return;
    _touch(() {
      if (index == null) {
        _p.warmup.add(w);
      } else {
        _p.warmup[index] = w;
      }
    });
  }

  String? _validate() {
    if (_p.name.trim().isEmpty) return 'Donne un nom au programme.';
    if (_p.blocks.isEmpty) return 'Ajoute au moins un atelier.';
    for (int i = 0; i < _p.blocks.length; i++) {
      if (_p.blocks[i].exercises.isEmpty) return 'L’atelier ${i + 1} n’a aucun exercice.';
    }
    final int? wm = _p.warmupDurationMinutes;
    if (_p.warmup.isNotEmpty && wm == null) return 'Indique la durée de l’échauffement (1 à 120 min).';
    if (wm != null && (wm < 1 || wm > 120)) return 'La durée d’échauffement doit être entre 1 et 120 minutes.';
    return null;
  }

  Future<void> _save() async {
    final String? problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await api.saveProgram(_p);
      AppToast.show(_isEdit ? 'Programme modifié' : 'Programme créé');
      if (mounted) {
        setState(() => _dirty = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.pop(true);
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.friendly;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        final bool leave = await confirmDialog(context, title: 'Quitter sans enregistrer ?', message: 'Tes modifications seront perdues.', confirmLabel: 'Quitter', destructive: true);
        if (leave && context.mounted) {
          setState(() => _dirty = false);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.pop();
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isEdit ? 'MODIFIER LE PROGRAMME' : 'NOUVEAU PROGRAMME')),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_error != null) ...<Widget>[InlineMessage(_error!), const SizedBox(height: 10)],
                LoadingButton(label: _isEdit ? 'Enregistrer les modifications' : 'Créer le programme', loading: _saving, onPressed: _save, icon: Icons.check_rounded),
              ],
            ),
          ),
        ),
        body: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: <Widget>[
              TextFormField(
                initialValue: _p.name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nom du programme *', hintText: 'Ex. Force max — bas du corps'),
                onChanged: (String v) => _touch(() => _p.name = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: _p.description ?? '',
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Description (optionnel)'),
                onChanged: (String v) => _touch(() => _p.description = v),
              ),
              const SectionHeader('Échauffement'),
              AppCard(
                accent: AppColors.yellow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextFormField(
                      initialValue: _p.warmupDurationMinutes?.toString() ?? '',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Durée totale (min)', suffixText: 'min', helperText: 'Laisse vide s’il n’y a pas d’échauffement'),
                      onChanged: (String v) => _touch(() => _p.warmupDurationMinutes = parseInt(v)),
                    ),
                    const SizedBox(height: 8),
                    for (int i = 0; i < _p.warmup.length; i++)
                      ListTile(
                        key: ObjectKey(_p.warmup[i]),
                        contentPadding: EdgeInsets.zero,
                        title: Text(_p.warmup[i].title),
                        subtitle: Text(<String>[if (_p.warmup[i].sets != null) '${_p.warmup[i].sets} séries', if ((_p.warmup[i].reps ?? '').isNotEmpty) _p.warmup[i].reps!].join(' × ')),
                        onTap: () => _editWarmup(i),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            IconButton(tooltip: 'Monter', icon: const Icon(Icons.arrow_upward_rounded, size: 20), onPressed: i == 0 ? null : () => _move(_p.warmup, i, -1)),
                            IconButton(tooltip: 'Descendre', icon: const Icon(Icons.arrow_downward_rounded, size: 20), onPressed: i == _p.warmup.length - 1 ? null : () => _move(_p.warmup, i, 1)),
                            IconButton(tooltip: 'Supprimer', icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.red), onPressed: () => _touch(() => _p.warmup.removeAt(i))),
                          ],
                        ),
                      ),
                    TextButton.icon(onPressed: () => _editWarmup(null), icon: const Icon(Icons.add_rounded), label: const Text('Ajouter un exercice d’échauffement')),
                  ],
                ),
              ),
              const SectionHeader('Ateliers'),
              for (int i = 0; i < _p.blocks.length; i++) _blockCard(i),
              const SizedBox(height: 4),
              OutlinedButton.icon(onPressed: () => _touch(() => _p.blocks.add(ProgramBlock())), icon: const Icon(Icons.add_rounded), label: const Text('AJOUTER UN ATELIER')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _blockCard(int i) {
    final ProgramBlock b = _p.blocks[i];
    return Padding(
      key: ObjectKey(b),
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        accent: AppColors.red,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text('ATELIER ${i + 1}', style: AppText.display(20))),
                IconButton(tooltip: 'Monter l’atelier', icon: const Icon(Icons.arrow_upward_rounded, size: 20), onPressed: i == 0 ? null : () => _move(_p.blocks, i, -1)),
                IconButton(tooltip: 'Descendre l’atelier', icon: const Icon(Icons.arrow_downward_rounded, size: 20), onPressed: i == _p.blocks.length - 1 ? null : () => _move(_p.blocks, i, 1)),
                if (_p.blocks.length > 1) IconButton(tooltip: 'Supprimer l’atelier', icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.red), onPressed: () => _touch(() => _p.blocks.removeAt(i))),
              ],
            ),
            const SizedBox(height: 4),
            Text('MÉTHODE', style: AppText.overline()),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final BlockMethod m in BlockMethod.values)
                  ChoiceChip(
                    avatar: Icon(m.icon, size: 16, color: b.method == m ? AppColors.chalk : AppColors.steel),
                    label: Text(m.label),
                    selected: b.method == m,
                    showCheckmark: false,
                    selectedColor: AppColors.red.o(0.3),
                    onSelected: (bool on) => _touch(() => b.method = m),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            MutedText(b.method.description, size: 12),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    initialValue: b.label ?? '',
                    decoration: const InputDecoration(labelText: 'Nom (optionnel)'),
                    onChanged: (String v) => _touch(() => b.label = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    initialValue: b.recoveryTimeSeconds?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Récup fin (s)', suffixText: 's'),
                    onChanged: (String v) => _touch(() => b.recoveryTimeSeconds = parseInt(v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (b.exercises.isEmpty) const Padding(padding: EdgeInsets.only(bottom: 8), child: MutedText('Aucun exercice pour l’instant.')),
            for (int j = 0; j < b.exercises.length; j++)
              Container(
                key: ObjectKey(b.exercises[j]),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                child: InkWell(
                  onTap: () => _editExercise(b, j),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('${j + 1}. ${b.exercises[j].title}', style: AppText.display(16)),
                            const SizedBox(height: 6),
                            ExerciseTags(spec: b.exercises[j]),
                          ],
                        ),
                      ),
                      Column(
                        children: <Widget>[
                          IconButton(tooltip: 'Monter', visualDensity: VisualDensity.compact, icon: const Icon(Icons.arrow_upward_rounded, size: 18), onPressed: j == 0 ? null : () => _move(b.exercises, j, -1)),
                          IconButton(tooltip: 'Descendre', visualDensity: VisualDensity.compact, icon: const Icon(Icons.arrow_downward_rounded, size: 18), onPressed: j == b.exercises.length - 1 ? null : () => _move(b.exercises, j, 1)),
                        ],
                      ),
                      IconButton(tooltip: 'Supprimer l’exercice', icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.red), onPressed: () => _touch(() => b.exercises.removeAt(j))),
                    ],
                  ),
                ),
              ),
            TextButton.icon(onPressed: () => _addExercise(b), icon: const Icon(Icons.add_rounded), label: const Text('Ajouter un exercice')),
          ],
        ),
      ),
    );
  }
}

class _WarmupSheet extends StatefulWidget {
  const _WarmupSheet({this.initial});

  final WarmupItem? initial;

  @override
  State<_WarmupSheet> createState() => _WarmupSheetState();
}

class _WarmupSheetState extends State<_WarmupSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(text: widget.initial?.title ?? '');
  late final TextEditingController _sets = TextEditingController(text: widget.initial?.sets?.toString() ?? '');
  late final TextEditingController _reps = TextEditingController(text: widget.initial?.reps ?? '');
  late final TextEditingController _video = TextEditingController(text: widget.initial?.videoUrl ?? '');
  late final TextEditingController _consigne = TextEditingController(text: widget.initial?.consigne ?? '');

  @override
  void dispose() {
    _title.dispose();
    _sets.dispose();
    _reps.dispose();
    _video.dispose();
    _consigne.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(WarmupItem(title: _title.text.trim(), sets: parseInt(_sets.text), reps: _reps.text, videoUrl: _video.text, consigne: _consigne.text));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('EXERCICE D’ÉCHAUFFEMENT', style: AppText.display(22)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nom *'),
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
                    validator: (String? v) {
                      final String t = (v ?? '').trim();
                      if (t.isEmpty) return null;
                      final int? n = int.tryParse(t);
                      return (n == null || n < 1) ? 'Min. 1' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: _reps, decoration: const InputDecoration(labelText: 'Reps', hintText: '10 par côté'))),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _video, keyboardType: TextInputType.url, autocorrect: false, decoration: const InputDecoration(labelText: 'Lien vidéo', prefixIcon: Icon(Icons.play_circle_outline_rounded))),
            const SizedBox(height: 12),
            TextFormField(controller: _consigne, maxLength: 500, maxLines: 2, minLines: 1, decoration: const InputDecoration(labelText: 'Consigne')),
            const SizedBox(height: 8),
            LoadingButton(label: 'Enregistrer', onPressed: _save, icon: Icons.check_rounded),
          ],
        ),
      ),
    );
  }
}
