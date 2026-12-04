import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// Messages éphémères (SnackBar) affichables depuis n'importe où, sans BuildContext.
class AppToast {
  AppToast._();

  static final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

  static void show(String message, {bool error = false, IconData? icon}) {
    final ScaffoldMessengerState? m = messengerKey.currentState;
    if (m == null) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(
      SnackBar(
        duration: Duration(milliseconds: error ? 4000 : 2400),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Row(
          children: <Widget>[
            Icon(
              icon ?? (error ? Icons.error_outline_rounded : Icons.check_circle_rounded),
              color: error ? AppColors.red : AppColors.greenText,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: AppText.body(14))),
          ],
        ),
      ),
    );
  }

  static void error(String message) => show(message, error: true);
}
