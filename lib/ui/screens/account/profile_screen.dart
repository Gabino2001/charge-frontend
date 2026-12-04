import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../state/auth_controller.dart';
import '../../widgets/common.dart';

/// Profil et compte (identique pour le préparateur et le joueur).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _initials(String name) {
    final List<String> parts = name.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    final bool coach = auth.isCoach;
    return Scaffold(
      appBar: AppBar(title: const Text('COMPTE')),
      body: ResponsiveCenter(
        maxWidth: 560,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: <Widget>[
                  Avatar(_initials(auth.fullName), size: 64, color: coach ? AppColors.red : AppColors.blue),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(auth.fullName, style: AppText.display(22), maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 8),
                        Tag(coach ? 'Préparateur physique' : 'Joueur', icon: coach ? Icons.assignment_ind_rounded : Icons.sports_gymnastics_rounded, color: coach ? AppColors.red : AppColors.blueText),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SectionHeader('Sécurité'),
            AppCard(
              padding: EdgeInsets.zero,
              onTap: () => context.push('/account/password'),
              child: const ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(Icons.lock_outline_rounded),
                title: Text('Changer le mot de passe'),
                trailing: Icon(Icons.chevron_right_rounded),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              onTap: () async {
                final bool ok = await confirmDialog(
                  context,
                  title: 'Se déconnecter ?',
                  message: 'Tu devras te reconnecter pour retrouver ${coach ? 'ton effectif' : 'ta séance'}.',
                  confirmLabel: 'Déconnexion',
                  destructive: true,
                );
                if (ok && context.mounted) {
                  await context.read<AuthController>().logout();
                }
              },
              child: const ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Icon(Icons.logout_rounded, color: AppColors.red),
                title: Text('Se déconnecter', style: TextStyle(color: AppColors.red)),
              ),
            ),
            const SectionHeader('À propos'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Brand(size: 20),
                  const SizedBox(height: 6),
                  Text('Suivi de préparation physique · v1.0.0', style: AppText.body(13, color: AppColors.steel)),
                  const SizedBox(height: 10),
                  Text(Env.apiUrl, style: AppText.mono(11, color: AppColors.steel, weight: FontWeight.w400)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
