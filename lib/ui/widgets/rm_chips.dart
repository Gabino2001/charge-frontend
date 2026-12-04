import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models/health.dart';

/// Tableau de charges : un palier de %RM par puce (100 % mis en avant).
class RmChips extends StatelessWidget {
  const RmChips({super.key, required this.table, this.highlightPercent});

  final List<RmEntry> table;
  final int? highlightPercent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: table.length,
        separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int i) {
          final RmEntry e = table[i];
          final bool max = e.percentage == 100;
          final bool highlight = highlightPercent != null && e.percentage == highlightPercent;
          final Color bg = max ? AppColors.red : (highlight ? AppColors.blue.o(0.35) : AppColors.surfaceAlt);
          final Color border = max ? AppColors.red : (highlight ? AppColors.blueText : AppColors.border);
          return Container(
            width: 56,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text('${e.percentage}%', style: AppText.display(11, color: max ? AppColors.chalk : AppColors.steel, letterSpacing: 0.4)),
                const SizedBox(height: 2),
                Text(Fmt.kg(e.weight), style: AppText.mono(14)),
              ],
            ),
          );
        },
      ),
    );
  }
}
