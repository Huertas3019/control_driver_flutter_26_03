import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/screens/reports/driver_analytics_charts.dart';
import 'package:myapp/services/analytics_engine.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/models/expense_model.dart';

class ChartDataPoint {
  final DateTime date;
  final double netAmount;
  ChartDataPoint(this.date, this.netAmount);
}

class AdvancedReportsScreen extends StatefulWidget {
  const AdvancedReportsScreen({super.key});

  @override
  State<AdvancedReportsScreen> createState() => _AdvancedReportsScreenState();
}

class _AdvancedReportsScreenState extends State<AdvancedReportsScreen> {
  // 0: Todo el histórico, 1: Últimos 30 días, 2: Este año
  int _selectedTimeframe = 0;

  List<Income> _getFilteredIncomes(
    List<Income> incomes,
    VehicleProvider vehicleProvider,
  ) {
    final byVehicle = incomes
        .where((i) => vehicleProvider.matchesSelectedVehicle(i.vehicleId))
        .toList();
    final now = DateTime.now();
    if (_selectedTimeframe == 1) {
      final today = DateTime(now.year, now.month, now.day);
      final startDate = today.subtract(const Duration(days: 29));
      final endDate = today.add(const Duration(days: 1));
      return byVehicle
          .where(
            (income) =>
                !income.date.isBefore(startDate) &&
                income.date.isBefore(endDate),
          )
          .toList();
    } else if (_selectedTimeframe == 2) {
      return byVehicle
          .where(
            (income) =>
                income.date.year == now.year && !income.date.isAfter(now),
          )
          .toList();
    }
    return byVehicle;
  }

  List<Expense> _getFilteredExpenses(
    List<Expense> expenses,
    VehicleProvider vehicleProvider,
  ) {
    final byVehicle = expenses
        .where((e) => vehicleProvider.matchesSelectedVehicle(e.vehicleId))
        .toList();
    final now = DateTime.now();
    if (_selectedTimeframe == 1) {
      final today = DateTime(now.year, now.month, now.day);
      final startDate = today.subtract(const Duration(days: 29));
      final endDate = today.add(const Duration(days: 1));
      return byVehicle
          .where(
            (expense) =>
                !expense.date.isBefore(startDate) &&
                expense.date.isBefore(endDate),
          )
          .toList();
    } else if (_selectedTimeframe == 2) {
      return byVehicle
          .where(
            (expense) =>
                expense.date.year == now.year && !expense.date.isAfter(now),
          )
          .toList();
    }
    return byVehicle;
  }

  List<ChartDataPoint> _getChartData(
    List<Income> filteredIncomes,
    List<Expense> filteredExpenses,
  ) {
    Map<DateTime, double> dailyNet = {};

    for (var income in filteredIncomes) {
      if (!income.isCompleted) continue;
      final dateOnly = DateTime(
        income.date.year,
        income.date.month,
        income.date.day,
      );
      double amount =
          (income.subtotalEarning ?? 0.0) + (income.extraEarning ?? 0.0);
      dailyNet.update(dateOnly, (val) => val + amount, ifAbsent: () => amount);
    }

    for (var expense in filteredExpenses) {
      final dateOnly = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      );
      dailyNet.update(
        dateOnly,
        (val) => val - expense.amount,
        ifAbsent: () => -expense.amount,
      );
    }

    if (dailyNet.isEmpty) return [];

    // Convert to list and sort chronologically
    List<DateTime> sortedKeys = dailyNet.keys.toList()..sort();

    // If we have a lot of days or we select Year/Historic, group by Month
    if (_selectedTimeframe == 0 ||
        _selectedTimeframe == 2 ||
        sortedKeys.length > 31) {
      Map<DateTime, double> monthlyNet = {};
      dailyNet.forEach((date, net) {
        final monthOnly = DateTime(date.year, date.month, 1);
        monthlyNet.update(monthOnly, (val) => val + net, ifAbsent: () => net);
      });
      List<DateTime> sortedMonths = monthlyNet.keys.toList()..sort();
      return sortedMonths
          .map((m) => ChartDataPoint(m, monthlyNet[m]!))
          .toList();
    }

    return sortedKeys.map((d) => ChartDataPoint(d, dailyNet[d]!)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final incomeProvider = context.watch<IncomeProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final vehicleProvider = context.watch<VehicleProvider>();

    // Apply vehicle + timeframe filters
    final filteredIncomes = _getFilteredIncomes(
      incomeProvider.incomes,
      vehicleProvider,
    );
    final filteredExpenses = _getFilteredExpenses(
      expenseProvider.expenses,
      vehicleProvider,
    );

    final kpis = AnalyticsEngine.computeKpis(filteredIncomes, filteredExpenses);
    final platformData = AnalyticsEngine.incomeByPlatform(filteredIncomes);
    final categoryData = AnalyticsEngine.expensesByCategory(filteredExpenses);
    final byMonth = _selectedTimeframe != 1;
    final periodPoints = AnalyticsEngine.periodBreakdown(
      filteredIncomes,
      filteredExpenses,
      byMonth: byMonth,
    );
    final weekdayStats = AnalyticsEngine.weekdayPerformance(
      filteredIncomes,
      filteredExpenses,
    );
    final showVehicleComparison =
        vehicleProvider.isAllVehiclesSelected &&
        vehicleProvider.vehicles.length > 1;
    final vehicleSummaries = showVehicleComparison
        ? AnalyticsEngine.vehicleComparison(filteredIncomes, filteredExpenses)
        : const <VehicleSummary>[];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: const Text('Análisis Avanzado'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTimeframeSelector(),
                if (vehicleProvider.vehicles.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildVehicleFilterCard(vehicleProvider),
                ],
                const SizedBox(height: 20),
                DriverAnalyticsCharts.buildKpiOverviewCard(context, kpis),
                const SizedBox(height: 20),
                DriverAnalyticsCharts.buildGrossVsExpensesChart(
                  context,
                  periodPoints,
                  byMonth: byMonth,
                ),
                const SizedBox(height: 20),
                _buildNetEarningsChart(
                  context,
                  filteredIncomes,
                  filteredExpenses,
                ),
                const SizedBox(height: 20),
                DriverAnalyticsCharts.buildWeekdayPerformanceChart(
                  context,
                  weekdayStats,
                ),
                const SizedBox(height: 20),
                DriverAnalyticsCharts.buildBreakdownCard(
                  context,
                  title: 'Ingresos por Plataforma',
                  data: platformData,
                  colorForKey: DriverAnalyticsCharts.platformColor,
                  emptyText: 'No hay ingresos completados en este período.',
                ),
                const SizedBox(height: 20),
                DriverAnalyticsCharts.buildBreakdownCard(
                  context,
                  title: 'Gastos por Categoría',
                  data: categoryData,
                  colorForKey: DriverAnalyticsCharts.categoryColor,
                  emptyText: 'No hay gastos registrados en este período.',
                ),
                if (showVehicleComparison && vehicleSummaries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  DriverAnalyticsCharts.buildVehicleComparisonCard(
                    context,
                    vehicleSummaries,
                    vehicleProvider,
                  ),
                ],
                const SizedBox(height: 20),
                _buildInsightsSection(
                  context,
                  filteredIncomes,
                  filteredExpenses,
                ),
                const SizedBox(height: 20),
                _buildMileageEfficiency(
                  context,
                  filteredIncomes,
                  filteredExpenses,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleFilterCard(VehicleProvider provider) {
    final validVehicles = provider.vehicles
        .where((v) => v.id != null && v.id!.isNotEmpty)
        .toList();
    final selectedId = provider.isAllVehiclesSelected
        ? VehicleProvider.allVehiclesId
        : (provider.selectedVehicleId ?? VehicleProvider.allVehiclesId);

    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: DropdownButtonFormField<String>(
          key: ValueKey(selectedId),
          isExpanded: true,
          initialValue: selectedId,
          decoration: const InputDecoration(
            labelText: 'Filtrar por Vehículo',
            border: InputBorder.none,
            prefixIcon: Icon(Icons.directions_car_outlined),
          ),
          items: [
            const DropdownMenuItem<String>(
              value: VehicleProvider.allVehiclesId,
              child: Text('Todos los vehículos'),
            ),
            ...validVehicles.map(
              (v) => DropdownMenuItem<String>(
                value: v.id!,
                child: Text(
                  '${v.brand} ${v.model}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (value) {
            if (value == VehicleProvider.allVehiclesId) {
              provider.selectAllVehicles();
            } else if (value != null) {
              provider.setSelectedVehicleId(value);
            }
          },
        ),
      ),
    );
  }

  Widget _buildTimeframeSelector() {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          _buildFilterChip('Histórico', 0),
          _buildFilterChip('30 Días', 1),
          _buildFilterChip('Año Actual', 2),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedTimeframe == index;
    final colorScheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedTimeframe = index;
          });
        }
      },
      selectedColor: colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildInsightsSection(
    BuildContext context,
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Recomendaciones e Insights',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _buildInsightCard(
          context,
          title: 'Mejores Días',
          description: AnalyticsEngine.getBestDaysText(incomes, expenses),
          icon: Icons.calendar_today,
          color: colorScheme.primary,
        ),
        const SizedBox(height: 12),
        _buildInsightCard(
          context,
          title: 'Mejores Semanas',
          description: AnalyticsEngine.getBestWeeksText(incomes, expenses),
          icon: Icons.date_range,
          color: colorScheme.tertiary,
        ),
        const SizedBox(height: 12),
        _buildInsightCard(
          context,
          title: 'Mejores Meses',
          description: AnalyticsEngine.getBestMonthsText(incomes, expenses),
          icon: Icons.auto_graph,
          color: colorScheme.secondary,
        ),
      ],
    );
  }

  Widget _buildInsightCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: Border.all(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetEarningsChart(
    BuildContext context,
    List<Income> filteredIncomes,
    List<Expense> filteredExpenses,
  ) {
    final points = _getChartData(filteredIncomes, filteredExpenses);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (points.length < 2) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                Icons.timeline,
                color: colorScheme.onSurfaceVariant,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'Datos insuficientes para el gráfico',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Se necesitan al menos 2 periodos con registros para trazar la evolución.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final spots = List<FlSpot>.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), points[i].netAmount),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Evolución de Ganancias Netas',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 220,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(
                    show: true,
                    drawVerticalLine: false,
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              '\$${value.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                        reservedSize: 45,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          int index = value.toInt();
                          if (index >= 0 && index < points.length) {
                            final date = points[index].date;
                            String formatted;
                            if (_selectedTimeframe == 1) {
                              formatted = DateFormat('dd/MM').format(date);
                            } else if (_selectedTimeframe == 0) {
                              formatted = DateFormat(
                                'MMM yy',
                                'es',
                              ).format(date);
                            } else {
                              formatted = DateFormat('MMM', 'es').format(date);
                            }
                            int interval = (points.length / 5).ceil();
                            if (interval <= 0) interval = 1;
                            if (index % interval == 0 ||
                                index == points.length - 1) {
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  formatted,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                                ),
                              );
                            }
                          }
                          return const SizedBox.shrink();
                        },
                        reservedSize: 22,
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: colorScheme.primary,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: colorScheme.primary.withValues(alpha: 0.16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Este gráfico muestra tus ingresos reales menos tus gastos en el tiempo seleccionado.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMileageEfficiency(
    BuildContext context,
    List<Income> filteredIncomes,
    List<Expense> filteredExpenses,
  ) {
    final totalIncomesVal = AnalyticsEngine.completedGrossIncome(
      filteredIncomes,
    );
    final totalExpensesVal = filteredExpenses.fold<double>(
      0,
      (sum, e) => sum + e.amount,
    );
    final totalKmsVal = filteredIncomes
        .where((income) => income.isCompleted)
        .fold<int>(0, (sum, income) => sum + income.kilometersDriven);

    final earningsPerKm = totalKmsVal > 0 ? totalIncomesVal / totalKmsVal : 0.0;
    final expensesPerKm = totalKmsVal > 0
        ? totalExpensesVal / totalKmsVal
        : 0.0;
    final netProfitPerKm = earningsPerKm - expensesPerKm;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.directions_car,
                  color: colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Eficiencia de Distancia',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 32.0, top: 4.0),
              child: Text(
                '$totalKmsVal km recorridos',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceAround,
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildEfficiencyStat(
                  'Ganado por KM',
                  '\$${earningsPerKm.toStringAsFixed(2)}',
                  colorScheme.primary,
                ),
                _buildEfficiencyStat(
                  'Gasto por KM',
                  '\$${expensesPerKm.toStringAsFixed(2)}',
                  colorScheme.error,
                ),
                _buildEfficiencyStat(
                  'Ganancia Neta/KM',
                  '\$${netProfitPerKm.toStringAsFixed(2)}',
                  netProfitPerKm >= 0
                      ? colorScheme.secondary
                      : colorScheme.error,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: colorScheme.outlineVariant),
            const SizedBox(height: 8),
            Text(
              'Referencia: Calcula cuánto dinero ingresa o gastas por cada kilómetro recorrido según las jornadas del periodo.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEfficiencyStat(String label, String value, Color color) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
