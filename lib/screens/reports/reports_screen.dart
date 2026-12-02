import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/services/analytics_engine.dart';
import 'package:myapp/widgets/glass/glass_background.dart';
import 'package:myapp/widgets/glass/glass_card.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final incomeProvider = context.watch<IncomeProvider>();

    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
          ),
          title: const Text('Informes y Estadísticas'),
          actions: [
            IconButton(
              icon: const Icon(Icons.calendar_month),
              onPressed: () =>
                  _selectMonth(context, incomeProvider, expenseProvider),
              tooltip: 'Cambiar Mes',
            ),
          ],
        ),
        body: (expenseProvider.isLoading || incomeProvider.isLoading)
            ? const Center(child: CircularProgressIndicator())
            : _buildReports(context, expenseProvider, incomeProvider),
      ),
    );
  }

  Widget _buildReports(
    BuildContext context,
    ExpenseProvider expenseProvider,
    IncomeProvider incomeProvider,
  ) {
    final incomes = incomeProvider.filteredIncomes;
    final expenses = expenseProvider.filteredExpenses;

    final totalExpenses = AnalyticsEngine.totalExpenses(expenses);
    final totalGrossIncome = AnalyticsEngine.completedGrossIncome(incomes);
    final realBalance = AnalyticsEngine.netEarnings(incomes, expenses);
    final totalKms = incomes
        .where((income) => income.isCompleted)
        .fold<int>(0, (sum, income) => sum + income.kilometersDriven);

    final expenseByCategory = <String, double>{};
    for (var expense in expenses) {
      expenseByCategory.update(
        expense.category,
        (value) => value + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }

    final incomeByPlatform = <String, double>{};
    for (var income in incomes) {
      if (income.isCompleted) {
        final total =
            (income.subtotalEarning ?? 0.0) + (income.extraEarning ?? 0.0);
        incomeByPlatform.update(
          income.platform,
          (value) => value + total,
          ifAbsent: () => total,
        );
      }
    }

    final monthName = DateFormat(
      'MMMM yyyy',
      'es',
    ).format(incomeProvider.selectedDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Text(
              'Periodo: $monthName',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ),
          _buildFinancialSummary(
            context,
            totalGrossIncome,
            totalExpenses,
            realBalance,
          ),
          const SizedBox(height: 24),
          _buildPerformanceMetrics(
            context,
            totalGrossIncome,
            totalExpenses,
            totalKms,
          ),
          const SizedBox(height: 24),
          Text(
            'Distribución de Ingresos por Plataforma',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          incomeByPlatform.isEmpty
              ? const Center(child: Text('No hay datos de ingresos.'))
              : _buildPieChart(context, incomeByPlatform, isIncome: true),
          const SizedBox(height: 24),
          Text(
            'Distribución de Gastos Reales',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          expenseProvider.expenses.isEmpty
              ? const Center(child: Text('No hay datos de gastos.'))
              : _buildPieChart(context, expenseByCategory, isIncome: false),
        ],
      ),
    );
  }

  Widget _buildFinancialSummary(
    BuildContext context,
    double grossIncome,
    double expenses,
    double balance,
  ) {
    return GlassCard(
      child: Column(
        children: [
          Text(
            'Resumen Financiero Real',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow(
            'Ingresos Brutos:',
            '\$${grossIncome.toStringAsFixed(2)}',
            const Color(0xFF81D4FA),
          ),
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Gastos Reales:',
            '\$${expenses.toStringAsFixed(2)}',
            Colors.redAccent.shade200,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Divider(
              color: const Color(0xFF0288D1).withValues(alpha: 0.3),
              thickness: 1,
            ),
          ),
          _buildSummaryRow(
            'Neto de jornadas:',
            '\$${balance.toStringAsFixed(2)}',
            balance >= 0 ? const Color(0xFF039BE5) : Colors.orangeAccent,
            isBold: true,
            size: 20,
          ),
          const SizedBox(height: 12),
          Text(
            'Ingresos brutos de jornadas completadas menos gastos registrados.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics(
    BuildContext context,
    double income,
    double expenses,
    int kms,
  ) {
    final earningsPerKm = kms > 0 ? income / kms : 0.0;
    final costPerKm = kms > 0 ? expenses / kms : 0.0;
    final profitPerKm = earningsPerKm - costPerKm;

    return GlassCard(
      backgroundColor: Theme.of(
        context,
      ).colorScheme.tertiary.withValues(alpha: 0.2),
      child: Column(
        children: [
          Text(
            'Rendimiento por KM',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow('Kilómetros Totales:', '$kms km', Colors.white),
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Recaudado por KM:',
            '\$${earningsPerKm.toStringAsFixed(2)}',
            const Color(0xFF81D4FA),
          ),
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Gasto Real por KM:',
            '\$${costPerKm.toStringAsFixed(2)}',
            Colors.redAccent.shade200,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Divider(
              color: const Color(0xFF039BE5).withValues(alpha: 0.5),
              thickness: 1,
            ),
          ),
          _buildSummaryRow(
            'Ganancia por KM:',
            '\$${profitPerKm.toStringAsFixed(2)}',
            profitPerKm >= 0 ? const Color(0xFF039BE5) : Colors.orangeAccent,
            isBold: true,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String title,
    String amount,
    Color color, {
    bool isBold = false,
    double size = 16,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white70,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            fontSize: size - 2,
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: size,
          ),
        ),
      ],
    );
  }

  Widget _buildPieChart(
    BuildContext context,
    Map<String, double> data, {
    required bool isIncome,
  }) {
    final total = data.values.fold(0.0, (a, b) => a + b);

    final List<PieChartSectionData> sections = data.entries.map((entry) {
      final fontSize = 14.0;
      final radius = 60.0;
      final color = isIncome
          ? _getColorForPlatform(entry.key)
          : _getColorForCategory(entry.key);
      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: total > 0
            ? '${(entry.value / total * 100).toStringAsFixed(0)}%'
            : '0%',
        radius: radius,
        titleStyle: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: const Color(0xffffffff),
        ),
      );
    }).toList();

    return GlassCard(
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: sections,
                borderData: FlBorderData(show: false),
                sectionsSpace: 4,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: data.keys.map((key) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    color: isIncome
                        ? _getColorForPlatform(key)
                        : _getColorForCategory(key),
                  ),
                  const SizedBox(width: 4),
                  Text(key, style: const TextStyle(fontSize: 12)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _getColorForPlatform(String platform) {
    final colors = {
      'Uber': Colors.black87,
      'Didi': Colors.orange,
      'Cabify': Colors.deepPurple,
      'Rappi': Colors.redAccent,
      'PedidosYa': Colors.red,
    };
    return colors[platform] ?? Colors.teal;
  }

  Color _getColorForCategory(String category) {
    final colors = {
      'Combustible': Colors.orange,
      'Mantenimiento': Colors.blue,
      'Seguro': Colors.purple,
      'Limpieza': Colors.green,
      'Peajes': Colors.red,
      'Otros': Colors.grey,
    };
    return colors[category] ?? Colors.grey;
  }

  Future<void> _selectMonth(
    BuildContext context,
    IncomeProvider incomeProvider,
    ExpenseProvider expenseProvider,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: incomeProvider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      helpText: 'Seleccionar Mes',
    );
    if (picked != null) {
      incomeProvider.updateFilter(picked);
      expenseProvider.updateFilter(picked);
    }
  }
}
