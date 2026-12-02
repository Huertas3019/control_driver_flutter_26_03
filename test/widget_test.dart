import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/models/expense_model.dart';
import 'package:myapp/models/income_model.dart';
import 'package:myapp/models/platform_model.dart';
import 'package:myapp/models/vehicle_model.dart';
import 'package:myapp/providers/expense_provider.dart';
import 'package:myapp/providers/income_provider.dart';
import 'package:myapp/providers/maintenance_provider.dart';
import 'package:myapp/providers/platform_provider.dart';
import 'package:myapp/providers/theme_provider.dart';
import 'package:myapp/providers/vehicle_provider.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/firestore_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ThemeProvider starts with system mode', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ThemeProvider();

    await provider.setSystemTheme();

    expect(provider.themeMode, ThemeMode.system);
  });

  test('ThemeProvider toggles and saves the theme', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ThemeProvider();

    await provider.toggleTheme();
    expect(provider.themeMode, ThemeMode.light);

    await provider.toggleTheme();
    expect(provider.themeMode, ThemeMode.dark);
  });

  test('Auth errors are translated to user-friendly messages', () {
    expect(
      AuthService.messageForAuthException(
        FirebaseAuthException(code: 'wrong-password'),
      ),
      'Correo o contraseña incorrectos.',
    );
    expect(
      AuthService.messageForAuthException(
        FirebaseAuthException(code: 'network-request-failed'),
      ),
      'No hay conexión. Revisa tu red e intenta nuevamente.',
    );
    expect(
      AuthService.messageForAuthException(
        FirebaseAuthException(code: 'unrecognized-code'),
      ),
      'No fue posible autenticarte. Intenta nuevamente.',
    );
  });

  test('Income and expense dates persist as Firestore Timestamps', () {
    final date = DateTime(2026, 2, 1, 12, 30);
    final income = Income(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: date,
      platform: 'Uber',
      initialOdometer: 1000,
    );
    final expense = Expense(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: date,
      type: ExpenseType.nafta,
      amount: 500,
      odometer: 1000,
      category: 'Combustible',
    );

    final incomeJson = income.toJson();
    final expenseJson = expense.toJson();
    expect(incomeJson['date'], isA<Timestamp>());
    expect(expenseJson['date'], isA<Timestamp>());
    expect(Income.fromJson(incomeJson).date, date);
    expect(Expense.fromJson(expenseJson).date, date);

    incomeJson['date'] = date.toIso8601String();
    expenseJson['date'] = date.toIso8601String();
    expect(Income.fromJson(incomeJson).date, date);
    expect(Expense.fromJson(expenseJson).date, date);
  });

  test(
    'MaintenanceProvider uses FirestoreService for collection access',
    () async {
      final firestoreService = _TrackingFirestoreService()
        ..collectionDocuments['maintenances'] = [
          {
            'userId': 'user-1',
            'vehicleId': 'vehicle-1',
            'description': 'Cambio de aceite',
            'lastMaintenanceKm': 1000,
            'intervalKm': 5000,
          },
        ];
      final provider = MaintenanceProvider(
        null,
        firestoreService: firestoreService,
      )..updateUserId('user-1');
      await Future<void>.delayed(Duration.zero);

      expect(firestoreService.getCollectionPaths, ['maintenances']);
      expect(provider.maintenances.single.id, 'maintenance-1');
      expect(provider.maintenances.single.nextDueKm, 6000);
      await firestoreService.close();
    },
  );

  test('IncomeProvider filters the selected month and year', () {
    final january = Income(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: DateTime(2026, 1, 10),
      platform: 'Uber',
      initialOdometer: 1000,
    );
    final february = january.copyWith(date: DateTime(2026, 2, 10));
    final provider = IncomeProvider(
      'user-1',
      initialIncomes: [january, february],
    );

    provider.updateFilter(DateTime(2026, 2, 1));

    expect(provider.filteredIncomes, [february]);
  });

  test('ExpenseProvider filters expenses by the selected month and year', () {
    final januaryFuel = Expense(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: DateTime(2026, 1, 5),
      type: ExpenseType.nafta,
      amount: 500,
      odometer: 1000,
      category: 'Combustible',
    );
    final februaryFuel = januaryFuel.copyWith(date: DateTime(2026, 2, 5));
    final provider = ExpenseProvider(
      'user-1',
      initialExpenses: [januaryFuel, februaryFuel],
    );

    provider.updateFilter(DateTime(2026, 2, 1));

    expect(provider.filteredExpenses, [februaryFuel]);
  });

  test('IncomeProvider rejects a duplicate active workday', () async {
    final activeIncome = Income(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: DateTime(2026, 2, 1),
      platform: 'Uber',
      initialOdometer: 1000,
      isCompleted: false,
    );
    final duplicate = activeIncome.copyWith(id: null);
    final provider = IncomeProvider('user-1', initialIncomes: [activeIncome]);

    await expectLater(
      provider.addIncome(duplicate),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('Ya tienes una jornada en curso'),
        ),
      ),
    );
    expect(provider.errorMessage, 'Ya tienes una jornada en curso.');
    provider.clearError();
    expect(provider.errorMessage, isNull);
  });

  test('Providers can be integrated without a Firebase user', () {
    final incomeProvider = IncomeProvider(null);
    final expenseProvider = ExpenseProvider(null);

    expect(incomeProvider.userId, isNull);
    expect(incomeProvider.incomes, isEmpty);
    expect(expenseProvider.userId, isNull);
    expect(expenseProvider.expenses, isEmpty);
  });

  test('User changes cancel subscriptions and clear provider data', () async {
    final firestoreService = _TrackingFirestoreService();
    final income = Income(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: DateTime(2026, 2, 1),
      platform: 'Uber',
      initialOdometer: 1000,
    );
    final expense = Expense(
      vehicleId: 'vehicle-1',
      userId: 'user-1',
      date: DateTime(2026, 2, 1),
      type: ExpenseType.nafta,
      amount: 500,
      odometer: 1000,
      category: 'Combustible',
    );
    final vehicle = Vehicle(
      id: 'vehicle-1',
      userId: 'user-1',
      brand: 'Marca',
      model: 'Modelo',
      year: 2025,
      plate: 'ABC123',
      fuelEfficiency: 12,
      createdAt: Timestamp.now(),
    );
    final platform = Platform(id: 'platform-1', userId: 'user-1', name: 'Uber');

    final incomeProvider = IncomeProvider(
      'user-1',
      firestoreService: firestoreService,
      initialIncomes: [income],
    );
    final expenseProvider = ExpenseProvider(
      'user-1',
      firestoreService: firestoreService,
      initialExpenses: [expense],
    );
    final vehicleProvider = VehicleProvider(
      'user-1',
      firestoreService: firestoreService,
      initialVehicles: [vehicle],
    );
    final platformProvider = PlatformProvider(
      'user-1',
      firestoreService: firestoreService,
      initialPlatforms: [platform],
    );
    final providers = [
      incomeProvider.setUserId,
      expenseProvider.setUserId,
      vehicleProvider.setUserId,
      platformProvider.setUserId,
    ];

    for (final setUserId in providers) {
      setUserId('user-2');
    }
    expect(firestoreService.subscriptionCount, 4);

    for (final setUserId in providers) {
      setUserId(null);
    }
    await Future<void>.delayed(Duration.zero);

    expect(firestoreService.cancelCount, 4);
    expect(incomeProvider.incomes, isEmpty);
    expect(expenseProvider.expenses, isEmpty);
    expect(vehicleProvider.vehicles, isEmpty);
    expect(vehicleProvider.selectedVehicle, isNull);
    expect(platformProvider.platforms, isEmpty);
    expect(incomeProvider.isLoading, isFalse);
    expect(expenseProvider.isLoading, isFalse);
    expect(vehicleProvider.isLoading, isFalse);
    expect(platformProvider.isLoading, isFalse);
    expect(incomeProvider.userId, isNull);
    expect(expenseProvider.userId, isNull);
    expect(vehicleProvider.userId, isNull);
    expect(platformProvider.userId, isNull);
    await firestoreService.close();
  });

  test(
    'CRUD operations generate IDs for creates and reject missing IDs',
    () async {
      final firestoreService = _TrackingFirestoreService();
      final vehicle = Vehicle(
        userId: 'user-1',
        brand: 'Marca',
        model: 'Modelo',
        year: 2025,
        plate: 'ABC123',
        fuelEfficiency: 12,
        createdAt: Timestamp.now(),
      );
      final income = Income(
        vehicleId: 'vehicle-1',
        userId: 'user-1',
        date: DateTime(2026, 2, 1),
        platform: 'Uber',
        initialOdometer: 1000,
      );
      final expense = Expense(
        vehicleId: 'vehicle-1',
        userId: 'user-1',
        date: DateTime(2026, 2, 1),
        type: ExpenseType.nafta,
        amount: 500,
        odometer: 1000,
        category: 'Combustible',
      );
      final vehicleProvider = VehicleProvider(
        null,
        firestoreService: firestoreService,
      );
      final incomeProvider = IncomeProvider(
        null,
        firestoreService: firestoreService,
      );
      final expenseProvider = ExpenseProvider(
        null,
        firestoreService: firestoreService,
      );

      await vehicleProvider.addVehicle(vehicle);
      await vehicleProvider.addVehicle(vehicle.copyWith(id: '   '));
      await incomeProvider.addIncome(income);
      await expenseProvider.addExpense(expense);

      expect(firestoreService.setDocumentIds, hasLength(4));
      expect(
        firestoreService.setDocumentIds.every((id) => id.isNotEmpty),
        isTrue,
      );
      expect(
        firestoreService.setDocumentData.every((data) => data['id'] != null),
        isTrue,
      );
      await expectLater(
        vehicleProvider.updateVehicle(vehicle),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        vehicleProvider.updateVehicle(vehicle.copyWith(id: '   ')),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        vehicleProvider.deleteVehicle(vehicle),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        incomeProvider.updateIncome(income),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        incomeProvider.deleteIncome(income),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        expenseProvider.updateExpense(expense),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        expenseProvider.deleteExpense(expense),
        throwsA(isA<ArgumentError>()),
      );
      expect(firestoreService.updateDocumentIds, isEmpty);
      expect(firestoreService.deleteDocumentIds, isEmpty);
      await firestoreService.close();
    },
  );
}

class _TrackingFirestoreService extends FirestoreService {
  final List<StreamController<List<dynamic>>> _controllers = [];
  final Map<String, List<Map<String, dynamic>>> collectionDocuments = {};
  final List<String> getCollectionPaths = [];
  final List<String> setDocumentIds = [];
  final List<Map<String, dynamic>> setDocumentData = [];
  final List<String> updateDocumentIds = [];
  final List<String> deleteDocumentIds = [];
  int cancelCount = 0;

  int get subscriptionCount => _controllers.length;

  @override
  Future<List<T>> getCollection<T>({
    required String path,
    required T Function(Map<String, dynamic>? data, String documentID) builder,
    Query Function(Query query)? queryBuilder,
  }) async {
    getCollectionPaths.add(path);
    return (collectionDocuments[path] ?? const [])
        .asMap()
        .entries
        .map((entry) => builder(entry.value, 'maintenance-${entry.key + 1}'))
        .toList();
  }

  @override
  Future<void> setDocument(
    String collectionPath,
    String docId,
    Map<String, dynamic> data,
  ) async {
    setDocumentIds.add(docId);
    setDocumentData.add(data);
  }

  @override
  Future<void> updateDocument(
    String collectionPath,
    String docId,
    Map<String, dynamic> data,
  ) async {
    updateDocumentIds.add(docId);
  }

  @override
  Future<void> deleteDocument(String collectionPath, String docId) async {
    deleteDocumentIds.add(docId);
  }

  @override
  Stream<List<T>> collectionStream<T>({
    required String path,
    required T Function(Map<String, dynamic>? data, String documentID) builder,
    Query Function(Query query)? queryBuilder,
    int Function(T lhs, T rhs)? sort,
  }) {
    final controller = StreamController<List<T>>(onCancel: () => cancelCount++);
    _controllers.add(controller);
    return controller.stream;
  }

  Future<void> close() async {
    await Future.wait(_controllers.map((controller) => controller.close()));
  }
}
