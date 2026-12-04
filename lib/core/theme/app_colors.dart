import 'package:flutter/material.dart';

/// Palette CHARGE. : un fond « fonte » et les couleurs des disques d'haltères.
class AppColors {
  AppColors._();

  static const Color ink = Color(0xFF14161A);
  static const Color surface = Color(0xFF1C1F24);
  static const Color surfaceAlt = Color(0xFF242830);
  static const Color border = Color(0xFF2E323A);
  static const Color chalk = Color(0xFFF3F1EA);
  static const Color steel = Color(0xFF8A8F98);

  static const Color red = Color(0xFFE5484D);
  static const Color blue = Color(0xFF3E7CB1);
  static const Color yellow = Color(0xFFE8B93B);
  static const Color green = Color(0xFF4C9A6A);

  /// Variantes plus claires, pour du texte coloré lisible sur fond sombre.
  static const Color blueText = Color(0xFF7DB3E0);
  static const Color greenText = Color(0xFF6CC391);
}

extension ColorOpacityX on Color {
  /// Applique une opacité (0 à 1) sans utiliser d'API dépréciée.
  Color o(double opacity) {
    final double clamped = opacity < 0 ? 0 : (opacity > 1 ? 1 : opacity);
    return withAlpha((clamped * 255).round());
  }
}
