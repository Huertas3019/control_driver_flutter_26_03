import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/services/analytics_engine.dart';
import 'package:myapp/theme/app_theme.dart';

class ReportsWidgets {
  static Widget buildReports(
    BuildContext context,
    ExpenseProvider expenseProvider,
    IncomeProvider incomeProvider, {
    VehicleProvider? vehicleProvider,
  }) {
    final incomes = incomeProvider.filteredIncomes
        .where((i) => vehicleProvider?.matchesSelectedVehicle(i.vehicleId) ?? true)
        .toList();
    final expenses = expenseProvider.filteredExpenses
        .where((e) => vehicleProvider?.matchesSelectedVehicle(e.vehicleId) ?? true)
        .toList();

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFinancialSummary(
          context,
          totalGrossIncome,
          totalExpenses,
          realBalance,
        ),
        const SizedBox(height: AppSpacing.lg),
        _buildPerformanceMetrics(
          context,
          totalGrossIncome,
          totalExpenses,
          totalKms,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Distribución de Ingresos por Plataforma',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        incomeByPlatform.isEmpty
            ? const Center(child: Text('No hay datos de ingresos.'))
            : _buildPieChart(context, incomeByPlatform, isIncome: true),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Distribución de Gastos Reales',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        expenses.isEmpty
            ? const Center(child: Text('No hay datos de gastos.'))
            : _buildPieChart(context, expenseByCategory, isIncome: false),
      ],
    );
  }

  static Widget _buildFinancialSummary(
    BuildContext context,
    double grossIncome,
    double expenses,
    double balance,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Text(
              'Resumen Financiero Real',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildSummaryRow(
              context,
              'Ingresos Brutos:',
              '\$${grossIncome.toStringAsFixed(2)}',
              colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildSummaryRow(
              context,
              'Gastos Reales:',
              '\$${expenses.toStringAsFixed(2)}',
              colorScheme.error,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(color: colorScheme.outlineVariant, thickness: 1),
            ),
            _buildSummaryRow(
              context,
              'Neto de jornadas:',
              '\$${balance.toStringAsFixed(2)}',
              balance >= 0 ? colorScheme.primary : colorScheme.error,
              isBold: true,
              size: 20,
            ),
            const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            Text(
              'Ingresos brutos de jornadas completadas menos gastos registrados.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildPerformanceMetrics(
    BuildContext context,
    double income,
    double expenses,
    int kms,
  ) {
    final earningsPerKm = kms > 0 ? income / kms : 0.0;
    final costPerKm = kms > 0 ? expenses / kms : 0.0;
    final profitPerKm = earningsPerKm - costPerKm;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Text(
              'Rendimiento por KM',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildSummaryRow(
              context,
              'Kilómetros Totales:',
              '$kms km',
              colorScheme.onSurface,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildSummaryRow(
              context,
              'Recaudado por KM:',
              '\$${earningsPerKm.toStringAsFixed(2)}',
              colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildSummaryRow(
              context,
              'Gasto Real por KM:',
              '\$${costPerKm.toStringAsFixed(2)}',
              colorScheme.error,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(color: colorScheme.outlineVariant, thickness: 1),
            ),
            _buildSummaryRow(
              context,
              'Ganancia por KM:',
              '\$${profitPerKm.toStringAsFixed(2)}',
              profitPerKm >= 0 ? colorScheme.primary : colorScheme.error,
              isBold: true,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildSummaryRow(
    BuildContext context,
    String title,
    String amount,
    Color color, {
    bool isBold = false,
    double size = 16,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: size - 2,
            ),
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

  static Widget _buildPieChart(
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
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
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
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
                    const SizedBox(width: AppSpacing.xs),
                    Text(key, style: const TextStyle(fontSize: 12)),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  static Color _getColorForPlatform(String platform) {
    final colors = {
      'Uber': Colors.black87,
      'Didi': Colors.orange,
      'Cabify': Colors.deepPurple,
      'Rappi': Colors.redAccent,
      'PedidosYa': Colors.red,
    };
    return colors[platform] ?? Colors.teal;
  }

  static Color _getColorForCategory(String category) {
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
}
