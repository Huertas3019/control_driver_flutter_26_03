import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';

import 'firebase_options.dart';
import 'routing/app_router.dart';
import 'theme/app_theme.dart';
import 'providers/theme_provider.dart';
import 'services/auth_service.dart';
import 'providers/vehicle_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/income_provider.dart';
import 'providers/platform_provider.dart';

import 'providers/maintenance_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('es', null);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(create: (context) => AuthService()),
        ChangeNotifierProxyProvider<AuthService, VehicleProvider>(
          create: (_) => VehicleProvider(null),
          update: (_, auth, previous) {
            final provider = previous ?? VehicleProvider(null);
            provider.setUserId(auth.user?.uid);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, ExpenseProvider>(
          create: (_) => ExpenseProvider(null),
          update: (_, auth, previous) {
            final provider = previous ?? ExpenseProvider(null);
            provider.setUserId(auth.user?.uid);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, IncomeProvider>(
          create: (_) => IncomeProvider(null),
          update: (_, auth, previous) {
            final provider = previous ?? IncomeProvider(null);
            provider.setUserId(auth.user?.uid);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, PlatformProvider>(
          create: (_) => PlatformProvider(null),
          update: (_, auth, previous) {
            final provider = previous ?? PlatformProvider(null);
            provider.setUserId(auth.user?.uid);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, MaintenanceProvider>(
          create: (_) => MaintenanceProvider(null),
          update: (_, auth, previous) {
            previous?.updateUserId(auth.user?.uid);
            return previous ?? MaintenanceProvider(auth.user?.uid);
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _router ??= AppRouter.createRouter(context.read<AuthService>());
  }

  @override
  void dispose() {
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp.router(
      title: 'Mi Gestor de Flota',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeProvider.themeMode,
      routerConfig: _router!,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es', '')],
    );
  }
}
