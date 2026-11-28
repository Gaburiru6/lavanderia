import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/dashboard.dart';

class RevenueChart extends StatelessWidget {
  final List<DailyRevenuePoint> points;

  const RevenueChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'Sem dados de receita no período selecionado.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    final maxRevenue = points.fold<double>(
      0.0,
      (prev, e) => e.revenue > prev ? e.revenue : prev,
    );
    final chartMaxY = maxRevenue <= 0 ? 100.0 : (maxRevenue * 1.22);
    final showStep = points.length > 10 ? (points.length / 6).ceil() : 1;

    return SizedBox(
      height: 230,
      child: BarChart(
        BarChartData(
          maxY: chartMaxY,
          minY: 0,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: chartMaxY / 4,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppTheme.cardBorder,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                interval: chartMaxY / 4,
                getTitlesWidget: (value, meta) {
                  if (value == 0) {
                    return const Text(
                      'R\$ 0',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                    );
                  }
                  return Text(
                    'R\$ ${value.toInt()}',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  if (idx % showStep != 0 && idx != points.length - 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[idx].label,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppTheme.primaryDark,
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final pt = points[group.x];
                return BarTooltipItem(
                  '${pt.label}\n${Formatters.currency(pt.revenue)}\n${pt.ordersCount} nota(s) • ${pt.piecesCount} peças',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          barGroups: List.generate(points.length, (idx) {
            final pt = points[idx];
            return BarChartGroupData(
              x: idx,
              barRods: [
                BarChartRodData(
                  toY: pt.revenue,
                  width: points.length > 20 ? 8 : 16,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  gradient: const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      AppTheme.primaryTeal,
                      AppTheme.aquaMid,
                    ],
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: chartMaxY,
                    color: AppTheme.iceCyanSoft,
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
