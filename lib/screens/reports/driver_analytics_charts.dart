import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/services/analytics_engine.dart';
import 'package:myapp/theme/app_theme.dart';

class DriverAnalyticsCharts {
  static Widget buildKpiOverviewCard(BuildContext context, DriverKpis kpis) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.speed_rounded, color: colorScheme.primary, size: 24),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'KPIs de Rentabilidad',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                _kpiTile(
                  context,
                  label: 'Jornadas',
                  value: '${kpis.completedJourneys}',
                  color: colorScheme.onSurface,
                ),
                _kpiTile(
                  context,
                  label: 'Neto / Jornada',
                  value: '\$${kpis.netPerJourney.toStringAsFixed(0)}',
                  color: kpis.netPerJourney >= 0
                      ? colorScheme.primary
                      : colorScheme.error,
                ),
                _kpiTile(
                  context,
                  label: 'Margen Neto',
                  value: '${kpis.profitMarginPercent.toStringAsFixed(1)}%',
                  color: kpis.profitMarginPercent >= 0
                      ? colorScheme.secondary
                      : colorScheme.error,
                ),
                _kpiTile(
                  context,
                  label: 'Neto / KM',
                  value: '\$${kpis.netPerKm.toStringAsFixed(2)}',
                  color: kpis.netPerKm >= 0
                      ? colorScheme.primary
                      : colorScheme.error,
                ),
                _kpiTile(
                  context,
                  label: 'Gasto / KM',
                  value: '\$${kpis.expensePerKm.toStringAsFixed(2)}',
                  color: colorScheme.error,
                ),
                _kpiTile(
                  context,
                  label: 'Combustible / KM',
                  value: '\$${kpis.fuelCostPerKm.toStringAsFixed(2)}',
                  color: Colors.orange,
                ),
                if (kpis.kmPerLiter != null)
                  _kpiTile(
                    context,
                    label: 'Rendimiento',
                    value: '${kpis.kmPerLiter!.toStringAsFixed(1)} km/L',
                    color: Colors.teal,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _kpiTile(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 130),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  static Widget buildGrossVsExpensesChart(
    BuildContext context,
    List<PeriodFinancialPoint> points, {
    required bool byMonth,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visible = points.length > 10
        ? points.sublist(points.length - 10)
        : points;

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bruto vs. Gastos vs. Neto',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              byMonth ? 'Comparativa mensual' : 'Comparativa por día',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('Sin datos para comparar.')),
              )
            else ...[
              Wrap(
                spacing: AppSpacing.md,
                children: [
                  _legendDot(colorScheme.primary, 'Bruto'),
                  _legendDot(colorScheme.error, 'Gastos'),
                  _legendDot(Colors.teal, 'Neto'),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 230,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final label = ['Bruto', 'Gastos', 'Neto'][rodIndex];
                          return BarTooltipItem(
                            '$label\n\$${rod.toY.toStringAsFixed(0)}',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 48,
                          getTitlesWidget: (val, meta) => Text(
                            _compactCurrency(val),
                            style: TextStyle(
                              fontSize: 10,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (val, meta) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= visible.length) {
                              return const SizedBox.shrink();
                            }
                            final date = visible[idx].period;
                            final text = byMonth
                                ? DateFormat('MMM', 'es').format(date)
                                : '${date.day}/${date.month}';
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                text,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (v) => FlLine(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.4,
                        ),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(visible.length, (i) {
                      final p = visible[i];
                      return BarChartGroupData(
                        x: i,
                        barsSpace: 3,
                        barRods: [
                          BarChartRodData(
                            toY: p.grossIncome,
                            color: colorScheme.primary,
                            width: 7,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          BarChartRodData(
                            toY: p.expenses,
                            color: colorScheme.error,
                            width: 7,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          BarChartRodData(
                            toY: p.net,
                            color: Colors.teal,
                            width: 7,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget buildBreakdownCard(
    BuildContext context, {
    required String title,
    required Map<String, double> data,
    required Color Function(String key, int index) colorForKey,
    required String emptyText,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = data.values.fold<double>(0, (a, b) => a + b);

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (data.isEmpty || total <= 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text(emptyText)),
              )
            else ...[
              SizedBox(
                height: 190,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 38,
                    borderData: FlBorderData(show: false),
                    sections: List.generate(data.length, (index) {
                      final entry = data.entries.elementAt(index);
                      final pct = (entry.value / total) * 100;
                      return PieChartSectionData(
                        color: colorForKey(entry.key, index),
                        value: entry.value,
                        radius: 54,
                        title: pct >= 7 ? '${pct.toStringAsFixed(0)}%' : '',
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...List.generate(data.length, (index) {
                final entry = data.entries.elementAt(index);
                final pct = (entry.value / total) * 100;
                final color = colorForKey(entry.key, index);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.key,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '${pct.toStringAsFixed(1)}% · \$${entry.value.toStringAsFixed(0)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  static Widget buildWeekdayPerformanceChart(
    BuildContext context,
    List<WeekdayPerformance> days,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasData = days.any((d) => d.journeyCount > 0);

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Rendimiento por Día de Semana',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Promedio neto por jornada según el día.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (!hasData)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('Aún no hay jornadas completadas.')),
              )
            else
              SizedBox(
                height: 210,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final day = days[group.x];
                          return BarTooltipItem(
                            '${day.fullLabel} (${day.journeyCount})\n\$${day.averageNet.toStringAsFixed(0)} prom.',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 48,
                          getTitlesWidget: (val, meta) => Text(
                            _compactCurrency(val),
                            style: TextStyle(
                              fontSize: 10,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          getTitlesWidget: (val, meta) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= days.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                days[idx].shortLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (v) => FlLine(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.4,
                        ),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(days.length, (i) {
                      final day = days[i];
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: day.averageNet,
                            color: day.averageNet >= 0
                                ? colorScheme.primary
                                : colorScheme.error,
                            width: 18,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Widget buildVehicleComparisonCard(
    BuildContext context,
    List<VehicleSummary> summaries,
    VehicleProvider vehicleProvider,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    if (summaries.isEmpty) return const SizedBox.shrink();

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Comparativa entre Vehículos',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...summaries.map((s) {
              final name = vehicleProvider.vehicleLabel(s.vehicleId);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'Neto: \$${s.netEarnings.toStringAsFixed(0)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: s.netEarnings >= 0
                                ? colorScheme.primary
                                : colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${s.completedJourneys} jornadas · ${s.totalKilometers} km · Neto/KM: \$${s.netPerKm.toStringAsFixed(2)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  static Color platformColor(String platform, int index) {
    const known = {
      'Uber': Colors.indigo,
      'Didi': Colors.orange,
      'Cabify': Colors.deepPurple,
      'Rappi': Colors.redAccent,
      'PedidosYa': Colors.red,
    };
    const palette = [
      Colors.teal,
      Colors.blue,
      Colors.amber,
      Colors.pink,
      Colors.cyan,
    ];
    return known[platform] ?? palette[index % palette.length];
  }

  static Color categoryColor(String category, int index) {
    const known = {
      'Combustible': Colors.orange,
      'Mantenimiento': Colors.blue,
      'Seguro': Colors.purple,
      'Limpieza': Colors.green,
      'Peajes': Colors.red,
      'Impuestos': Colors.brown,
      'Otros': Colors.grey,
    };
    const palette = [
      Colors.teal,
      Colors.deepOrange,
      Colors.indigo,
      Colors.pink,
    ];
    return known[category] ?? palette[index % palette.length];
  }

  static Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  static String _compactCurrency(double value) {
    if (value.abs() >= 1000) {
      return '\$${(value / 1000).toStringAsFixed(0)}k';
    }
    return '\$${value.toStringAsFixed(0)}';
  }
}
