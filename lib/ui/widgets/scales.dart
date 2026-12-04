import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/health.dart';

/// Échelle RPE de Borg (0 à 10) : grosses touches colorées, libellé du niveau choisi.
class RpeScale extends StatelessWidget {
  const RpeScale({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  static Color colorFor(int n) => n <= 3 ? AppColors.green : (n <= 6 ? AppColors.yellow : AppColors.red);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            const double gap = 8;
            final int perRow = c.maxWidth >= 520 ? 11 : 6;
            final double size = (c.maxWidth - gap * (perRow - 1)) / perRow;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: <Widget>[
                for (int n = 0; n <= 10; n++)
                  _RpeKey(
                    n: n,
                    size: size,
                    selected: value == n,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(n);
                    },
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Text(
            value == null ? 'Touche un chiffre pour noter ton effort' : '${value!} — ${rpeLabels[value!] ?? ''}',
            key: ValueKey<int?>(value),
            textAlign: TextAlign.center,
            style: AppText.display(18, color: value == null ? AppColors.steel : RpeScale.colorFor(value!), weight: FontWeight.w500),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text('0 · Repos', style: AppText.body(11, color: AppColors.steel)),
            Text('10 · Maximal', style: AppText.body(11, color: AppColors.steel)),
          ],
        ),
      ],
    );
  }
}

class _RpeKey extends StatelessWidget {
  const _RpeKey({required this.n, required this.size, required this.selected, required this.onTap});

  final int n;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color c = RpeScale.colorFor(n);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Effort $n sur 10',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: size,
          height: size < 48 ? 52 : size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? c : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Text(
            '$n',
            style: AppText.mono(18, color: selected ? (n <= 6 ? AppColors.ink : AppColors.chalk) : AppColors.chalk),
          ),
        ),
      ),
    );
  }
}

/// Une question du questionnaire de bien-être : 5 niveaux avec emoji.
class WellnessScale extends StatelessWidget {
  const WellnessScale({super.key, required this.question, required this.value, required this.onChanged});

  final WellnessQuestion question;
  final int? value;
  final ValueChanged<int> onChanged;

  static const List<String> _faces = <String>['😣', '🙁', '😐', '🙂', '😄'];
  static const List<Color> _colors = <Color>[AppColors.red, Color(0xFFE5834D), AppColors.yellow, Color(0xFF8DB35A), AppColors.green];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int n = 1; n <= 5; n++) ...<Widget>[
              if (n > 1) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == n,
                  label: 'Niveau $n sur 5',
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(n);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 72,
                      decoration: BoxDecoration(
                        color: value == n ? _colors[n - 1].o(0.2) : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: value == n ? _colors[n - 1] : AppColors.border, width: value == n ? 2 : 1),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(_faces[n - 1], style: TextStyle(fontSize: value == n ? 28 : 24)),
                          const SizedBox(height: 4),
                          Text('$n', style: AppText.mono(12, color: value == n ? AppColors.chalk : AppColors.steel)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(child: Text(question.low, style: AppText.body(12, color: AppColors.steel))),
            const SizedBox(width: 8),
            Flexible(child: Text(question.high, textAlign: TextAlign.right, style: AppText.body(12, color: AppColors.steel))),
          ],
        ),
      ],
    );
  }
}

/// Choix du ressenti sur la charge (trop lourd / parfaite / trop légère).
class LoadFeedbackPicker extends StatelessWidget {
  const LoadFeedbackPicker({super.key, required this.value, required this.onChanged});

  final LoadFeedback? value;
  final ValueChanged<LoadFeedback?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final LoadFeedback f in LoadFeedback.values) ...<Widget>[
          if (f != LoadFeedback.values.first) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(value == f ? null : f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                decoration: BoxDecoration(
                  color: value == f ? AppColors.blue.o(0.25) : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: value == f ? AppColors.blueText : AppColors.border, width: value == f ? 2 : 1),
                ),
                child: Column(
                  children: <Widget>[
                    Icon(f.icon, size: 22, color: value == f ? AppColors.blueText : AppColors.steel),
                    const SizedBox(height: 6),
                    Text(f.label, textAlign: TextAlign.center, style: AppText.body(12, weight: FontWeight.w600, color: value == f ? AppColors.chalk : AppColors.steel)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
