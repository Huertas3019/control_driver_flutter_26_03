import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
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
import 'package:myapp/screens/auth/login_screen.dart';
import 'package:myapp/screens/auth/register_screen.dart';
import 'package:myapp/screens/home/home_screen.dart';
import 'package:myapp/screens/incomes/incomes_screen.dart';
import 'package:myapp/screens/settings/settings_screen.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/firestore_service.dart';
import 'package:myapp/theme/app_theme.dart';
import 'package:myapp/widgets/scaffold_with_nav_bar.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('es', null);
  });

  testWidgets(
    'Active workday can be edited without completing and deleted cleanly (C-01 + Edit active)',
    (tester) async {
      final firestore = _MemoryFirestoreService();
      final activeShift = Income(
        id: 'inc-1',
        userId: 'user-1',
        vehicleId: 'veh-1',
        date: DateTime(2026, 12, 6),
        platform: 'Uber',
        initialOdometer: 10000,
        isCompleted: false,
      );
      final vehicle = Vehicle(
        id: 'veh-1',
        userId: 'user-1',
        brand: 'Toyota',
        model: 'Etios',
        year: 2022,
        plate: 'AA123BB',
        fuelEfficiency: 12.0,
        createdAt: Timestamp.fromDate(DateTime(2022)),
      );

      final incomeProvider = IncomeProvider(
        'user-1',
        firestoreService: firestore,
        initialIncomes: [activeShift],
      )..updateFilter(DateTime(2026, 12, 1));
      final vehicleProvider = VehicleProvider(
        null,
        firestoreService: firestore,
        initialVehicles: [vehicle],
      )..setSelectedVehicleId('veh-1');
      final platformProvider = PlatformProvider(
        'user-1',
        firestoreService: firestore,
        initialPlatforms: [
          Platform(id: 'plat-1', userId: 'user-1', name: 'Uber'),
          Platform(id: 'plat-2', userId: 'user-1', name: 'Didi'),
        ],
      );
      final expenseProvider = ExpenseProvider(
        'user-1',
        firestoreService: firestore,
        initialExpenses: const [],
      );

      addTearDown(incomeProvider.dispose);
      addTearDown(vehicleProvider.dispose);
      addTearDown(platformProvider.dispose);
      addTearDown(expenseProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: incomeProvider),
            ChangeNotifierProvider.value(value: vehicleProvider),
            ChangeNotifierProvider.value(value: platformProvider),
            ChangeNotifierProvider.value(value: expenseProvider),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const IncomesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap the new direct Edit button on the started workday
      final editBtn = find.byTooltip('Editar jornada iniciada');
      expect(editBtn, findsOneWidget);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      expect(find.text('Editar Jornada Iniciada'), findsOneWidget);

      // Update initial odometer while keeping shift active (!isCompleted)
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Odómetro Inicial (kms)'),
        '10050',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(firestore.updatedDocs['incomes/inc-1']?['initialOdometer'], 10050);
      expect(firestore.updatedDocs['incomes/inc-1']?['isCompleted'], isFalse);

      // 2. Verify popup menu 'Eliminar' triggers confirmation and deletes (C-01)
      await tester.tap(find.byTooltip('Opciones de jornada'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();

      expect(find.text('Confirmar eliminación'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(firestore.deletedPaths, contains('incomes/inc-1'));
    },
  );

  testWidgets(
    'Completing an active shift preserves its original vehicleId even if selectedVehicle changed (C-04)',
    (tester) async {
      final firestore = _MemoryFirestoreService();
      final vehicleA = Vehicle(
        id: 'veh-a',
        userId: 'user-1',
        brand: 'Fiat',
        model: 'Cronos',
        year: 2023,
        plate: 'AAA111',
        fuelEfficiency: 10.0,
        createdAt: Timestamp.fromDate(DateTime(2023)),
      );
      final vehicleB = Vehicle(
        id: 'veh-b',
        userId: 'user-1',
        brand: 'Chevrolet',
        model: 'Onix',
        year: 2024,
        plate: 'BBB222',
        fuelEfficiency: 20.0,
        createdAt: Timestamp.fromDate(DateTime(2024)),
      );
      final activeOnA = Income(
        id: 'inc-a',
        userId: 'user-1',
        vehicleId: 'veh-a',
        date: DateTime(2026, 12, 6),
        platform: 'Uber',
        initialOdometer: 1000,
        isCompleted: false,
      );
      final fuelForA = Expense(
        id: 'exp-a',
        userId: 'user-1',
        vehicleId: 'veh-a',
        date: DateTime(2026, 12, 5),
        type: ExpenseType.nafta,
        amount: 10000,
        odometer: 950,
        category: 'Combustible',
        liters: 10,
        pricePerLiter: 1000,
      );

      final incomeProvider = IncomeProvider(
        'user-1',
        firestoreService: firestore,
        initialIncomes: [activeOnA],
      )..updateFilter(DateTime(2026, 12, 1));
      final vehicleProvider = VehicleProvider(
        null,
        firestoreService: firestore,
        initialVehicles: [vehicleA, vehicleB],
      )..setSelectedVehicleId('veh-b'); // Active selection switched to B!
      final platformProvider = PlatformProvider(
        'user-1',
        firestoreService: firestore,
        initialPlatforms: [
          Platform(id: 'p1', userId: 'user-1', name: 'Uber'),
        ],
      );
      final expenseProvider = ExpenseProvider(
        'user-1',
        firestoreService: firestore,
        initialExpenses: [fuelForA],
      );

      addTearDown(incomeProvider.dispose);
      addTearDown(vehicleProvider.dispose);
      addTearDown(platformProvider.dispose);
      addTearDown(expenseProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: incomeProvider),
            ChangeNotifierProvider.value(value: vehicleProvider),
            ChangeNotifierProvider.value(value: platformProvider),
            ChangeNotifierProvider.value(value: expenseProvider),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const IncomesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Opciones de jornada'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finalizar Jornada'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Odómetro Final (kms)'),
        '1100',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Subtotal Recaudado'),
        '25000',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Finalizar'));
      await tester.pumpAndSettle();

      final saved = firestore.updatedDocs['incomes/inc-a']!;
      expect(saved['vehicleId'], 'veh-a');
      expect(saved['isCompleted'], isTrue);
      // 100 km * (1000 / 10.0 km/L) = 10000 fuel cost using Vehicle A!
      expect(saved['fuelCostForDay'], 10000.0);
      expect(saved['totalEarning'], 15000.0);
    },
  );

  testWidgets(
    'HomeScreen handles editing and deleting the selected vehicle without Dropdown crash (C-02)',
    (tester) async {
      final firestore = _MemoryFirestoreService();
      final v1 = Vehicle(
        id: 'v1',
        userId: 'u1',
        brand: 'Renault',
        model: 'Logan',
        year: 2021,
        plate: 'AD111AA',
        fuelEfficiency: 11.0,
        createdAt: Timestamp.fromDate(DateTime(2021)),
      );
      final v2 = Vehicle(
        id: 'v2',
        userId: 'u1',
        brand: 'Nissan',
        model: 'Versa',
        year: 2023,
        plate: 'AF222BB',
        fuelEfficiency: 14.0,
        createdAt: Timestamp.fromDate(DateTime(2023)),
      );

      final authService = _FakeAuthService();
      final vehicleProvider = VehicleProvider(
        'u1',
        firestoreService: firestore,
      );
      final incomeProvider = IncomeProvider(
        null,
        firestoreService: firestore,
        initialIncomes: [
          Income(
            id: 'inc-home',
            userId: 'u1',
            vehicleId: 'v1',
            date: DateTime(2026, 12, 6),
            platform: 'Didi',
            initialOdometer: 5000,
            isCompleted: false,
          ),
        ],
      );
      final expenseProvider = ExpenseProvider(
        null,
        firestoreService: firestore,
      );
      final maintenanceProvider = MaintenanceProvider(
        null,
        firestoreService: firestore,
      );
      final platformProvider = PlatformProvider(
        null,
        firestoreService: firestore,
      );

      addTearDown(authService.dispose);
      addTearDown(vehicleProvider.dispose);
      addTearDown(incomeProvider.dispose);
      addTearDown(expenseProvider.dispose);
      addTearDown(maintenanceProvider.dispose);
      addTearDown(platformProvider.dispose);
      addTearDown(firestore.dispose);

      firestore.emitVehicles([v1, v2]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthService>.value(value: authService),
            ChangeNotifierProvider.value(value: vehicleProvider),
            ChangeNotifierProvider.value(value: incomeProvider),
            ChangeNotifierProvider.value(value: expenseProvider),
            ChangeNotifierProvider.value(value: maintenanceProvider),
            ChangeNotifierProvider.value(value: platformProvider),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Renault Logan'), findsOneWidget);
      // Verify Edit button also exists on HomeScreen Active Workday card!
      expect(find.widgetWithText(OutlinedButton, 'Editar'), findsOneWidget);

      // Edit selected vehicle (changes Freezed value equality!)
      final v1Edited = v1.copyWith(model: 'Logan Intens', fuelEfficiency: 13.5);
      firestore.emitVehicles([v1Edited, v2]);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Renault Logan Intens'), findsOneWidget);
      expect(vehicleProvider.selectedVehicle?.fuelEfficiency, 13.5);

      // Delete selected vehicle v1 -> falls back cleanly to v2!
      firestore.emitVehicles([v2]);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Nissan Versa'), findsOneWidget);
      expect(vehicleProvider.selectedVehicle?.id, 'v2');
    },
  );

  testWidgets(
    'Toggling Dark Mode in Settings preserves current route and switches on first tap (C-03 + H-04)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final themeProvider = ThemeProvider();
      final authService = _FakeAuthService();
      final vehicleProvider = VehicleProvider(null);
      final platformProvider = PlatformProvider(null);

      addTearDown(authService.dispose);
      addTearDown(vehicleProvider.dispose);
      addTearDown(platformProvider.dispose);

      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                ScaffoldWithNavBar(child: child),
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) =>
                    const Scaffold(body: Text('Pantalla Inicio')),
              ),
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: themeProvider),
            ChangeNotifierProvider<AuthService>.value(value: authService),
            ChangeNotifierProvider.value(value: vehicleProvider),
            ChangeNotifierProvider.value(value: platformProvider),
          ],
          child: Consumer<ThemeProvider>(
            builder: (context, tp, _) => MaterialApp.router(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: tp.themeMode,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(themeProvider.themeMode, ThemeMode.system);
      await tester.tap(find.text('Modo Oscuro'));
      await tester.pumpAndSettle();

      // Must switch immediately to dark on first tap AND stay on /settings!
      expect(themeProvider.themeMode, ThemeMode.dark);
      expect(find.text('Cerrar Sesión'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterScreen back button returns to LoginScreen without GoError crash (C-05)',
    (tester) async {
      final authService = _FakeAuthService();
      addTearDown(authService.dispose);

      final router = GoRouter(
        initialLocation: '/register',
        routes: [
          GoRoute(
            path: '/login',
            builder: (context, state) => const LoginScreen(),
          ),
          GoRoute(
            path: '/register',
            builder: (context, state) => const RegisterScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthService>.value(
          value: authService,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();

      // Deep-linked /register has nothing to pop -> falls back safely to /login
      await tester.tap(find.byTooltip('Volver'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Bienvenido de Nuevo'), findsOneWidget);

      // Navigating from Login -> Register uses push, and Volver pops cleanly
      await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Crea tu Cuenta'), findsOneWidget);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Bienvenido de Nuevo'), findsOneWidget);
    },
  );

  testWidgets(
    'Cross-month active workday remains visible in IncomesScreen when viewing another month (H-02)',
    (tester) async {
      final janShift = Income(
        id: 'jan-open',
        userId: 'user-1',
        vehicleId: 'v1',
        date: DateTime(2026, 1, 31, 23, 30),
        platform: 'Cabify',
        initialOdometer: 4500,
        isCompleted: false,
      );
      final incomeProvider = IncomeProvider(
        null,
        initialIncomes: [janShift],
      )..updateFilter(DateTime(2026, 2, 1));
      final vehicleProvider = VehicleProvider(null);
      final platformProvider = PlatformProvider(null);
      final expenseProvider = ExpenseProvider(null);

      addTearDown(incomeProvider.dispose);
      addTearDown(vehicleProvider.dispose);
      addTearDown(platformProvider.dispose);
      addTearDown(expenseProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: incomeProvider),
            ChangeNotifierProvider.value(value: vehicleProvider),
            ChangeNotifierProvider.value(value: platformProvider),
            ChangeNotifierProvider.value(value: expenseProvider),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const IncomesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cabify'), findsOneWidget);
      expect(find.text('En curso (iniciada en otro mes)'), findsOneWidget);
    },
  );
}

class _FakeAuthService extends ChangeNotifier implements AuthService {
  @override
  bool get isInitialized => true;

  @override
  bool get isLoading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MemoryFirestoreService extends FirestoreService {
  final StreamController<List<Vehicle>> _vehicleController =
      StreamController<List<Vehicle>>.broadcast();
  final Map<String, Map<String, dynamic>> updatedDocs = {};
  final List<String> deletedPaths = [];

  void emitVehicles(List<Vehicle> vehicles) {
    _vehicleController.add(vehicles);
  }

  void dispose() {
    _vehicleController.close();
  }

  @override
  Stream<List<T>> collectionStream<T>({
    required String path,
    required T Function(Map<String, dynamic>? data, String documentID) builder,
    Query Function(Query query)? queryBuilder,
    int Function(T lhs, T rhs)? sort,
  }) {
    if (path == 'vehicles') {
      return _vehicleController.stream as Stream<List<T>>;
    }
    return const Stream.empty();
  }

  @override
  Future<void> setDocument(
    String collectionPath,
    String docId,
    Map<String, dynamic> data,
  ) async {
    updatedDocs['$collectionPath/$docId'] = data;
  }

  @override
  Future<void> updateDocument(
    String collectionPath,
    String docId,
    Map<String, dynamic> data,
  ) async {
    updatedDocs['$collectionPath/$docId'] = data;
  }

  @override
  Future<void> deleteDocument(String collectionPath, String docId) async {
    deletedPaths.add('$collectionPath/$docId');
  }
}
