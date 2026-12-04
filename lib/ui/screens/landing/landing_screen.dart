import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/common.dart';

/// Page d'accueil publique : la barre qui se charge de disques, les fonctionnalités, les deux rôles.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: ResponsiveCenter(
                maxWidth: 920,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _TopBar(),
                      const SizedBox(height: 28),
                      const _Hero(),
                      const SizedBox(height: 56),
                      Text('FONCTIONNALITÉS', style: AppText.overline(color: AppColors.yellow)),
                      const SizedBox(height: 8),
                      Text('TOUT CE QU’IL FAUT,\nRIEN DE PLUS.', style: AppText.display(28, height: 1.15)),
                      const SizedBox(height: 20),
                      const _Features(),
                      const SizedBox(height: 56),
                      const _Roles(),
                      const SizedBox(height: 48),
                      const _FinalCta(),
                      const SizedBox(height: 32),
                      Center(child: Text('© CHARGE. — Suivi de préparation physique', style: AppText.body(12, color: AppColors.steel))),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Row(
        children: <Widget>[
          const Brand(size: 24),
          const Spacer(),
          TextButton(onPressed: () => context.go('/login'), child: const Text('Se connecter')),
        ],
      ),
    );
  }
}

class _Hero extends StatefulWidget {
  const _Hero();

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Respecte le réglage « réduire les animations » du système.
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bc) {
        final bool wide = bc.maxWidth > 720;
        final Widget text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('POUR PRÉPARATEURS PHYSIQUES & ATHLÈTES', style: AppText.overline(color: AppColors.yellow)),
            const SizedBox(height: 14),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: 'CHAQUE CHARGE\n', style: AppText.display(wide ? 56 : 42, height: 1.05, letterSpacing: 0.4)),
                  TextSpan(text: 'COMPTE.', style: AppText.display(wide ? 56 : 42, color: AppColors.red, height: 1.05, letterSpacing: 0.4)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'CHARGE. remplace le carnet, le tableur et les messages WhatsApp : programme les séances, calcule le 1RM et lis le ressenti de chaque joueur — atelier par atelier.',
              style: AppText.body(16, color: AppColors.steel, height: 1.55),
            ),
            const SizedBox(height: 26),
            LoadingButton(label: 'Créer mon compte coach', onPressed: () => context.go('/register'), icon: Icons.arrow_forward_rounded),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(onPressed: () => context.go('/login'), child: const Text('J’AI DÉJÀ UN COMPTE')),
            ),
          ],
        );
        final Widget barbell = _Barbell(animation: _c);
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(child: text),
              const SizedBox(width: 40),
              Expanded(child: barbell),
            ],
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[text, const SizedBox(height: 32), barbell]);
      },
    );
  }
}

/// La signature visuelle : la barre se charge de disques, le compteur monte jusqu'à 160 kg.
class _Barbell extends StatelessWidget {
  const _Barbell({required this.animation});

  final Animation<double> animation;

  static const List<(double, Color, String)> _plates = <(double, Color, String)>[
    (60, AppColors.red, '25'),
    (54, AppColors.blue, '20'),
    (48, AppColors.yellow, '15'),
    (42, AppColors.green, '10'),
  ];

  Widget _plate(int index, (double, Color, String) p) {
    final double start = index * 0.14;
    final double end = (start + 0.45).clamp(0.0, 1.0);
    final Animation<double> scale = CurvedAnimation(parent: animation, curve: Interval(start, end, curve: Curves.easeOutBack));
    final Animation<double> fade = CurvedAnimation(parent: animation, curve: Interval(start, end, curve: Curves.easeOut));
    return FadeTransition(
      opacity: fade,
      child: ScaleTransition(
        scale: scale,
        child: Container(
          width: p.$1,
          height: p.$1,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.$2.o(0.15),
            border: Border.all(color: p.$2, width: 4),
          ),
          child: Text(p.$3, style: AppText.mono(12, color: p.$2)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Disques de l'extérieur vers la barre : 25, 20, 15, 10 | barre | 10, 15, 20, 25 (animés du centre vers l'extérieur).
    final List<Widget> left = <Widget>[for (int i = 0; i < _plates.length; i++) _plate(_plates.length - 1 - i, _plates[i])];
    final List<Widget> right = <Widget>[for (int i = _plates.length - 1; i >= 0; i--) _plate(_plates.length - 1 - i, _plates[i])];

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
      child: Column(
        children: <Widget>[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                ...left,
                Container(width: 56, height: 8, decoration: BoxDecoration(color: AppColors.steel.o(0.4), borderRadius: BorderRadius.circular(4))),
                ...right,
              ],
            ),
          ),
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: animation,
            builder: (BuildContext context, Widget? child) {
              final int kg = (160 * Curves.easeOut.transform(animation.value)).round();
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text('$kg', style: AppText.mono(44)),
                  const SizedBox(width: 8),
                  Text('KG', style: AppText.display(18, color: AppColors.steel)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Features extends StatelessWidget {
  const _Features();

  static const List<(String, Color, String, String, IconData)> _items = <(String, Color, String, String, IconData)>[
    ('01', AppColors.red, 'Programmation par ateliers', 'Super sets, circuits, clusters, contrastes : chaque bloc a sa méthode, ses temps de récupération et ses vidéos de démo.', Icons.view_agenda_rounded),
    ('02', AppColors.blue, '1RM automatique', 'Un seul test (poids × reps) et le tableau de charges de 0 à 100 % se calcule tout seul. Les charges se suggèrent en %RM.', Icons.calculate_rounded),
    ('03', AppColors.yellow, 'Bien-être avant tout', 'Un questionnaire quotidien débloque la séance : sommeil, fatigue, douleurs, stress. Les alertes remontent au coach.', Icons.favorite_rounded),
    ('04', AppColors.green, 'Ressenti & charge', 'RPE par exercice et par séance, ratio de charge aiguë/chronique (ACWR), courbes pour repérer la fatigue avant la blessure.', Icons.show_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bc) {
        final int cols = bc.maxWidth > 700 ? 2 : 1;
        const double gap = 12;
        final double w = (bc.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final (String, Color, String, String, IconData) f in _items)
              SizedBox(
                width: w,
                child: AppCard(
                  accent: f.$2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(f.$1, style: AppText.mono(13, color: f.$2)),
                          const Spacer(),
                          Icon(f.$5, color: f.$2, size: 22),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(f.$3, style: AppText.display(20)),
                      const SizedBox(height: 8),
                      Text(f.$4, style: AppText.body(14, color: AppColors.steel, height: 1.5)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Roles extends StatelessWidget {
  const _Roles();

  Widget _role(String title, Color color, IconData icon, List<String> points) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color.o(0.16), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Text(title.toUpperCase(), style: AppText.display(22)),
            ],
          ),
          const SizedBox(height: 16),
          for (final String p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.check_rounded, size: 18, color: color),
                  const SizedBox(width: 10),
                  Expanded(child: Text(p, style: AppText.body(14, color: AppColors.chalk, height: 1.4))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bc) {
        final Widget coach = _role('Côté coach', AppColors.red, Icons.assignment_ind_rounded, const <String>[
          'Un effectif trié par priorité : alertes et fatigue en premier',
          'Programmes réutilisables, assignés en un geste',
          'Fiche 1RM, objectifs, blessures et export PDF',
        ]);
        final Widget player = _role('Côté joueur', AppColors.blue, Icons.sports_gymnastics_rounded, const <String>[
          'Une séance guidée atelier par atelier, avec minuteur de récup',
          'Charges calculées pour toi, disques à charger affichés',
          'Ton ressenti noté en deux secondes',
        ]);
        if (bc.maxWidth > 700) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[Expanded(child: coach), const SizedBox(width: 12), Expanded(child: player)]);
        }
        return Column(children: <Widget>[coach, const SizedBox(height: 12), player]);
      },
    );
  }
}

class _FinalCta extends StatelessWidget {
  const _FinalCta();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surfaceAlt,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: <Widget>[
          Text('PRÊT À CHARGER LA BARRE ?', textAlign: TextAlign.center, style: AppText.display(26)),
          const SizedBox(height: 10),
          Text('Crée ton compte coach en une minute. Tes joueurs reçoivent leurs accès de ta part.', textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.steel, height: 1.5)),
          const SizedBox(height: 20),
          LoadingButton(label: 'Commencer', onPressed: () => context.go('/register'), icon: Icons.arrow_forward_rounded),
        ],
      ),
    );
  }
}
