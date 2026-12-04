import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/player.dart';
import '../../../data/models/program.dart';
import '../../../data/repositories/charge_api.dart';
import '../../../state/toast.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';

/// Bibliothèque de programmes (modèles de séance) du préparateur.
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  List<Program> _programs = <Program>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ChargeApi api = context.read<ChargeApi>();
    try {
      final List<Program> p = await api.programs();
      if (!mounted) return;
      setState(() {
        _programs = p;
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

  Future<void> _edit(Program? p, {bool duplicate = false}) async {
    final Program? seed = p == null ? null : (duplicate ? p.copy(asNew: true, newName: '${p.name} (copie)') : p.copy());
    final Object? saved = await context.push<Object?>('/coach/programs/edit', extra: seed);
    if (saved == true) _load();
  }

  Future<void> _delete(Program p) async {
    final ChargeApi api = context.read<ChargeApi>();
    final bool ok = await confirmDialog(
      context,
      title: 'Supprimer « ${p.name} » ?',
      message: 'Les exercices déjà envoyés aux joueurs ne seront pas supprimés.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (!ok || p.id == null) return;
    try {
      await api.deleteProgram(p.id!);
      if (!mounted) return;
      setState(() => _programs = _programs.where((Program x) => x.id != p.id).toList());
      AppToast.show('Programme supprimé');
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  Future<void> _resend(Program p) async {
    final ChargeApi api = context.read<ChargeApi>();
    final bool ok = await confirmDialog(
      context,
      title: 'Renvoyer aux joueurs ?',
      message: 'La version actuelle de « ${p.name} » sera renvoyée à tous les joueurs qui l’avaient déjà reçue.',
      confirmLabel: 'Renvoyer',
    );
    if (!ok || p.id == null) return;
    try {
      final AssignResult r = await api.resendProgram(p.id!);
      AppToast.show('Programme renvoyé à ${r.playersCount} joueur(s)');
    } on ApiException catch (e) {
      AppToast.error(e.statusCode == 400 || e.statusCode == 404 ? 'Ce programme n’a encore été assigné à personne.' : e.friendly);
    }
  }

  Future<void> _assign(Program p) async {
    final bool? done = await showAppSheet<bool>(context, builder: (BuildContext ctx) => _AssignSheet(program: p));
    if (done == true) AppToast.show('Programme assigné');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PROGRAMMES')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(null),
        backgroundColor: AppColors.red,
        foregroundColor: AppColors.chalk,
        icon: const Icon(Icons.add_rounded),
        label: Text('PROGRAMME', style: AppText.display(15, letterSpacing: 1)),
      ),
      body: _loading
          ? const SkeletonList()
          : _error != null
              ? ErrorState(message: _error!, onRetry: () {
                  setState(() => _loading = true);
                  _load();
                })
              : _programs.isEmpty
                  ? EmptyState(
                      icon: Icons.view_agenda_outlined,
                      title: 'Aucun programme',
                      message: 'Crée une séance type (ateliers, super sets, circuits…) puis assigne-la à tes joueurs en un geste.',
                      action: FilledButton.icon(onPressed: () => _edit(null), icon: const Icon(Icons.add_rounded), label: const Text('CRÉER UN PROGRAMME')),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ResponsiveCenter(
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          children: <Widget>[for (final Program p in _programs) Padding(padding: const EdgeInsets.only(bottom: 12), child: _card(p))],
                        ),
                      ),
                    ),
    );
  }

  Widget _card(Program p) {
    final Set<String> methods = p.blocks.map((ProgramBlock b) => b.method.label).toSet();
    return AppCard(
      accent: AppColors.blue,
      onTap: () => _edit(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(p.name.toUpperCase(), style: AppText.display(20))),
              PopupMenuButton<String>(
                tooltip: 'Actions',
                color: AppColors.surfaceAlt,
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.steel),
                onSelected: (String v) {
                  switch (v) {
                    case 'edit':
                      _edit(p);
                    case 'dup':
                      _edit(p, duplicate: true);
                    case 'resend':
                      _resend(p);
                    case 'delete':
                      _delete(p);
                  }
                },
                itemBuilder: (BuildContext c) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: 'edit', child: Text('Modifier')),
                  PopupMenuItem<String>(value: 'dup', child: Text('Dupliquer')),
                  PopupMenuItem<String>(value: 'resend', child: Text('Renvoyer aux joueurs')),
                  PopupMenuDivider(),
                  PopupMenuItem<String>(value: 'delete', child: Text('Supprimer', style: TextStyle(color: AppColors.red))),
                ],
              ),
            ],
          ),
          if ((p.description ?? '').isNotEmpty) ...<Widget>[const SizedBox(height: 2), MutedText(p.description!)],
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              Tag('${p.blocks.length} atelier${p.blocks.length > 1 ? 's' : ''}', icon: Icons.view_agenda_rounded, color: AppColors.chalk),
              Tag('${p.exerciseCount} exercices', icon: Icons.fitness_center_rounded, color: AppColors.chalk),
              if (p.warmupDurationMinutes != null) Tag('Échauffement ${p.warmupDurationMinutes} min', icon: Icons.whatshot_rounded, color: AppColors.yellow),
              for (final String m in methods) Tag(m, color: AppColors.blueText),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(onPressed: () => _assign(p), icon: const Icon(Icons.send_rounded, size: 18), label: const Text('ASSIGNER À DES JOUEURS')),
          ),
        ],
      ),
    );
  }
}

class _AssignSheet extends StatefulWidget {
  const _AssignSheet({required this.program});

  final Program program;

  @override
  State<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends State<_AssignSheet> {
  List<Player> _players = <Player>[];
  final Set<int> _selected = <int>{};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ChargeApi api = context.read<ChargeApi>();
    try {
      final List<Player> p = await api.players();
      if (mounted) {
        setState(() {
          _players = p;
          _loading = false;
        });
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

  Future<void> _confirm() async {
    final ChargeApi api = context.read<ChargeApi>();
    setState(() => _saving = true);
    try {
      await api.assignProgram(widget.program.id!, _selected.toList());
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
    final bool all = _players.isNotEmpty && _selected.length == _players.length;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('ASSIGNER', style: AppText.overline(color: AppColors.blueText)),
            Text(widget.program.name, style: AppText.display(22)),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            else if (_players.isEmpty)
              const Padding(padding: EdgeInsets.all(16), child: MutedText('Aucun joueur dans ton effectif pour le moment.'))
            else ...<Widget>[
              CheckboxListTile(
                value: all,
                onChanged: (bool? v) => setState(() {
                  if (v == true) {
                    _selected.addAll(_players.map((Player p) => p.id));
                  } else {
                    _selected.clear();
                  }
                }),
                title: const Text('Tout l’effectif'),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              const Divider(),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    for (final Player p in _players)
                      CheckboxListTile(
                        value: _selected.contains(p.id),
                        onChanged: (bool? v) => setState(() => v == true ? _selected.add(p.id) : _selected.remove(p.id)),
                        title: Text(p.fullName),
                        subtitle: (p.poste ?? '').isEmpty ? null : Text(p.poste!),
                        secondary: Avatar(p.initials, size: 36),
                        controlAffinity: ListTileControlAffinity.trailing,
                        contentPadding: EdgeInsets.zero,
                      ),
                  ],
                ),
              ),
            ],
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: AppText.body(13, color: AppColors.red))),
            const SizedBox(height: 12),
            LoadingButton(
              label: _selected.isEmpty ? 'Choisis au moins un joueur' : 'Assigner à ${_selected.length} joueur${_selected.length > 1 ? 's' : ''}',
              loading: _saving,
              onPressed: _selected.isEmpty ? null : _confirm,
              icon: Icons.send_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
