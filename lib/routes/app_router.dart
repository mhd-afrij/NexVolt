import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/station_model.dart';
import '../screens/auth/auth_check_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/auth/language_screen.dart';
import '../screens/auth/login_page.dart';
import '../screens/auth/register_page.dart';
import '../screens/auth/otp_screen.dart';
import '../screens/auth/verification_screen.dart';
import '../screens/booking/booking_history_screen.dart';
import '../screens/booking/booking_screen.dart';
import '../screens/booking/booking_success_screen.dart';
import '../screens/booking/payment_screen.dart';
import '../screens/charging/charging_complete_screen.dart';
import '../screens/charging/charging_progress_screen.dart';
import '../screens/charging/qr_scanner_screen.dart';
import '../screens/garage/garage_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/weather_screen.dart';
import '../screens/planner/plan_trip_screen.dart';
import '../screens/planner/trip_history_screen.dart';
import '../screens/planner/trip_planner_screen.dart';
import '../screens/profile/favorites_screen.dart';
import '../screens/profile/notification_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/station/map_screen.dart';
import '../screens/station/reserve_slot_screen.dart';
import '../screens/station/station_details_screen.dart';
import '../screens/station/station_list_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/vehicles/vehicle_detail_screen.dart';
import '../screens/vehicles/vehicle_details_add.dart';
import '../screens/vehicles/vehicle_edit_screen.dart';
import '../core/config/app_config.dart';
import '../core/services/firestore_service.dart';
import '../core/services/local_auth_service.dart';

class AppRouter {
  AppRouter._();

  static const Set<String> _publicRoutes = <String>{
    '/',
    '/welcome',
    '/auth-check',
    '/language',
    '/login',
    '/signup',
    '/otp',
    '/otp/verify',
  };

  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static final GlobalKey<NavigatorState> _shellNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'shell');

  static GoRouter createRouter({
    required AppRepository repository,
    String? startupWarning,
    bool enableMaps = true,
    bool Function()? isSignedInOverride,
    Listenable? refreshListenable,
  }) {
    final authChecker = isSignedInOverride;

    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/',
      debugLogDiagnostics: kDebugMode,
      refreshListenable: refreshListenable,
      redirect: (context, state) {
        if (authChecker == null) return null;
        final location = state.matchedLocation;
        final signedIn = authChecker();
        if (!signedIn && !_publicRoutes.contains(location)) {
          return '/login';
        }
        if (signedIn && (location == '/login' || location == '/signup')) {
          return '/auth-check';
        }
        return null;
      },
      routes: [
        // Auth & Onboarding routes
        GoRoute(
          path: '/',
          name: 'splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/welcome',
          name: 'welcome',
          builder: (context, state) => const WelcomeScreen(),
        ),
        GoRoute(
          path: '/auth-check',
          name: 'authCheck',
          builder: (context, state) => const AuthCheckScreen(),
        ),
        GoRoute(
          path: '/language',
          name: 'language',
          builder: (context, state) => const LanguageScreen(),
        ),
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: '/signup',
          name: 'signup',
          builder: (context, state) => RegisterPage(repository: repository),
        ),
        GoRoute(
          path: '/otp',
          name: 'otp',
          builder: (context, state) => const VerificationScreen(),
        ),
        GoRoute(
          path: '/otp/verify',
          name: 'otpVerify',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return OtpScreen(
              verificationId: extra?['verificationId'] as String? ?? '',
              phoneNumber: extra?['phoneNumber'] as String? ?? '',
              resendToken: extra?['resendToken'] as int?,
            );
          },
        ),
        GoRoute(
          path: '/vehicle-setup',
          name: 'vehicleSetup',
          builder: (context, state) => VehicleDetailsAddScreen(
            userId: LocalAuthService.currentUserId ?? '',
            repository: repository,
          ),
        ),

        // Legacy alias: the add flow lives at /vehicle-setup.
        GoRoute(
          path: '/vehicles/add',
          name: 'vehicleAddLegacy',
          redirect: (context, state) => '/vehicle-setup',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/vehicles/:id',
          name: 'vehicleDetail',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => VehicleDetailScreen(
            repository: repository,
            vehicleId: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          path: '/vehicles/:id/edit',
          name: 'vehicleEdit',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => VehicleEditScreen(
            repository: repository,
            vehicleId: state.pathParameters['id'] ?? '',
          ),
        ),

        // Main app shell with bottom navigation
        ShellRoute(
          navigatorKey: _shellNavigatorKey,
          builder: (context, state, child) {
            return HomeScreen(
              repository: repository,
              startupWarning: startupWarning,
              enableMaps: enableMaps,
              child: child,
            );
          },
          routes: [
            // Tab: Dashboard (index 0) - path must be exact match for home
            GoRoute(
              path: '/home',
              name: 'dashboard',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: _DashboardTab()),
            ),
            // Tab: Stations (index 1)
            GoRoute(
              path: '/stations',
              name: 'stationList',
              pageBuilder: (context, state) {
                final tabIndex =
                    int.tryParse(state.uri.queryParameters['tab'] ?? '1') ?? 1;
                return NoTransitionPage(
                  child: StationListScreen(
                    repository: repository,
                    mainTabIndex: tabIndex,
                    embedded: true,
                  ),
                );
              },
            ),
            // Tab: Planner (index 2)
            GoRoute(
              path: '/planner',
              name: 'planner',
              pageBuilder: (context, state) => NoTransitionPage(
                child: TripPlannerScreen(repository: repository),
              ),
            ),
            // Tab: Garage (index 3)
            GoRoute(
              path: '/garage',
              name: 'garage',
              pageBuilder: (context, state) =>
                  NoTransitionPage(child: GarageScreen(repository: repository)),
            ),
            // Tab: Account (index 4)
            GoRoute(
              path: '/account',
              name: 'account',
              pageBuilder: (context, state) => NoTransitionPage(
                child: ProfileScreen(repository: repository),
              ),
            ),
          ],
        ),

        // Booking route
        GoRoute(
          path: '/booking',
          name: 'booking',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => BookingScreen(
            repository: repository,
            bookingExtra: state.extra as Map<String, dynamic>?,
          ),
        ),
        GoRoute(
          path: '/stations/:id',
          name: 'stationDetails',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            final tabIndex =
                int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
            return StationDetailsScreen(
              repository: repository,
              stationId: state.pathParameters['id'],
              station: extra?['station'] as StationModel?,
              mainTabIndex: tabIndex,
            );
          },
        ),
        GoRoute(
          path: '/reserve-slot',
          name: 'reserveSlot',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return ReserveSlotScreen(
              repository: repository,
              station: extra?['station'] as StationModel?,
              stationId: extra?['stationId'] as String?,
              stationName: extra?['stationName'] as String?,
              initialChargerType: extra?['initialChargerType'] as String?,
              amountLkr: (extra?['amountLkr'] as num?)?.toDouble(),
            );
          },
        ),

        // Map Explorer (full-screen)
        GoRoute(
          path: '/map-explorer',
          name: 'mapExplorer',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final args = state.extra as Map<String, dynamic>?;
            final initialLocation = args?['initialLocation'] as LatLng?;
            final enableMaps = args?['enableMaps'] as bool? ?? true;
            return MapScreen(
              repository: repository,
              initialLocation:
                  initialLocation ??
                  const LatLng(
                    AppConfig.fallbackLatitude,
                    AppConfig.fallbackLongitude,
                  ),
              enableMaps: enableMaps,
            );
          },
        ),

        // Weather (full-screen)
        GoRoute(
          path: '/weather',
          name: 'weather',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final args = state.extra as Map<String, dynamic>?;
            return WeatherScreen(
              repository: repository,
              initialLatitude:
                  args?['latitude'] as double? ?? AppConfig.fallbackLatitude,
              initialLongitude:
                  args?['longitude'] as double? ?? AppConfig.fallbackLongitude,
              initialUsingFallbackLocation:
                  args?['usingFallbackLocation'] as bool? ?? false,
            );
          },
        ),

        // Favorites & Notifications (full-screen)
        GoRoute(
          path: '/favorites',
          name: 'favorites',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => FavoritesScreen(repository: repository),
        ),
        GoRoute(
          path: '/notifications',
          name: 'notifications',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) =>
              NotificationScreen(repository: repository),
        ),

        // Booking & Payment routes
        GoRoute(
          path: '/booking-history',
          name: 'bookingHistory',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) =>
              BookingHistoryScreen(repository: repository),
        ),
        GoRoute(
          path: '/payment',
          name: 'payment',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => PaymentScreen(
            repository: repository,
            bookingExtra: state.extra as Map<String, dynamic>?,
          ),
        ),
        GoRoute(
          path: '/booking-success',
          name: 'bookingSuccess',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => BookingSuccessScreen(
            bookingExtra: state.extra as Map<String, dynamic>?,
          ),
        ),

        // Trip Planner routes
        GoRoute(
          path: '/plan-trip',
          name: 'planTrip',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => PlanTripScreen(repository: repository),
        ),
        GoRoute(
          path: '/trip-history',
          name: 'tripHistory',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) =>
              TripHistoryScreen(repository: repository),
        ),

        // Charging routes
        GoRoute(
          path: '/scan',
          name: 'qrScanner',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => const QrScannerScreen(),
        ),
        GoRoute(
          path: '/charging',
          name: 'chargingProgress',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) =>
              ChargingProgressScreen(repository: repository),
        ),
        GoRoute(
          path: '/charging-complete',
          name: 'chargingComplete',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => const ChargingCompleteScreen(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '404',
                style: TextStyle(fontSize: 72, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text('Page not found: ${state.uri.path}'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/home'),
                child: const Text('Go Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Placeholder widget for the dashboard tab within the shell
class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    // The actual dashboard content is built by HomeScreen's IndexedStack
    // This is just a placeholder to satisfy GoRouter's route structure
    return const SizedBox.shrink();
  }
}
