import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/pdf_export.dart';
import '../../../data/models/health.dart';
import '../../../data/repositories/charge_api.dart';
import '../../../state/auth_controller.dart';
import '../../../state/toast.dart';
import '../../widgets/common.dart';
import '../../widgets/fiche_widgets.dart';

/// « Ma fiche » : 1RM calculés, tableau de charges et objectifs fixés par le préparateur.
class PlayerFicheScreen extends StatefulWidget {
  const PlayerFicheScreen({super.key});

  @override
  State<PlayerFicheScreen> createState() => _PlayerFicheScreenState();
}

class _PlayerFicheScreenState extends State<PlayerFicheScreen> {
  List<FicheEntry> _fiche = <FicheEntry>[];
  List<Goal> _goals = <Goal>[];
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
      final List<dynamic> r = await Future.wait<dynamic>(<Future<dynamic>>[api.myFiche(), api.myGoals()]);
      if (!mounted) return;
      setState(() {
        _fiche = r[0] as List<FicheEntry>;
        _goals = r[1] as List<Goal>;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MA FICHE'),
        actions: <Widget>[
          if (_fiche.isNotEmpty)
            IconButton(
              tooltip: 'Exporter en PDF',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () async {
                try {
                  await shareFichePdf(fullName: context.read<AuthController>().fullName, fiche: _fiche);
                } catch (_) {
                  AppToast.error('Impossible de créer le PDF.');
                }
              },
            ),
        ],
      ),
      body: _loading
          ? const SkeletonList()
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      children: <Widget>[
                        if (_fiche.isEmpty)
                          const SizedBox(
                            height: 360,
                            child: EmptyState(
                              icon: Icons.calculate_outlined,
                              title: 'Pas encore de test',
                              message: 'Ton préparateur saisira un test (poids × répétitions) et ton 1RM ainsi que ton tableau de charges apparaîtront ici.',
                            ),
                          ),
                        for (final FicheEntry f in _fiche) Padding(padding: const EdgeInsets.only(bottom: 12), child: FicheCard(entry: f)),
                        if (_goals.isNotEmpty) ...<Widget>[
                          const SectionHeader('Mes objectifs'),
                          for (final Goal g in _goals) Padding(padding: const EdgeInsets.only(bottom: 12), child: GoalCard(goal: g)),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }
}
