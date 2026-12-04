import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models/health.dart';

/// Courbe d'évolution (bien-être, RPE, 1RM, ACWR) avec axes, grille et infobulle au toucher.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    this.color = AppColors.blue,
    this.emptyLabel = 'Pas encore de données.',
    this.minY,
    this.maxY,
    this.height = 170,
    this.unit = '',
    this.decimals = 1,
    this.bands,
  });

  final List<TrendPoint> points;
  final Color color;
  final String emptyLabel;
  final double? minY;
  final double? maxY;
  final double height;
  final String unit;
  final int decimals;

  /// Zones horizontales colorées (ex. zones ACWR) : (de, à, couleur).
  final List<(double, double, Color)>? bands;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height * 0.6,
        child: Center(child: Text(emptyLabel, style: AppText.body(13, color: AppColors.steel))),
      );
    }

    final List<FlSpot> spots = <FlSpot>[
      for (int i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value),
    ];
    final List<double> values = points.map((TrendPoint p) => p.value).toList();
    double lo = minY ?? values.reduce((double a, double b) => a < b ? a : b);
    double hi = maxY ?? values.reduce((double a, double b) => a > b ? a : b);
    if (minY == null && maxY == null) {
      final double pad = (hi - lo).abs() < 0.01 ? 1 : (hi - lo) * 0.15;
      lo -= pad;
      hi += pad;
    } else if (hi - lo < 0.01) {
      hi = lo + 1;
    }
    final double interval = _niceInterval(hi - lo);
    final int step = points.length <= 5 ? 1 : (points.length / 4).ceil();

    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, right: 8),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: points.length == 1 ? 1 : (points.length - 1).toDouble(),
            minY: lo,
            maxY: hi,
            clipData: const FlClipData.all(),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: interval,
              getDrawingHorizontalLine: (double v) => const FlLine(color: AppColors.border, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            rangeAnnotations: bands == null
                ? const RangeAnnotations()
                : RangeAnnotations(
                    horizontalRangeAnnotations: <HorizontalRangeAnnotation>[
                      for (final (double, double, Color) b in bands!) HorizontalRangeAnnotation(y1: b.$1, y2: b.$2, color: b.$3.o(0.10)),
                    ],
                  ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: interval,
                  getTitlesWidget: (double v, TitleMeta meta) {
                    if (v == meta.max || v == meta.min) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        v.toStringAsFixed(decimals == 0 || interval >= 1 ? 0 : 1).replaceAll('.', ','),
                        textAlign: TextAlign.right,
                        style: AppText.mono(10, color: AppColors.steel, weight: FontWeight.w400),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  interval: 1,
                  getTitlesWidget: (double v, TitleMeta meta) {
                    final int i = v.round();
                    if ((v - i).abs() > 0.001 || i < 0 || i >= points.length || i % step != 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(Fmt.dayShort(points[i].date), style: AppText.body(10, color: AppColors.steel)),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              handleBuiltInTouches: true,
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (LineBarSpot s) => AppColors.surfaceAlt,
                getTooltipItems: (List<LineBarSpot> touched) {
                  return touched.map((LineBarSpot s) {
                    final int i = s.x.round().clamp(0, points.length - 1);
                    final String v = s.y.toStringAsFixed(decimals).replaceAll('.', ',');
                    return LineTooltipItem(
                      '$v$unit\n',
                      AppText.mono(13),
                      children: <TextSpan>[TextSpan(text: Fmt.dayShort(points[i].date), style: AppText.body(11, color: AppColors.steel))],
                    );
                  }).toList();
                },
              ),
            ),
            lineBarsData: <LineChartBarData>[
              LineChartBarData(
                spots: spots,
                isCurved: points.length > 2,
                curveSmoothness: 0.25,
                preventCurveOverShooting: true,
                color: color,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(show: points.length <= 14),
                belowBarData: BarAreaData(show: true, color: color.o(0.12)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static double _niceInterval(double range) {
    if (range <= 0) return 1;
    final double raw = range / 4;
    const List<double> steps = <double>[0.1, 0.2, 0.25, 0.5, 1, 2, 2.5, 5, 10, 20, 25, 50, 100];
    for (final double s in steps) {
      if (raw <= s) return s;
    }
    return 100;
  }
}
