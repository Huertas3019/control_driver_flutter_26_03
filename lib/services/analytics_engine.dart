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

  static DriverKpis computeKpis(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final completed = incomes.where((i) => i.isCompleted).toList();
    final gross = completedGrossIncome(completed);
    final totalExp = totalExpenses(expenses);
    final net = gross - totalExp;
    final kms = completed.fold<int>(0, (s, i) => s + i.kilometersDriven);
    final journeyCount = completed.length;

    final fuelExpenses = expenses
        .where((e) => e.category == 'Combustible' || e.type == ExpenseType.nafta)
        .toList();
    final fuelCost = fuelExpenses.fold<double>(0, (s, e) => s + e.amount);
    final fuelLiters = fuelExpenses.fold<double>(
      0,
      (s, e) => s + (e.liters ?? 0.0),
    );

    final kmPerLiter = _computeKmPerLiter(fuelExpenses, kms, fuelLiters);

    return DriverKpis(
      completedJourneys: journeyCount,
      grossIncome: gross,
      totalExpenses: totalExp,
      netEarnings: net,
      totalKilometers: kms,
      grossPerKm: kms > 0 ? gross / kms : 0.0,
      expensePerKm: kms > 0 ? totalExp / kms : 0.0,
      netPerKm: kms > 0 ? net / kms : 0.0,
      netPerJourney: journeyCount > 0 ? net / journeyCount : 0.0,
      profitMarginPercent: gross > 0 ? (net / gross) * 100 : 0.0,
      totalFuelLiters: fuelLiters,
      totalFuelCost: fuelCost,
      kmPerLiter: kmPerLiter,
      fuelCostPerKm: kms > 0 ? fuelCost / kms : 0.0,
    );
  }

  static double? _computeKmPerLiter(
    List<Expense> fuelExpenses,
    int fallbackKms,
    double totalFuelLiters,
  ) {
    if (totalFuelLiters <= 0) return null;

    // Prefer odometer delta between consecutive refuels per vehicle when available.
    final byVehicle = <String, List<Expense>>{};
    for (final e in fuelExpenses) {
      if ((e.liters ?? 0) > 0 && e.odometer > 0) {
        byVehicle.putIfAbsent(e.vehicleId, () => []).add(e);
      }
    }

    int spanKm = 0;
    double spanLiters = 0;
    for (final list in byVehicle.values) {
      if (list.length < 2) continue;
      list.sort((a, b) => a.odometer.compareTo(b.odometer));
      final delta = list.last.odometer - list.first.odometer;
      if (delta <= 0) continue;
      final litersAfterFirst = list
          .skip(1)
          .fold<double>(0, (s, e) => s + (e.liters ?? 0));
      if (litersAfterFirst > 0) {
        spanKm += delta;
        spanLiters += litersAfterFirst;
      }
    }

    if (spanKm > 0 && spanLiters > 0) {
      return spanKm / spanLiters;
    }
    if (fallbackKms > 0) {
      return fallbackKms / totalFuelLiters;
    }
    return null;
  }

  static Map<String, double> incomeByPlatform(Iterable<Income> incomes) {
    final map = <String, double>{};
    for (final income in incomes) {
      if (!income.isCompleted) continue;
      final amount = _grossIncome(income);
      if (amount <= 0) continue;
      map.update(
        income.platform,
        (v) => v + amount,
        ifAbsent: () => amount,
      );
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map<String, double>.fromEntries(sorted);
  }

  static Map<String, double> expensesByCategory(Iterable<Expense> expenses) {
    final map = <String, double>{};
    for (final expense in expenses) {
      if (expense.amount <= 0) continue;
      map.update(
        expense.category,
        (v) => v + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map<String, double>.fromEntries(sorted);
  }

  static List<PeriodFinancialPoint> periodBreakdown(
    List<Income> incomes,
    List<Expense> expenses, {
    required bool byMonth,
  }) {
    final grossMap = <DateTime, double>{};
    final expMap = <DateTime, double>{};

    DateTime bucket(DateTime date) =>
        byMonth ? DateTime(date.year, date.month) : DateTime(date.year, date.month, date.day);

    for (final income in incomes) {
      if (!income.isCompleted) continue;
      final key = bucket(income.date);
      grossMap.update(key, (v) => v + _grossIncome(income), ifAbsent: () => _grossIncome(income));
    }
    for (final expense in expenses) {
      final key = bucket(expense.date);
      expMap.update(key, (v) => v + expense.amount, ifAbsent: () => expense.amount);
    }

    final keys = {...grossMap.keys, ...expMap.keys}.toList()..sort();
    return keys
        .map(
          (k) => PeriodFinancialPoint(
            period: k,
            grossIncome: grossMap[k] ?? 0.0,
            expenses: expMap[k] ?? 0.0,
          ),
        )
        .toList();
  }

  static List<WeekdayPerformance> weekdayPerformance(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final weeks = _collectPeriods(incomes, expenses, _weekStart);
    final totalsByWeekday = <int, double>{for (var i = 1; i <= 7; i++) i: 0.0};
    final countsByWeekday = <int, int>{for (var i = 1; i <= 7; i++) i: 0};

    for (final week in weeks.values) {
      for (final entry in week.byWeekday.entries) {
        for (final val in entry.value) {
          totalsByWeekday[entry.key] = (totalsByWeekday[entry.key] ?? 0) + val;
          countsByWeekday[entry.key] = (countsByWeekday[entry.key] ?? 0) + 1;
        }
      }
    }

    const shortLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return List.generate(7, (idx) {
      final weekday = idx + 1;
      final count = countsByWeekday[weekday] ?? 0;
      final total = totalsByWeekday[weekday] ?? 0.0;
      return WeekdayPerformance(
        weekday: weekday,
        shortLabel: shortLabels[idx],
        fullLabel: _weekdayName(weekday),
        journeyCount: count,
        averageNet: count > 0 ? total / count : 0.0,
        totalNet: total,
      );
    });
  }

  static List<VehicleSummary> vehicleComparison(
    List<Income> incomes,
    List<Expense> expenses,
  ) {
    final byVehicleIncomes = <String, List<Income>>{};
    final byVehicleExpenses = <String, List<Expense>>{};

    for (final i in incomes) {
      if (!i.isCompleted || i.vehicleId.isEmpty) continue;
      byVehicleIncomes.putIfAbsent(i.vehicleId, () => []).add(i);
    }
    for (final e in expenses) {
      if (e.vehicleId.isEmpty) continue;
      byVehicleExpenses.putIfAbsent(e.vehicleId, () => []).add(e);
    }

    final vehicleIds = {...byVehicleIncomes.keys, ...byVehicleExpenses.keys};
    final summaries = <VehicleSummary>[];
    for (final id in vehicleIds) {
      final vIncomes = byVehicleIncomes[id] ?? const <Income>[];
      final vExpenses = byVehicleExpenses[id] ?? const <Expense>[];
      final gross = completedGrossIncome(vIncomes);
      final exp = totalExpenses(vExpenses);
      final kms = vIncomes.fold<int>(0, (s, i) => s + i.kilometersDriven);
      final net = gross - exp;
      summaries.add(
        VehicleSummary(
          vehicleId: id,
          completedJourneys: vIncomes.length,
          totalKilometers: kms,
          grossIncome: gross,
          totalExpenses: exp,
          netEarnings: net,
          netPerKm: kms > 0 ? net / kms : 0.0,
        ),
      );
    }
    summaries.sort((a, b) => b.netEarnings.compareTo(a.netEarnings));
    return summaries;
  }
}

class DriverKpis {
  const DriverKpis({
    required this.completedJourneys,
    required this.grossIncome,
    required this.totalExpenses,
    required this.netEarnings,
    required this.totalKilometers,
    required this.grossPerKm,
    required this.expensePerKm,
    required this.netPerKm,
    required this.netPerJourney,
    required this.profitMarginPercent,
    required this.totalFuelLiters,
    required this.totalFuelCost,
    required this.kmPerLiter,
    required this.fuelCostPerKm,
  });

  final int completedJourneys;
  final double grossIncome;
  final double totalExpenses;
  final double netEarnings;
  final int totalKilometers;
  final double grossPerKm;
  final double expensePerKm;
  final double netPerKm;
  final double netPerJourney;
  final double profitMarginPercent;
  final double totalFuelLiters;
  final double totalFuelCost;
  final double? kmPerLiter;
  final double fuelCostPerKm;
}

class PeriodFinancialPoint {
  const PeriodFinancialPoint({
    required this.period,
    required this.grossIncome,
    required this.expenses,
  });

  final DateTime period;
  final double grossIncome;
  final double expenses;
  double get net => grossIncome - expenses;
}

class WeekdayPerformance {
  const WeekdayPerformance({
    required this.weekday,
    required this.shortLabel,
    required this.fullLabel,
    required this.journeyCount,
    required this.averageNet,
    required this.totalNet,
  });

  final int weekday;
  final String shortLabel;
  final String fullLabel;
  final int journeyCount;
  final double averageNet;
  final double totalNet;
}

class VehicleSummary {
  const VehicleSummary({
    required this.vehicleId,
    required this.completedJourneys,
    required this.totalKilometers,
    required this.grossIncome,
    required this.totalExpenses,
    required this.netEarnings,
    required this.netPerKm,
  });

  final String vehicleId;
  final int completedJourneys;
  final int totalKilometers;
  final double grossIncome;
  final double totalExpenses;
  final double netEarnings;
  final double netPerKm;
}

class _VehiclePeriod {
  final List<Income> incomes = [];
  double expenses = 0;
}

class _PeriodSummary {
  final List<double> netPerJourney = [];
  final Map<int, List<double>> byWeekday = {};
}
