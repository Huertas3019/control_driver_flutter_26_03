import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:myapp/models/expense_model.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/screens/reports/advanced_reports_screen.dart';
import 'package:myapp/services/analytics_engine.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  final vehicleA = Vehicle(
    id: 'v-1',
    userId: 'u-1',
    brand: 'Toyota',
    model: 'Corolla',
    year: 2022,
    plate: 'AA111AA',
    fuelEfficiency: 12.0,
    createdAt: Timestamp.fromDate(DateTime(2026, 1, 1)),
  );
  final vehicleB = Vehicle(
    id: 'v-2',
    userId: 'u-1',
    brand: 'Fiat',
    model: 'Cronos',
    year: 2023,
    plate: 'BB222BB',
    fuelEfficiency: 13.0,
    createdAt: Timestamp.fromDate(DateTime(2026, 1, 1)),
  );

  test('VehicleProvider supports Todos los vehículos and individual selection', () {
    final provider = VehicleProvider(
      null,
      initialVehicles: [vehicleA, vehicleB],
    );
    addTearDown(provider.dispose);

    expect(provider.isAllVehiclesSelected, isFalse);
    expect(provider.selectedVehicleId, 'v-1');
    expect(provider.matchesSelectedVehicle('v-1'), isTrue);
    expect(provider.matchesSelectedVehicle('v-2'), isFalse);

    provider.selectAllVehicles();
    expect(provider.isAllVehiclesSelected, isTrue);
    expect(provider.selectedVehicle, isNull);
    expect(provider.selectedVehicleId, isNull);
    expect(provider.matchesSelectedVehicle('v-1'), isTrue);
    expect(provider.matchesSelectedVehicle('v-2'), isTrue);

    provider.setSelectedVehicleId('v-2');
    expect(provider.isAllVehiclesSelected, isFalse);
    expect(provider.selectedVehicleId, 'v-2');
    expect(provider.matchesSelectedVehicle('v-1'), isFalse);
    expect(provider.matchesSelectedVehicle('v-2'), isTrue);

    provider.setSelectedVehicleId(VehicleProvider.allVehiclesId);
    expect(provider.isAllVehiclesSelected, isTrue);
  });

  test('AnalyticsEngine computes driver KPIs, breakdowns, weekday stats, and vehicle comparison', () {
    final incomes = [
      Income(
        id: 'i-1',
        vehicleId: 'v-1',
        userId: 'u-1',
        date: DateTime(2026, 3, 2), // Monday
        platform: 'Uber',
        initialOdometer: 1000,
        finalOdometer: 1120,
        kilometersDriven: 120,
        subtotalEarning: 10000,
        extraEarning: 2000,
        totalEarning: 12000,
        isCompleted: true,
      ),
      Income(
        id: 'i-2',
        vehicleId: 'v-2',
        userId: 'u-1',
        date: DateTime(2026, 3, 6), // Friday
        platform: 'Didi',
        initialOdometer: 2000,
        finalOdometer: 2080,
        kilometersDriven: 80,
        subtotalEarning: 8000,
        extraEarning: 0,
        totalEarning: 8000,
        isCompleted: true,
      ),
      Income(
        id: 'i-active',
        vehicleId: 'v-1',
        userId: 'u-1',
        date: DateTime(2026, 3, 7),
        platform: 'Uber',
        initialOdometer: 1120,
        isCompleted: false,
      ),
    ];

    final expenses = [
      Expense(
        id: 'e-1',
        vehicleId: 'v-1',
        userId: 'u-1',
        date: DateTime(2026, 3, 2),
        type: ExpenseType.nafta,
        amount: 2000,
        odometer: 1000,
        liters: 10,
        category: 'Combustible',
      ),
      Expense(
        id: 'e-2',
        vehicleId: 'v-1',
        userId: 'u-1',
        date: DateTime(2026, 3, 2),
        type: ExpenseType.nafta,
        amount: 2000,
        odometer: 1120,
        liters: 10,
        category: 'Combustible',
      ),
      Expense(
        id: 'e-3',
        vehicleId: 'v-2',
        userId: 'u-1',
        date: DateTime(2026, 3, 6),
        type: ExpenseType.otros,
        amount: 1000,
        odometer: 2080,
        category: 'Peajes',
      ),
    ];

    final kpis = AnalyticsEngine.computeKpis(incomes, expenses);
    expect(kpis.completedJourneys, 2);
    expect(kpis.grossIncome, 20000);
    expect(kpis.totalExpenses, 5000);
    expect(kpis.netEarnings, 15000);
    expect(kpis.totalKilometers, 200);
    expect(kpis.netPerKm, closeTo(75.0, 0.01));
    expect(kpis.expensePerKm, closeTo(25.0, 0.01));
    expect(kpis.profitMarginPercent, closeTo(75.0, 0.01));
    expect(kpis.kmPerLiter, closeTo(12.0, 0.01)); // 120 km / 10 L
    expect(kpis.fuelCostPerKm, closeTo(20.0, 0.01)); // 4000 / 200 km

    final byPlatform = AnalyticsEngine.incomeByPlatform(incomes);
    expect(byPlatform['Uber'], 12000);
    expect(byPlatform['Didi'], 8000);

    final byCategory = AnalyticsEngine.expensesByCategory(expenses);
    expect(byCategory['Combustible'], 4000);
    expect(byCategory['Peajes'], 1000);

    final period = AnalyticsEngine.periodBreakdown(
      incomes,
      expenses,
      byMonth: true,
    );
    expect(period.length, 1);
    expect(period.first.grossIncome, 20000);
    expect(period.first.expenses, 5000);
    expect(period.first.net, 15000);

    final weekdays = AnalyticsEngine.weekdayPerformance(incomes, expenses);
    expect(weekdays.length, 7);
    expect(weekdays[0].journeyCount, 1); // Monday
    expect(weekdays[4].journeyCount, 1); // Friday

    final comparison = AnalyticsEngine.vehicleComparison(incomes, expenses);
    expect(comparison.length, 2);
    expect(comparison.first.vehicleId, 'v-1');
    expect(comparison.first.netEarnings, 8000); // 12000 - 4000
    expect(comparison.last.vehicleId, 'v-2');
    expect(comparison.last.netEarnings, 7000); // 8000 - 1000
  });

  testWidgets('AdvancedReportsScreen filters by vehicle and displays new analytics cards', (
    tester,
  ) async {
    final vehicleProvider = VehicleProvider(
      null,
      initialVehicles: [vehicleA, vehicleB],
    )..selectAllVehicles();
    final incomeProvider = IncomeProvider(
      null,
      initialIncomes: [
        Income(
          id: 'i-1',
          vehicleId: 'v-1',
          userId: 'u-1',
          date: DateTime(2026, 3, 2),
          platform: 'Uber',
          initialOdometer: 1000,
          finalOdometer: 1100,
          kilometersDriven: 100,
          subtotalEarning: 10000,
          isCompleted: true,
        ),
        Income(
          id: 'i-2',
          vehicleId: 'v-2',
          userId: 'u-1',
          date: DateTime(2026, 3, 3),
          platform: 'Didi',
          initialOdometer: 2000,
          finalOdometer: 2050,
          kilometersDriven: 50,
          subtotalEarning: 5000,
          isCompleted: true,
        ),
      ],
    );
    final expenseProvider = ExpenseProvider(
      null,
      initialExpenses: [
        Expense(
          id: 'e-1',
          vehicleId: 'v-1',
          userId: 'u-1',
          date: DateTime(2026, 3, 2),
          type: ExpenseType.nafta,
          amount: 2000,
          odometer: 1100,
          liters: 10,
          category: 'Combustible',
        ),
      ],
    );

    addTearDown(vehicleProvider.dispose);
    addTearDown(incomeProvider.dispose);
    addTearDown(expenseProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<VehicleProvider>.value(value: vehicleProvider),
          ChangeNotifierProvider<IncomeProvider>.value(value: incomeProvider),
          ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
        ],
        child: const MaterialApp(home: AdvancedReportsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KPIs de Rentabilidad'), findsOneWidget);
    expect(find.text('Bruto vs. Gastos vs. Neto'), findsOneWidget);
    expect(find.text('Rendimiento por Día de Semana'), findsOneWidget);
    expect(find.text('Ingresos por Plataforma'), findsOneWidget);
    expect(find.text('Gastos por Categoría'), findsOneWidget);
    expect(find.text('Comparativa entre Vehículos'), findsOneWidget);

    // Switching to a single vehicle hides the multi-vehicle comparison card
    vehicleProvider.setSelectedVehicleId('v-1');
    await tester.pumpAndSettle();
    expect(find.text('Comparativa entre Vehículos'), findsNothing);
  });
}
