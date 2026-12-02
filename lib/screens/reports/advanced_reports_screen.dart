import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/services/analytics_engine.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/models/expense_model.dart';

import 'package:myapp/widgets/glass/glass_background.dart';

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

  List<Income> _getFilteredIncomes(List<Income> incomes) {
    final now = DateTime.now();
    if (_selectedTimeframe == 1) {
      final today = DateTime(now.year, now.month, now.day);
      final startDate = today.subtract(const Duration(days: 29));
      final endDate = today.add(const Duration(days: 1));
      return incomes
          .where(
            (income) =>
                !income.date.isBefore(startDate) &&
                income.date.isBefore(endDate),
          )
          .toList();
    } else if (_selectedTimeframe == 2) {
      return incomes
          .where(
            (income) =>
                income.date.year == now.year && !income.date.isAfter(now),
          )
          .toList();
    }
    return incomes;
  }

  List<Expense> _getFilteredExpenses(List<Expense> expenses) {
    final now = DateTime.now();
    if (_selectedTimeframe == 1) {
      final today = DateTime(now.year, now.month, now.day);
      final startDate = today.subtract(const Duration(days: 29));
      final endDate = today.add(const Duration(days: 1));
      return expenses
          .where(
            (expense) =>
                !expense.date.isBefore(startDate) &&
                expense.date.isBefore(endDate),
          )
          .toList();
    } else if (_selectedTimeframe == 2) {
      return expenses
          .where(
            (expense) =>
                expense.date.year == now.year && !expense.date.isAfter(now),
          )
          .toList();
    }
    return expenses;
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

    // Apply the filters
    final filteredIncomes = _getFilteredIncomes(incomeProvider.incomes);
    final filteredExpenses = _getFilteredExpenses(expenseProvider.expenses);

    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Análisis Avanzado'),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTimeframeSelector(),
              const SizedBox(height: 24),
              _buildInsightsSection(context, filteredIncomes, filteredExpenses),
              const SizedBox(height: 24),
              _buildNetEarningsChart(
                context,
                filteredIncomes,
                filteredExpenses,
              ),
              const SizedBox(height: 24),
              _buildMileageEfficiency(
                context,
                filteredIncomes,
                filteredExpenses,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeframeSelector() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
      selectedColor: Theme.of(context).colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected
            ? Colors.white
            : Theme.of(context).colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildInsightsSection(
    BuildContext context,
    List<Income> incomes,
    List<Expense> expenses,
  ) {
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
          color: Colors.blueAccent,
        ),
        const SizedBox(height: 12),
        _buildInsightCard(
          context,
          title: 'Mejores Semanas',
          description: AnalyticsEngine.getBestWeeksText(incomes, expenses),
          icon: Icons.date_range,
          color: Colors.purpleAccent,
        ),
        const SizedBox(height: 12),
        _buildInsightCard(
          context,
          title: 'Mejores Meses',
          description: AnalyticsEngine.getBestMonthsText(incomes, expenses),
          icon: Icons.auto_graph,
          color: Colors.green,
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.3)),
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

    if (points.length < 2) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF112240),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(Icons.timeline, color: Colors.white54, size: 48),
            SizedBox(height: 16),
            Text(
              'Datos insuficientes para el gráfico',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Se necesitan al menos 2 periodos con registros para trazar la evolución.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final spots = List<FlSpot>.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), points[i].netAmount),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF112240),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Evolución de Ganancias Netas',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '\$${value.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.white70,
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
                            formatted = DateFormat('MMM yy', 'es').format(date);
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
                                style: const TextStyle(
                                  color: Colors.white70,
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
                    color: Colors.lightBlueAccent,
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.lightBlueAccent.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Este gráfico muestra tus ingresos reales menos tus gastos en el tiempo seleccionado.',
            style: TextStyle(color: Colors.white54, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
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

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo.shade900, Colors.blue.shade800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.directions_car, color: Colors.white, size: 24),
              SizedBox(width: 8),
              Text(
                'Eficiencia de Distancia',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 32.0, top: 4.0),
            child: Text(
              '$totalKmsVal km recorridos',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildEfficiencyStat(
                'Ganado por KM',
                '\$${earningsPerKm.toStringAsFixed(2)}',
                Colors.greenAccent,
              ),
              _buildEfficiencyStat(
                'Gasto por KM',
                '\$${expensesPerKm.toStringAsFixed(2)}',
                Colors.orangeAccent,
              ),
              _buildEfficiencyStat(
                'Ganancia Neta/KM',
                '\$${netProfitPerKm.toStringAsFixed(2)}',
                Colors.lightBlueAccent,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white24),
          const SizedBox(height: 8),
          const Text(
            'Referencia: Calcula cuánto dinero ingresa o gastas por cada kilómetro recorrido según las jornadas del periodo.',
            style: TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEfficiencyStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}
