import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/routing/app_router.dart';

void main() {
  group('AppRouter auth redirects', () {
    test('keeps the loading route until authentication is initialized', () {
      expect(
        AppRouter.redirectForAuth(
          isInitialized: false,
          isAuthenticated: false,
          location: AppRouter.authLoadingLocation,
        ),
        isNull,
      );
      expect(
        AppRouter.redirectForAuth(
          isInitialized: false,
          isAuthenticated: true,
          location: AppRouter.vehiclesLocation,
        ),
        AppRouter.authLoadingLocation,
      );
    });

    test('allows signed-out users only on login and registration', () {
      for (final location in [
        AppRouter.loginLocation,
        AppRouter.registerLocation,
      ]) {
        expect(
          AppRouter.redirectForAuth(
            isInitialized: true,
            isAuthenticated: false,
            location: location,
          ),
          isNull,
        );
      }

      expect(
        AppRouter.redirectForAuth(
          isInitialized: true,
          isAuthenticated: false,
          location: AppRouter.vehiclesLocation,
        ),
        AppRouter.loginLocation,
      );
    });

    test('sends authenticated users away from public and loading routes', () {
      for (final location in [
        AppRouter.authLoadingLocation,
        AppRouter.loginLocation,
        AppRouter.registerLocation,
      ]) {
        expect(
          AppRouter.redirectForAuth(
            isInitialized: true,
            isAuthenticated: true,
            location: location,
          ),
          AppRouter.homeLocation,
        );
      }

      expect(
        AppRouter.redirectForAuth(
          isInitialized: true,
          isAuthenticated: true,
          location: AppRouter.vehiclesLocation,
        ),
        isNull,
      );
    });
  });
}
