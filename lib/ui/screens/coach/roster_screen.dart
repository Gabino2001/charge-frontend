import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/player.dart';
import '../../../data/repositories/charge_api.dart';
import '../../../state/auth_controller.dart';
import '../../../state/notifications_controller.dart';
import '../../../state/toast.dart';
import '../../widgets/badges.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';

/// Effectif du préparateur : les joueurs qui demandent de l'attention remontent en premier.
class RosterScreen extends StatefulWidget {
  const RosterScreen({super.key});

  @override
  State<RosterScreen> createState() => _RosterScreenState();
}

class _RosterScreenState extends State<RosterScreen> {
  List<Player> _players = <Player>[];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ChargeApi api = context.read<ChargeApi>();
    try {
      final List<Player> p = await api.players();
      if (!mounted) return;
      setState(() {
        _players = p;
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

  Future<void> _addPlayer() async {
    final bool? created = await showAppSheet<bool>(context, builder: (BuildContext ctx) => const _AddPlayerSheet());
    if (created == true) {
      AppToast.show('Joueur ajouté');
      _load();
    }
  }

  Future<void> _delete(Player p) async {
    final ChargeApi api = context.read<ChargeApi>();
    final bool ok = await confirmDialog(
      context,
      title: 'Supprimer ${p.fullName} ?',
      message: 'Son compte et tout son historique (séances, fiche, objectifs) seront supprimés. Cette action est définitive.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (!ok) return;
    try {
      await api.deletePlayer(p.id);
      if (!mounted) return;
      setState(() => _players = _players.where((Player x) => x.id != p.id).toList());
      AppToast.show('Joueur supprimé');
    } on ApiException catch (e) {
      AppToast.error(e.friendly);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int unread = context.watch<NotificationsController>().unread;
    final List<Player> sorted = <Player>[..._players]..sort((Player a, Player b) => b.attentionScore.compareTo(a.attentionScore));
    final String q = _query.trim().toLowerCase();
    final List<Player> shown = q.isEmpty ? sorted : sorted.where((Player p) => p.fullName.toLowerCase().contains(q) || (p.poste ?? '').toLowerCase().contains(q)).toList();
    final int alerts = _players.where((Player p) => p.hasActiveAlerts).length;
    final int missing = _players.where((Player p) => !p.wellnessSubmittedToday).length;
    final String first = Fmt.firstName(context.read<AuthController>().fullName);

    return Scaffold(
      appBar: AppBar(
        title: const Text('EFFECTIF'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push('/coach/notifications'),
            icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), backgroundColor: AppColors.red, child: const Icon(Icons.notifications_none_rounded)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPlayer,
        backgroundColor: AppColors.red,
        foregroundColor: AppColors.chalk,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text('JOUEUR', style: AppText.display(15, letterSpacing: 1)),
      ),
      body: _loading
          ? const SkeletonList(count: 5)
          : _error != null
              ? ErrorState(message: _error!, onRetry: () {
                  setState(() => _loading = true);
                  _load();
                })
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ResponsiveCenter(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      children: <Widget>[
                        Text('${Fmt.greeting()}${first.isEmpty ? '' : ' $first'}'.toUpperCase(), style: AppText.display(26)),
                        const SizedBox(height: 14),
                        Row(
                          children: <Widget>[
                            Expanded(child: _Summary(label: 'JOUEURS', value: '${_players.length}', color: AppColors.blueText, icon: Icons.groups_rounded)),
                            const SizedBox(width: 10),
                            Expanded(child: _Summary(label: 'ALERTES', value: '$alerts', color: alerts > 0 ? AppColors.red : AppColors.steel, icon: Icons.warning_amber_rounded)),
                            const SizedBox(width: 10),
                            Expanded(child: _Summary(label: 'SANS CHECK-IN', value: '$missing', color: missing > 0 ? AppColors.yellow : AppColors.steel, icon: Icons.favorite_border_rounded)),
                          ],
                        ),
                        if (_players.length > 5) ...<Widget>[
                          const SizedBox(height: 14),
                          TextField(
                            onChanged: (String v) => setState(() => _query = v),
                            decoration: const InputDecoration(hintText: 'Rechercher un joueur ou un poste', prefixIcon: Icon(Icons.search_rounded)),
                          ),
                        ],
                        const SectionHeader('Par priorité'),
                        if (_players.isEmpty)
                          SizedBox(
                            height: 340,
                            child: EmptyState(
                              icon: Icons.groups_outlined,
                              title: 'Ton effectif est vide',
                              message: 'Ajoute ton premier joueur : il recevra un compte pour accéder à ses séances.',
                              action: FilledButton.icon(onPressed: _addPlayer, icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('AJOUTER UN JOUEUR')),
                            ),
                          )
                        else if (shown.isEmpty)
                          const SizedBox(height: 200, child: EmptyState(icon: Icons.search_off_rounded, title: 'Aucun résultat'))
                        else
                          for (final Player p in shown) Padding(padding: const EdgeInsets.only(bottom: 10), child: _PlayerTile(player: p, onDelete: () => _delete(p))),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value, required this.color, required this.icon});

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(value, style: AppText.mono(26, color: color)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.overline()),
        ],
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({required this.player, required this.onDelete});

  final Player player;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final Player p = player;
    final Color accent = p.hasActiveAlerts || p.acwrZone == AcwrZone.highRisk
        ? AppColors.red
        : (p.acwrZone == AcwrZone.elevated || !p.wellnessSubmittedToday ? AppColors.yellow : AppColors.green);
    return AppCard(
      accent: accent,
      onTap: () => context.push('/coach/players/${p.id}'),
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      child: Row(
        children: <Widget>[
          Avatar(p.initials),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(p.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.display(18)),
                if ((p.poste ?? '').isNotEmpty) Text(p.poste!, style: AppText.body(12, color: AppColors.steel)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (p.hasActiveAlerts) const Tag('Alerte', icon: Icons.warning_amber_rounded, color: AppColors.red, filled: true),
                    if (!p.wellnessSubmittedToday) const Tag('Check-in manquant', icon: Icons.favorite_border_rounded, color: AppColors.yellow),
                    AcwrBadge(zone: p.acwrZone, ratio: p.acwrRatio, compact: true),
                  ],
                ),
                if (p.exercisesTotal > 0) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(child: ProgressBar(value: p.progress, height: 6)),
                      const SizedBox(width: 10),
                      Text('${p.exercisesDone}/${p.exercisesTotal}', style: AppText.mono(11, color: AppColors.steel, weight: FontWeight.w400)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Plus d’actions',
            color: AppColors.surfaceAlt,
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.steel),
            onSelected: (String v) {
              if (v == 'delete') onDelete();
            },
            itemBuilder: (BuildContext c) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'delete', child: Text('Supprimer le joueur', style: TextStyle(color: AppColors.red))),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddPlayerSheet extends StatefulWidget {
  const _AddPlayerSheet();

  @override
  State<_AddPlayerSheet> createState() => _AddPlayerSheetState();
}

class _AddPlayerSheetState extends State<_AddPlayerSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _poste = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _poste.dispose();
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
      await api.createPlayer(fullName: _name.text.trim(), email: _email.text.trim(), password: _password.text, poste: _poste.text);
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('NOUVEAU JOUEUR', style: AppText.display(24)),
            const SizedBox(height: 4),
            Text('Communique-lui ensuite son email et son mot de passe temporaire.', style: AppText.body(13, color: AppColors.steel)),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nom complet', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (String? v) => (v ?? '').trim().isEmpty ? 'Saisis le nom du joueur.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: (String? v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Saisis un email valide.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Mot de passe temporaire', helperText: '8 caractères minimum', prefixIcon: Icon(Icons.lock_outline_rounded)),
              validator: (String? v) => (v ?? '').length < 8 ? 'Au moins 8 caractères.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _poste,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(labelText: 'Poste (optionnel)', prefixIcon: Icon(Icons.sports_rounded)),
            ),
            if (_error != null) ...<Widget>[const SizedBox(height: 14), InlineMessage(_error!)],
            const SizedBox(height: 20),
            LoadingButton(label: 'Ajouter le joueur', loading: _saving, onPressed: _submit, icon: Icons.person_add_alt_1_rounded),
          ],
        ),
      ),
    );
  }
}
