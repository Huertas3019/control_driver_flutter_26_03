import 'dart:math' as math;

import 'package:myapp/models/expense_model.dart';
import 'package:myapp/models/income_model.dart';

class AnalyticsInsight {
  const AnalyticsInsight({
    required this.label,
    required this.averageNetPerJourney,
    required this.journeyCount,
    required this.periodCount,
    required this.confidenceLowerBound,
    required this.confidenceUpperBound,
  });

  final String label;
  final double averageNetPerJourney;
  final int journeyCount;
  final int periodCount;
  final double confidenceLowerBound;
  final double confidenceUpperBound;
}

class AnalyticsEngine {
  static const int minimumInsightJourneys = 3;

  static double completedGrossIncome(Iterable<Income> incomes) {
    return incomes
        .where((income) => income.isCompleted)
        .fold<double>(
          0,
          (total, income) =>
              total +
              (income.subtotalEarning ?? 0) +
              (income.extraEarning ?? 0),
        );
  }

  static double totalExpenses(Iterable<Expense> expenses) {
    return expenses.fold<double>(0, (total, expense) => total + expense.amount);
  }

  static double netEarnings(
    Iterable<Income> incomes,
    Iterable<Expense> expenses,
  ) {
    return completedGrossIncome(incomes) - totalExpenses(expenses);
  }

  static List<AnalyticsInsight> bestDays(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final weeks = _collectPeriods(incomes, expenses, _weekStart);
    final valuesByWeekday = <int, List<double>>{};
    final weeksByWeekday = <int, Set<DateTime>>{};

    for (final entry in weeks.entries) {
      for (final weekdayEntry in entry.value.byWeekday.entries) {
        valuesByWeekday
            .putIfAbsent(weekdayEntry.key, () => [])
            .addAll(weekdayEntry.value);
        weeksByWeekday.putIfAbsent(weekdayEntry.key, () => {}).add(entry.key);
      }
    }

    final insights = <AnalyticsInsight>[];
    for (final entry in valuesByWeekday.entries) {
      if (entry.value.length < minimumInsightJourneys) continue;
      insights.add(
        _insight(
          label: _weekdayName(entry.key),
          values: entry.value,
          journeyCount: entry.value.length,
          periodCount: weeksByWeekday[entry.key]!.length,
        ),
      );
    }
    return _topInsights(insights);
  }

  static List<AnalyticsInsight> bestWeeks(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final periods = _collectPeriods(incomes, expenses, _weekStart);
    final insights = <AnalyticsInsight>[];

    for (final entry in periods.entries) {
      final values = entry.value.netPerJourney;
      if (values.length < minimumInsightJourneys) continue;

      final end = entry.key.add(const Duration(days: 6));
      insights.add(
        _insight(
          label: '${_formatDate(entry.key)}–${_formatDate(end)}',
          values: values,
          journeyCount: values.length,
          periodCount: 1,
        ),
      );
    }
    return _topInsights(insights);
  }

  static List<AnalyticsInsight> bestMonths(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final periods = _collectPeriods(incomes, expenses, _monthStart);
    final valuesByMonth = <int, List<double>>{};
    final journeysByMonth = <int, int>{};
    final periodsByMonth = <int, Set<DateTime>>{};

    for (final entry in periods.entries) {
      final month = entry.key.month;
      final values = entry.value.netPerJourney;
      valuesByMonth.putIfAbsent(month, () => []).addAll(values);
      journeysByMonth.update(
        month,
        (count) => count + values.length,
        ifAbsent: () => values.length,
      );
      periodsByMonth.putIfAbsent(month, () => {}).add(entry.key);
    }

    final insights = <AnalyticsInsight>[];
    for (final entry in valuesByMonth.entries) {
      if (entry.value.length < minimumInsightJourneys) continue;
      insights.add(
        _insight(
          label: _monthName(entry.key),
          values: entry.value,
          journeyCount: journeysByMonth[entry.key]!,
          periodCount: periodsByMonth[entry.key]!.length,
        ),
      );
    }
    return _topInsights(insights);
  }

  static String getBestDaysText(List<Income> incomes, List<Expense> expenses) {
    final insights = bestDays(incomes, expenses);
    if (insights.isEmpty) {
      return _insufficientDataMessage('días de trabajo');
    }
    return 'Días con mayor neto promedio por jornada '
        '(estimado con gastos semanales prorrateados por vehículo): '
        '${_formatInsights(insights)}.';
  }

  static String getBestWeeksText(List<Income> incomes, List<Expense> expenses) {
    final insights = bestWeeks(incomes, expenses);
    if (insights.isEmpty) {
      return _insufficientDataMessage('semanas calendario');
    }
    return 'Semanas calendario de lunes a domingo con mayor neto promedio '
        'por jornada (estimado con gastos prorrateados por vehículo): '
        '${_formatInsights(insights)}.';
  }

  static String getBestMonthsText(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final insights = bestMonths(incomes, expenses);
    if (insights.isEmpty) {
      return _insufficientDataMessage('meses');
    }
    return 'Meses calendario con mayor neto promedio por jornada '
        '(estimado con gastos prorrateados por vehículo; comparación '
        'histórica): ${_formatInsights(insights)}.';
  }

  static Map<DateTime, _PeriodSummary> _collectPeriods(
    List<Income> incomes,
    List<Expense> expenses,
    DateTime Function(DateTime) periodStart,
  ) {
    final periodsByVehicle =
        <({DateTime start, String vehicleId}), _VehiclePeriod>{};

    for (final income in incomes.where((income) => income.isCompleted)) {
      final key = (
        start: periodStart(income.date),
        vehicleId: income.vehicleId,
      );
      periodsByVehicle.putIfAbsent(key, _VehiclePeriod.new).incomes.add(income);
    }

    for (final expense in expenses) {
      final key = (
        start: periodStart(expense.date),
        vehicleId: expense.vehicleId,
      );
      periodsByVehicle.putIfAbsent(key, _VehiclePeriod.new).expenses +=
          expense.amount;
    }

    final periods = <DateTime, _PeriodSummary>{};
    for (final entry in periodsByVehicle.entries) {
      final vehiclePeriod = entry.value;
      if (vehiclePeriod.incomes.isEmpty) continue;

      // Allocate each vehicle's recorded expenses only across its completed
      // journeys in the same calendar period.
      final expensePerJourney =
          vehiclePeriod.expenses / vehiclePeriod.incomes.length;
      final summary = periods.putIfAbsent(entry.key.start, _PeriodSummary.new);

      for (final income in vehiclePeriod.incomes) {
        final net = _grossIncome(income) - expensePerJourney;
        summary.netPerJourney.add(net);
        summary.byWeekday.putIfAbsent(income.date.weekday, () => []).add(net);
      }
    }
    return periods;
  }

  static AnalyticsInsight _insight({
    required String label,
    required List<double> values,
    required int journeyCount,
    required int periodCount,
  }) {
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values.fold<double>(
          0,
          (sum, value) => sum + (value - mean) * (value - mean),
        ) /
        (values.length - 1);
    final standardError = math.sqrt(variance) / math.sqrt(values.length);
    final margin = _tCritical95(values.length) * standardError;

    return AnalyticsInsight(
      label: label,
      averageNetPerJourney: mean,
      journeyCount: journeyCount,
      periodCount: periodCount,
      confidenceLowerBound: mean - margin,
      confidenceUpperBound: mean + margin,
    );
  }

  static List<AnalyticsInsight> _topInsights(List<AnalyticsInsight> insights) {
    insights.sort((a, b) {
      final averageOrder = b.averageNetPerJourney.compareTo(
        a.averageNetPerJourney,
      );
      return averageOrder != 0 ? averageOrder : a.label.compareTo(b.label);
    });
    return insights.take(2).toList();
  }

  static String _formatInsights(List<AnalyticsInsight> insights) {
    return insights
        .map((insight) {
          final periodDescription = insight.periodCount > 1
              ? ' en ${insight.periodCount} periodos'
              : '';
          return '${insight.label}: \$${insight.averageNetPerJourney.toStringAsFixed(2)} '
              'por jornada; ${insight.journeyCount} jornadas$periodDescription; '
              'IC 95% aprox. \$${insight.confidenceLowerBound.toStringAsFixed(2)} a '
              '\$${insight.confidenceUpperBound.toStringAsFixed(2)}';
        })
        .join('; ');
  }

  static String _insufficientDataMessage(String groupName) {
    return 'Aún no hay suficientes jornadas completadas para identificar '
        'los mejores $groupName. Se requieren al menos '
        '$minimumInsightJourneys jornadas por grupo.';
  }

  static double _grossIncome(Income income) {
    return (income.subtotalEarning ?? 0) + (income.extraEarning ?? 0);
  }

  static DateTime _weekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  static DateTime _monthStart(DateTime date) {
    return DateTime(date.year, date.month);
  }

  static double _tCritical95(int sampleSize) {
    const tCriticalByDegreesOfFreedom = <double>[
      12.706,
      4.303,
      3.182,
      2.776,
      2.571,
      2.447,
      2.365,
      2.306,
      2.262,
      2.228,
      2.201,
      2.179,
      2.160,
      2.145,
      2.131,
      2.120,
      2.110,
      2.101,
      2.093,
      2.086,
      2.080,
      2.074,
      2.069,
      2.064,
      2.060,
      2.056,
      2.052,
      2.048,
      2.045,
      2.042,
    ];
    final degreesOfFreedom = sampleSize - 1;
    if (degreesOfFreedom <= tCriticalByDegreesOfFreedom.length) {
      return tCriticalByDegreesOfFreedom[degreesOfFreedom - 1];
    }
    const z = 1.959963984540054;
    final degrees = degreesOfFreedom.toDouble();
    final z2 = z * z;
    final z3 = z2 * z;
    final z5 = z3 * z2;
    final z7 = z5 * z2;
    return z +
        (z3 + z) / (4 * degrees) +
        (5 * z5 + 16 * z3 + 3 * z) / (96 * degrees * degrees) +
        (3 * z7 + 19 * z5 + 17 * z3 - 15 * z) /
            (384 * degrees * degrees * degrees);
  }

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static String _weekdayName(int weekday) {
    const names = [
      'lunes',
      'martes',
      'miércoles',
      'jueves',
      'viernes',
      'sábado',
      'domingo',
    ];
    return names[weekday - 1];
  }

  static String _monthName(int month) {
    const names = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    return names[month - 1];
  }
}

class _VehiclePeriod {
  final List<Income> incomes = [];
  double expenses = 0;
}

class _PeriodSummary {
  final List<double> netPerJourney = [];
  final Map<int, List<double>> byWeekday = {};
}
