import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:myapp/screens/expenses/expenses_screen.dart';
import 'package:myapp/screens/incomes/incomes_screen.dart';
import 'package:myapp/screens/platforms/platform_management_screen.dart';
import '../services/auth_service.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/vehicles/vehicle_management_screen.dart';
import '../screens/maintenance/maintenance_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/reports/advanced_reports_screen.dart';
import '../widgets/scaffold_with_nav_bar.dart';

class AppRouter {
  static const authLoadingLocation = '/auth-loading';
  static const loginLocation = '/login';
  static const registerLocation = '/register';
  static const homeLocation = '/';
  static const vehiclesLocation = '/vehicles';

  static const _publicLocations = {loginLocation, registerLocation};

  static String? redirectForAuth({
    required bool isInitialized,
    required bool isAuthenticated,
    required String location,
  }) {
    if (!isInitialized) {
      return location == authLoadingLocation ? null : authLoadingLocation;
    }

    if (!isAuthenticated && !_publicLocations.contains(location)) {
      return loginLocation;
    }

    if (isAuthenticated &&
        (_publicLocations.contains(location) ||
            location == authLoadingLocation)) {
      return homeLocation;
    }

    return null;
  }

  static GoRouter getRouter(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    return createRouter(authService);
  }

  static GoRouter createRouter(AuthService authService) {
    final rootNavigatorKey = GlobalKey<NavigatorState>();
    final shellNavigatorKey = GlobalKey<NavigatorState>();

    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: authLoadingLocation,
      refreshListenable: authService,
      redirect: (context, state) => redirectForAuth(
        isInitialized: authService.isInitialized,
        isAuthenticated: authService.user != null,
        location: state.matchedLocation,
      ),
      routes: [
        GoRoute(
          path: authLoadingLocation,
          builder: (context, state) =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
        GoRoute(
          path: loginLocation,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: registerLocation,
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/add-vehicle',
          redirect: (context, state) => vehiclesLocation,
        ),
        GoRoute(
          path: vehiclesLocation,
          builder: (context, state) => const VehicleManagementScreen(),
        ),
        GoRoute(
          path: '/platforms',
          builder: (context, state) => const PlatformManagementScreen(),
        ),
        GoRoute(
          path: '/advanced-reports',
          builder: (context, state) => const AdvancedReportsScreen(),
        ),
        ShellRoute(
          navigatorKey: shellNavigatorKey,
          builder: (context, state, child) {
            return ScaffoldWithNavBar(child: child);
          },
          routes: [
            GoRoute(
              path: '/',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: HomeScreen()),
            ),
            GoRoute(
              path: '/incomes',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: IncomesScreen()),
            ),
            GoRoute(
              path: '/expenses',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: ExpensesScreen()),
            ),
            GoRoute(
              path: '/maintenance',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: MaintenanceScreen()),
            ),
            GoRoute(
              path: '/settings',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: SettingsScreen()),
            ),
          ],
        ),
      ],
    );
  }
}
