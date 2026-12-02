import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/expense_model.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/services/analytics_engine.dart';

void main() {
  group('AnalyticsEngine', () {
    test('groups calendar weeks across month and year boundaries', () {
      final incomes = [
        _income(DateTime(2024, 12, 30), gross: 100),
        _income(DateTime(2024, 12, 31), gross: 200),
        _income(DateTime(2025, 1, 1), gross: 300),
      ];
      final expenses = [_expense(DateTime(2025, 1, 3), amount: 90)];

      final insight = AnalyticsEngine.bestWeeks(incomes, expenses).single;

      expect(insight.label, '30/12/2024–05/01/2025');
      expect(insight.journeyCount, 3);
      expect(insight.averageNetPerJourney, 170);
      expect(insight.confidenceLowerBound, lessThan(170));
      expect(insight.confidenceUpperBound, greaterThan(170));
    });

    test('prorates expenses per vehicle and journey within each week', () {
      final incomes = [
        _income(DateTime(2025, 2, 3), gross: 100, vehicleId: 'vehicle-a'),
        _income(DateTime(2025, 2, 4), gross: 100, vehicleId: 'vehicle-a'),
        _income(DateTime(2025, 2, 5), gross: 100, vehicleId: 'vehicle-a'),
        _income(DateTime(2025, 2, 6), gross: 500, vehicleId: 'vehicle-b'),
      ];
      final expenses = [
        _expense(DateTime(2025, 2, 7), amount: 90, vehicleId: 'vehicle-a'),
        _expense(DateTime(2025, 2, 7), amount: 100, vehicleId: 'vehicle-b'),
      ];

      final insight = AnalyticsEngine.bestWeeks(incomes, expenses).single;

      expect(insight.journeyCount, 4);
      expect(insight.averageNetPerJourney, 152.5);
    });

    test('weekday insight aggregates same weekday across weeks', () {
      final incomes = [
        _income(DateTime(2025, 3, 3), gross: 100),
        _income(DateTime(2025, 3, 10), gross: 120),
        _income(DateTime(2025, 3, 17), gross: 140),
      ];
      final expenses = [
        _expense(DateTime(2025, 3, 4), amount: 30),
        _expense(DateTime(2025, 3, 11), amount: 30),
        _expense(DateTime(2025, 3, 18), amount: 30),
      ];

      final insight = AnalyticsEngine.bestDays(incomes, expenses).single;

      expect(insight.label, 'lunes');
      expect(insight.journeyCount, 3);
      expect(insight.periodCount, 3);
      expect(insight.averageNetPerJourney, 90);
    });

    test(
      'month comparisons combine years and report the number of periods',
      () {
        final incomes = [
          _income(DateTime(2023, 1, 5), gross: 100),
          _income(DateTime(2024, 1, 5), gross: 200),
          _income(DateTime(2025, 1, 5), gross: 300),
        ];

        final insight = AnalyticsEngine.bestMonths(incomes, const []).single;

        expect(insight.label, 'enero');
        expect(insight.journeyCount, 3);
        expect(insight.periodCount, 3);
        expect(insight.averageNetPerJourney, 200);
      },
    );

    test('does not publish comparisons with fewer than three journeys', () {
      final incomes = [
        _income(DateTime(2025, 4, 7), gross: 100),
        _income(DateTime(2025, 4, 8), gross: 120),
      ];

      expect(AnalyticsEngine.bestWeeks(incomes, const []), isEmpty);
      expect(
        AnalyticsEngine.getBestWeeksText(incomes, const []),
        contains('al menos 3 jornadas'),
      );
    });

    test(
      'net earnings exclude incomplete shifts and subtract actual expenses',
      () {
        final incomes = [
          _income(DateTime(2025, 5, 1), gross: 200),
          _income(DateTime(2025, 5, 2), gross: 900, isCompleted: false),
        ];

        expect(
          AnalyticsEngine.netEarnings(incomes, [
            _expense(DateTime(2025, 5, 2), amount: 50),
          ]),
          150,
        );
      },
    );
  });
}

Income _income(
  DateTime date, {
  required double gross,
  String vehicleId = 'vehicle-a',
  bool isCompleted = true,
}) {
  return Income(
    vehicleId: vehicleId,
    userId: 'user-1',
    date: date,
    platform: 'Uber',
    initialOdometer: 1000,
    subtotalEarning: gross,
    isCompleted: isCompleted,
  );
}

Expense _expense(
  DateTime date, {
  required double amount,
  String vehicleId = 'vehicle-a',
}) {
  return Expense(
    vehicleId: vehicleId,
    userId: 'user-1',
    date: date,
    type: ExpenseType.nafta,
    amount: amount,
    odometer: 1000,
    category: 'Combustible',
  );
}
