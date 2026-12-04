import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

enum InlineKind { error, success, info }

/// Message encadré (erreur de formulaire, confirmation, information).
class InlineMessage extends StatelessWidget {
  const InlineMessage(this.message, {super.key, this.kind = InlineKind.error});

  final String message;
  final InlineKind kind;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (kind) {
      InlineKind.error => AppColors.red,
      InlineKind.success => AppColors.greenText,
      InlineKind.info => AppColors.blueText,
    };
    final IconData icon = switch (kind) {
      InlineKind.error => Icons.error_outline_rounded,
      InlineKind.success => Icons.check_circle_outline_rounded,
      InlineKind.info => Icons.info_outline_rounded,
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.o(0.12),
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          border: Border.all(color: color.o(0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: AppText.body(14, height: 1.35))),
          ],
        ),
      ),
    );
  }
}
