import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class PlateBlock {
  const PlateBlock(this.size, this.color);
  final double size;
  final Color color;
}

const double _barWeight = 20;
const List<double> _denominations = <double>[25, 20, 15, 10, 5, 2.5, 1.25];

Color _colorFor(double size) {
  if (size == 25) return AppColors.red;
  if (size == 20) return AppColors.blue;
  if (size == 15) return AppColors.yellow;
  if (size == 10) return AppColors.green;
  if (size == 5) return AppColors.chalk;
  return AppColors.steel;
}

/// Décompose une charge totale (barre de 20 kg incluse) en disques pour un côté de la barre.
List<PlateBlock> platesFor(double totalWeight) {
  double perSide = (totalWeight - _barWeight) / 2;
  if (perSide < 0) perSide = 0;
  final List<PlateBlock> plates = <PlateBlock>[];
  for (final double size in _denominations) {
    while (perSide >= size - 0.01 && plates.length < 10) {
      plates.add(PlateBlock(size, _colorFor(size)));
      perSide -= size;
    }
  }
  return plates;
}
