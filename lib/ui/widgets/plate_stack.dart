import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/plates.dart';

/// Visualisation des disques à charger de chaque côté de la barre pour une charge donnée.
class PlateStack extends StatelessWidget {
  const PlateStack({super.key, required this.weight, this.showLabel = false});

  final double weight;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    if (weight <= 0) {
      return Text('—', style: AppText.body(13, color: AppColors.steel));
    }
    final List<PlateBlock> plates = platesFor(weight);
    return Semantics(
      label: 'Charge ${Fmt.kg(weight)} kilos',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 14,
            height: 6,
            decoration: BoxDecoration(color: AppColors.steel, borderRadius: BorderRadius.circular(3)),
          ),
          Container(width: 5, height: 22, margin: const EdgeInsets.symmetric(horizontal: 1), color: AppColors.steel.o(0.6)),
          for (final PlateBlock p in plates)
            Container(
              width: 6 + p.size * 0.32,
              height: 18 + p.size * 0.95,
              margin: const EdgeInsets.only(right: 1.5),
              decoration: BoxDecoration(
                color: p.color,
                borderRadius: BorderRadius.circular(2.5),
                border: Border.all(color: AppColors.ink, width: 1),
              ),
            ),
          Container(
            width: 8,
            height: 6,
            decoration: BoxDecoration(color: AppColors.steel, borderRadius: BorderRadius.circular(3)),
          ),
          if (showLabel) ...<Widget>[
            const SizedBox(width: 10),
            Text('${Fmt.kg(weight)} kg', style: AppText.mono(13)),
          ],
        ],
      ),
    );
  }
}
