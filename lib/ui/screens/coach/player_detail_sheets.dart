import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/health.dart';
import '../../../data/repositories/charge_api.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';

/// Base commune des feuilles de saisie : titre, champs, erreur, bouton d'envoi.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.children, required this.submitLabel, required this.onSubmit, required this.saving, this.error, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String submitLabel;
  final VoidCallback onSubmit;
  final bool saving;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title.toUpperCase(), style: AppText.display(22)),
          if (subtitle != null) ...<Widget>[const SizedBox(height: 4), Text(subtitle!, style: AppText.body(13, color: AppColors.steel, height: 1.4))],
          const SizedBox(height: 16),
          ...children,
          if (error != null) ...<Widget>[const SizedBox(height: 14), InlineMessage(error!)],
          const SizedBox(height: 18),
          LoadingButton(label: submitLabel, loading: saving, onPressed: onSubmit, icon: Icons.check_rounded),
        ],
      ),
    );
  }
}

Future<DateTime?> _pickDate(BuildContext context, {DateTime? initial, DateTime? first, DateTime? last}) {
  final DateTime now = DateTime.now();
  return showDatePicker(
    context: context,
    initialDate: initial ?? now,
    firstDate: first ?? DateTime(now.year - 1),
    lastDate: last ?? DateTime(now.year + 3),
    locale: const Locale('fr', 'FR'),
  );
}

// ------------------------------------------------------------------ Placement d'un exercice

class ExercisePlacement {
  ExercisePlacement({required this.date, required this.method, required this.blockIndex, required this.blockRecovery});

  final String date;
  final BlockMethod method;
  final int? blockIndex;
  final int? blockRecovery;
}

/// Où et quand l'exercice est envoyé : date, méthode du bloc, numéro d'atelier, récupération de fin d'atelier.
Future<ExercisePlacement?> showPlacementSheet(BuildContext context, {ExercisePlacement? initial}) {
  return showAppSheet<ExercisePlacement>(context, builder: (BuildContext ctx) => _PlacementSheet(initial: initial));
}

class _PlacementSheet extends StatefulWidget {
  const _PlacementSheet({this.initial});

  final ExercisePlacement? initial;

  @override
  State<_PlacementSheet> createState() => _PlacementSheetState();
}

class _PlacementSheetState extends State<_PlacementSheet> {
  late String _date = widget.initial?.date ?? Fmt.today();
  late BlockMethod _method = widget.initial?.method ?? BlockMethod.circuit;
  late final TextEditingController _block = TextEditingController(text: widget.initial?.blockIndex?.toString() ?? '1');
  late final TextEditingController _rest = TextEditingController(text: widget.initial?.blockRecovery?.toString() ?? '');

  @override
  void dispose() {
    _block.dispose();
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Placement',
      subtitle: 'Les exercices d’un même numéro d’atelier sont enchaînés ensemble.',
      submitLabel: 'Envoyer au joueur',
      saving: false,
      onSubmit: () => Navigator.of(context).pop(ExercisePlacement(date: _date, method: _method, blockIndex: parseInt(_block.text), blockRecovery: parseInt(_rest.text))),
      children: <Widget>[
        InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          onTap: () async {
            final DateTime? d = await _pickDate(context, initial: Fmt.parseDate(_date));
            if (d != null) setState(() => _date = Fmt.isoDate(d));
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Date de la séance', prefixIcon: Icon(Icons.event_rounded)),
            child: Text(Fmt.dayYear(_date), style: AppText.body(15)),
          ),
        ),
        const SizedBox(height: 14),
        Text('MÉTHODE DU BLOC', style: AppText.overline()),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final BlockMethod m in BlockMethod.values)
              ChoiceChip(label: Text(m.label), avatar: Icon(m.icon, size: 16), selected: _method == m, showCheckmark: false, selectedColor: AppColors.red.o(0.3), onSelected: (bool on) => setState(() => _method = m)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(child: TextField(controller: _block, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'N° d’atelier'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _rest, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Récup fin (s)', suffixText: 's'))),
          ],
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Fiche 1RM

/// Nouveau test de 1RM (poids × reps) pour un joueur. Renvoie true si enregistré.
Future<bool?> showFicheTestSheet(BuildContext context, {required int playerId, FicheEntry? editing, List<String> knownNames = const <String>[]}) {
  return showAppSheet<bool>(context, builder: (BuildContext ctx) => _FicheTestSheet(playerId: playerId, editing: editing, knownNames: knownNames));
}

class _FicheTestSheet extends StatefulWidget {
  const _FicheTestSheet({required this.playerId, this.editing, required this.knownNames});

  final int playerId;
  final FicheEntry? editing;
  final List<String> knownNames;

  @override
  State<_FicheTestSheet> createState() => _FicheTestSheetState();
}

class _FicheTestSheetState extends State<_FicheTestSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.editing?.exerciseName ?? '');
  late final TextEditingController _weight = TextEditingController(text: widget.editing == null ? '' : Fmt.kg(widget.editing!.weight).replaceAll(',', '.'));
  late final TextEditingController _reps = TextEditingController(text: widget.editing?.reps.toString() ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.editing == null) {
        await api.addFicheEntry(widget.playerId, exerciseName: _name.text, weight: parseDouble(_weight.text)!, reps: parseInt(_reps.text)!);
      } else {
        await api.updateFicheEntry(widget.editing!.id, weight: parseDouble(_weight.text)!, reps: parseInt(_reps.text)!);
      }
      if (mounted) Navigator.of(context).pop(true);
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
    final bool edit = widget.editing != null;
    return Form(
      key: _form,
      child: _SheetFrame(
        title: edit ? 'Corriger le test' : 'Nouveau test de force',
        subtitle: 'Un seul test (poids × répétitions) suffit : le 1RM et le tableau de charges sont calculés automatiquement.',
        submitLabel: edit ? 'Enregistrer' : 'Calculer les charges',
        saving: _saving,
        error: _error,
        onSubmit: _submit,
        children: <Widget>[
          if (edit)
            InputDecorator(decoration: const InputDecoration(labelText: 'Exercice'), child: Text(widget.editing!.exerciseName, style: AppText.body(15)))
          else
            Autocomplete<String>(
              initialValue: TextEditingValue(text: _name.text),
              optionsBuilder: (TextEditingValue v) => widget.knownNames.where((String n) => n.toLowerCase().contains(v.text.toLowerCase())),
              onSelected: (String v) => _name.text = v,
              fieldViewBuilder: (BuildContext c, TextEditingController ctrl, FocusNode focus, VoidCallback onSubmit) => TextFormField(
                controller: ctrl,
                focusNode: focus,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Exercice *', hintText: 'Ex. Squat arrière'),
                onChanged: (String v) => _name.text = v,
                validator: (String? v) => (v ?? '').trim().isEmpty ? 'Nom de l’exercice requis.' : null,
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Poids (kg)', suffixText: 'kg'),
                  validator: (String? v) => (parseDouble(v) ?? 0) <= 0 ? 'Poids > 0' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _reps,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Répétitions'),
                  validator: (String? v) => (parseInt(v) ?? 0) <= 0 ? 'Reps > 0' : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Blessure

Future<bool?> showInjurySheet(BuildContext context, {required int playerId}) {
  return showAppSheet<bool>(context, builder: (BuildContext ctx) => _InjurySheet(playerId: playerId));
}

class _InjurySheet extends StatefulWidget {
  const _InjurySheet({required this.playerId});

  final int playerId;

  @override
  State<_InjurySheet> createState() => _InjurySheetState();
}

class _InjurySheetState extends State<_InjurySheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _desc = TextEditingController();
  String _start = Fmt.today();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await api.createInjury(widget.playerId, title: _title.text, description: _desc.text, startDate: _start);
      if (mounted) Navigator.of(context).pop(true);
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
    return Form(
      key: _form,
      child: _SheetFrame(
        title: 'Déclarer une blessure',
        submitLabel: 'Enregistrer',
        saving: _saving,
        error: _error,
        onSubmit: _submit,
        children: <Widget>[
          TextFormField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Blessure *', hintText: 'Ex. Entorse de la cheville'),
            validator: (String? v) => (v ?? '').trim().isEmpty ? 'Décris la blessure.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _desc, maxLines: 3, minLines: 2, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Détails (optionnel)')),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            onTap: () async {
              final DateTime? d = await _pickDate(context, initial: Fmt.parseDate(_start), last: DateTime.now());
              if (d != null) setState(() => _start = Fmt.isoDate(d));
            },
            child: InputDecorator(decoration: const InputDecoration(labelText: 'Date de début', prefixIcon: Icon(Icons.event_rounded)), child: Text(Fmt.dayYear(_start), style: AppText.body(15))),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Objectif

Future<bool?> showGoalSheet(BuildContext context, {required int playerId, List<String> knownNames = const <String>[]}) {
  return showAppSheet<bool>(context, builder: (BuildContext ctx) => _GoalSheet(playerId: playerId, knownNames: knownNames));
}

class _GoalSheet extends StatefulWidget {
  const _GoalSheet({required this.playerId, required this.knownNames});

  final int playerId;
  final List<String> knownNames;

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _target = TextEditingController();
  String? _date;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await api.createGoal(widget.playerId, exerciseName: _name.text, target: parseDouble(_target.text)!, targetDate: _date);
      if (mounted) Navigator.of(context).pop(true);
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
    return Form(
      key: _form,
      child: _SheetFrame(
        title: 'Fixer un objectif',
        subtitle: 'Un 1RM à atteindre sur un exercice, avec une échéance optionnelle.',
        submitLabel: 'Fixer l’objectif',
        saving: _saving,
        error: _error,
        onSubmit: _submit,
        children: <Widget>[
          Autocomplete<String>(
            optionsBuilder: (TextEditingValue v) => widget.knownNames.where((String n) => n.toLowerCase().contains(v.text.toLowerCase())),
            onSelected: (String v) => _name.text = v,
            fieldViewBuilder: (BuildContext c, TextEditingController ctrl, FocusNode focus, VoidCallback onSubmit) => TextFormField(
              controller: ctrl,
              focusNode: focus,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Exercice *'),
              onChanged: (String v) => _name.text = v,
              validator: (String? v) => (v ?? '').trim().isEmpty ? 'Nom de l’exercice requis.' : null,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '1RM visé (kg) *', suffixText: 'kg'),
            validator: (String? v) => (parseDouble(v) ?? 0) <= 0 ? 'Indique un poids > 0' : null,
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            onTap: () async {
              final DateTime? d = await _pickDate(context, initial: DateTime.now().add(const Duration(days: 60)), first: DateTime.now());
              if (d != null) setState(() => _date = Fmt.isoDate(d));
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Échéance (optionnel)',
                prefixIcon: const Icon(Icons.flag_outlined),
                suffixIcon: _date == null ? null : IconButton(tooltip: 'Effacer', icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _date = null)),
              ),
              child: Text(_date == null ? 'Aucune' : Fmt.dayYear(_date), style: AppText.body(15)),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Échauffement d'une séance

Future<bool?> showWarmupSheet(BuildContext context, {required int sessionId, String? videoUrl, int? minutes}) {
  return showAppSheet<bool>(context, builder: (BuildContext ctx) => _SessionWarmupSheet(sessionId: sessionId, videoUrl: videoUrl, minutes: minutes));
}

class _SessionWarmupSheet extends StatefulWidget {
  const _SessionWarmupSheet({required this.sessionId, this.videoUrl, this.minutes});

  final int sessionId;
  final String? videoUrl;
  final int? minutes;

  @override
  State<_SessionWarmupSheet> createState() => _SessionWarmupSheetState();
}

class _SessionWarmupSheetState extends State<_SessionWarmupSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _url = TextEditingController(text: widget.videoUrl ?? '');
  late final TextEditingController _min = TextEditingController(text: widget.minutes?.toString() ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _min.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await api.updateWarmup(widget.sessionId, videoUrl: _url.text.trim().isEmpty ? null : _url.text.trim(), durationMinutes: parseInt(_min.text));
      if (mounted) Navigator.of(context).pop(true);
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
    return Form(
      key: _form,
      child: _SheetFrame(
        title: 'Échauffement de la séance',
        submitLabel: 'Enregistrer',
        saving: _saving,
        error: _error,
        onSubmit: _submit,
        children: <Widget>[
          TextFormField(controller: _url, keyboardType: TextInputType.url, autocorrect: false, decoration: const InputDecoration(labelText: 'Lien vidéo', prefixIcon: Icon(Icons.play_circle_outline_rounded))),
          const SizedBox(height: 12),
          TextFormField(
            controller: _min,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Durée totale (15 à 180 min)', suffixText: 'min'),
            validator: (String? v) {
              final String t = (v ?? '').trim();
              if (t.isEmpty) return null;
              final int? n = int.tryParse(t);
              return (n == null || n < 15 || n > 180) ? 'Entre 15 et 180 minutes.' : null;
            },
          ),
        ],
      ),
    );
  }
}
