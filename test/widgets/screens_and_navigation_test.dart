import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:nexvolt/app.dart';
import 'package:nexvolt/core/services/firestore_service.dart';
import 'package:nexvolt/core/services/local_auth_service.dart';
import 'package:nexvolt/core/services/session_timeout_service.dart';
import 'package:nexvolt/core/theme/app_settings_controller.dart';
import 'package:nexvolt/routes/app_router.dart';
import 'package:nexvolt/screens/auth/language_screen.dart';
import 'package:nexvolt/screens/auth/login_page.dart';
import 'package:nexvolt/screens/auth/otp_screen.dart';
import 'package:nexvolt/screens/auth/register_page.dart';
import 'package:nexvolt/screens/auth/welcome_screen.dart';
import 'package:nexvolt/screens/vehicles/vehicle_details_add.dart';
import 'package:nexvolt/screens/booking/booking_screen.dart';
import 'package:nexvolt/screens/garage/garage_screen.dart';
import 'package:nexvolt/screens/home/home_screen.dart';
import 'package:nexvolt/screens/planner/plan_trip_screen.dart';
import 'package:nexvolt/screens/planner/trip_history_screen.dart';
import 'package:nexvolt/screens/planner/trip_planner_screen.dart';
import 'package:nexvolt/screens/profile/profile_screen.dart';
import 'package:nexvolt/screens/station/map_screen.dart';
import 'package:nexvolt/screens/station/station_list_screen.dart';
import 'package:nexvolt/widgets/booking_card.dart';
import 'package:nexvolt/widgets/shad_feedback.dart';
import 'package:nexvolt/widgets/trip_card.dart';

void main() {
  group('PlanTripScreen', () {
    testWidgets('calculates 1 stop above 50% battery and 2 stops at or below', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: PlanTripScreen()));

      expect(find.text('No route calculated yet.'), findsOneWidget);

      await tester.tap(find.text('Calculate Route'));
      await tester.pump();
      expect(
        find.text('Estimated: 1 stop recommended on this trip.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).last, '40');
      await tester.tap(find.text('Calculate Route'));
      await tester.pump();
      expect(
        find.text('Estimated: 2 stops recommended for safe arrival.'),
        findsOneWidget,
      );
    });
  });

  group('Shared cards', () {
    testWidgets('BookingCard and TripCard render labels and handle taps', (
      WidgetTester tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const BookingCard(title: 'Booking #1'),
                TripCard(
                  label: 'Weekend Trip',
                  subtitle: '168 km',
                  onTap: () => tapped = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Booking #1'), findsOneWidget);
      expect(find.text('Weekend Trip'), findsOneWidget);

      await tester.tap(find.text('Weekend Trip'));
      expect(tapped, isTrue);
    });
  });

  group('Auth & Onboarding screens', () {
    testWidgets('LoginPage renders fields and opens/closes Forgot Password', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pump();

      expect(find.text('Forgot Password?'), findsOneWidget);
      await tester.tap(find.text('Forgot Password?'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Reset Password'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Reset Password'), findsNothing);
    });

    testWidgets('WelcomeScreen and optimized onboarding asset render', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
      await tester.pump();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('NexVolt'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Image.asset('assets/vehicles/ev_sedan.jpg'))),
      );
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
    });
  });

  group('HomeScreen & MapScreen', () {
    testWidgets('HomeScreen displays startup warning when provided', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);
      final router = AppRouter.createRouter(
        repository: repo,
        startupWarning: 'Running in local mode.',
        enableMaps: false,
      );
      router.go('/home');

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Running in local mode.'), findsOneWidget);
    });

    testWidgets('MapScreen renders offline fallback when enableMaps is false', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: MapScreen(
            repository: repo,
            initialLocation: const LatLng(6.9271, 79.8612),
            enableMaps: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MapScreen), findsOneWidget);
    });
  });

  group('AppRouter navigation', () {
    testWidgets('navigates between planner, stations, and trip history', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);
      final router = AppRouter.createRouter(
        repository: repo,
        enableMaps: false,
      );
      router.go('/planner');

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(TripPlannerScreen), findsOneWidget);

      await tester.tap(find.text('Plan New Trip').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PlanTripScreen), findsOneWidget);

      router.go('/trip-history');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(TripHistoryScreen), findsOneWidget);

      router.go('/stations');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(StationListScreen), findsOneWidget);
      await tester.pump();
      expect(find.text('No stations available yet.'), findsOneWidget);
    });

    testWidgets('LoginPage handles 1.5x text scale without throwing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(1.5),
          ),
          child: MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pump();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Stage 5 Design System & Responsive UI', () {
    testWidgets(
      'HomeScreen switches NavigationBar (390px) to NavigationRail (1280px)',
      (WidgetTester tester) async {
        final repo = AppRepository(useRemoteDb: false);
        addTearDown(repo.dispose);

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          NexvoltApp(repository: repo, enableMaps: false),
        );
        await tester.pump(const Duration(seconds: 5));

        final router = AppRouter.createRouter(
          repository: repo,
          enableMaps: false,
        );
        router.go('/home');

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);

        tester.view.physicalSize = const Size(1280, 800);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      },
    );

    testWidgets('ProfileScreen switches ThemeMode and Locale live', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);
      final settings = AppSettingsController();
      addTearDown(settings.dispose);

      await tester.pumpWidget(
        AppSettingsScope(
          controller: settings,
          child: MaterialApp(
            home: Scaffold(body: ProfileScreen(repository: repo)),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Dark'));
      await tester.pump();
      expect(settings.themeMode, ThemeMode.dark);

      await tester.tap(find.text('සිංහල'));
      await tester.pump();
      expect(settings.locale.languageCode, 'si');
    });

    testWidgets('GarageScreen renders empty state and populated vehicle', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);
      await repo.seedDefaults();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GarageScreen(repository: repo)),
        ),
      );
      await tester.pump();
      expect(find.text('No vehicles found'), findsOneWidget);

      await repo.addVehicle(
        model: 'BYD Dolphin',
        plate: 'WP-9999',
        batteryPercent: 85,
      );
      await tester.pump();
      expect(find.text('BYD Dolphin'), findsOneWidget);
      expect(find.text('85%'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete vehicle'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No vehicles found'), findsOneWidget);
    });

    testWidgets('BookingScreen and TripPlannerScreen show empty & saved data', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        MaterialApp(home: BookingScreen(repository: repo)),
      );
      await tester.pump();
      expect(find.text('No upcoming bookings'), findsOneWidget);

      await repo.createBooking(
        stationName: 'Kandy SuperHub',
        scheduledAt: DateTime(2026, 6, 1, 10, 0),
      );
      await tester.pump();
      expect(find.text('Kandy SuperHub'), findsOneWidget);
    });
  });

  group('Auth route guard & OTP UI', () {
    testWidgets('protected routes redirect to /login when signed out', (
      WidgetTester tester,
    ) async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);
      var signedIn = false;

      final router = AppRouter.createRouter(
        repository: repo,
        enableMaps: false,
        isSignedInOverride: () => signedIn,
      );
      router.go('/home');

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LoginPage), findsOneWidget);

      router.go('/booking');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LoginPage), findsOneWidget);

      signedIn = true;
      router.go('/home');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('OtpScreen validates 6-digit input and renders Resend OTP', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: OtpScreen(
            verificationId: 'verif-1',
            phoneNumber: '+94771234567',
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Resend OTP'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
      await tester.pump();
      expect(find.text('Please enter the 6-digit OTP.'), findsOneWidget);
    });

    testWidgets('NexvoltApp signs out and navigates to /login on session timeout', (
      WidgetTester tester,
    ) async {
      await LocalAuthService.signIn(
        email: 'driver@nexvolt.app',
        password: 'password123',
      );
      expect(LocalAuthService.isSignedIn, isTrue);

      final repo = AppRepository(useRemoteDb: false);
      final sessionTimeout = SessionTimeoutService(
        timeout: const Duration(milliseconds: 60),
      );
      addTearDown(() async {
        sessionTimeout.dispose();
        repo.dispose();
        await LocalAuthService.signOut();
      });

      await tester.pumpWidget(
        NexvoltApp(
          repository: repo,
          enableMaps: false,
          sessionTimeoutService: sessionTimeout,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      expect(LocalAuthService.isSignedIn, isFalse);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        find.text('Your session expired after 15 minutes. Please sign in again.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'Get started -> Language -> Signup and Sign in -> Login GoRouter flows work',
      (WidgetTester tester) async {
        final repo = AppRepository(useRemoteDb: false);
        await LocalAuthService.signOut();
        final router = AppRouter.createRouter(
          repository: repo,
          enableMaps: false,
          isSignedInOverride: () => LocalAuthService.isSignedIn,
          refreshListenable: LocalAuthService.authStateNotifier,
        );
        addTearDown(() async {
          router.dispose();
          repo.dispose();
          await LocalAuthService.signOut();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        router.go('/welcome');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(WelcomeScreen), findsOneWidget);

        // Path A: Get started -> Language -> Signup
        await tester.tap(find.text('Get started'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(LanguageScreen), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(RegisterPage), findsOneWidget);

        // Back navigation returns to LanguageScreen -> WelcomeScreen
        await tester.tap(
          find.descendant(
            of: find.byType(RegisterPage),
            matching: find.byIcon(Icons.arrow_back_rounded),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(LanguageScreen), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(LanguageScreen),
            matching: find.byIcon(Icons.arrow_back_rounded),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(WelcomeScreen), findsOneWidget);

        // Path B: Sign in -> Login -> AuthCheck -> VehicleDetailsAddScreen
        await tester.tap(find.text('Sign in'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(LoginPage), findsOneWidget);

        await LocalAuthService.signIn(
          email: 'newdriver@nexvolt.app',
          password: 'password123',
        );
        router.go('/auth-check');
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(VehicleDetailsAddScreen), findsOneWidget);

        // Returning user with vehicle goes straight to HomeScreen
        LocalAuthService.markHasVehicle(true);
        router.go('/auth-check');
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(HomeScreen), findsOneWidget);

        // Signed-in user visiting /login redirects to /auth-check -> /home
        router.go('/login');
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(HomeScreen), findsAtLeastNWidgets(1));
        expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
      },
    );

    testWidgets(
      'SplashScreen routes registered user with vehicle directly to /home',
      (WidgetTester tester) async {
        final repo = AppRepository(useRemoteDb: false);
        await LocalAuthService.signIn(
          email: 'registered@nexvolt.app',
          password: 'password123',
        );
        LocalAuthService.markHasVehicle(true);

        final router = AppRouter.createRouter(
          repository: repo,
          enableMaps: false,
          isSignedInOverride: () => LocalAuthService.isSignedIn,
          refreshListenable: LocalAuthService.authStateNotifier,
        );
        addTearDown(() async {
          router.dispose();
          repo.dispose();
          await LocalAuthService.signOut();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1900));
        await tester.pump();

        expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
        expect(find.byType(HomeScreen), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'HomeScreen reflects shared repository vehicle, user greeting, and offline map fallback',
      (WidgetTester tester) async {
        final repo = AppRepository(useRemoteDb: false);
        await LocalAuthService.signIn(
          email: 'afrij@nexvolt.app',
          password: 'password123',
        );
        await repo.addVehicle(
          model: 'BYD Atto 3',
          plate: 'Car',
          batteryPercent: 0,
          batteryVoltage: '400V',
          connectorType: 'Type 2 / CCS',
        );
        final router = AppRouter.createRouter(
          repository: repo,
          enableMaps: false,
          isSignedInOverride: () => LocalAuthService.isSignedIn,
          refreshListenable: LocalAuthService.authStateNotifier,
        );
        addTearDown(() async {
          router.dispose();
          repo.dispose();
          await LocalAuthService.signOut();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        router.go('/home');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('afrij'), findsOneWidget);
        expect(find.text('BYD Atto 3'), findsOneWidget);
        expect(find.text('No Vehicle'), findsNothing);
        expect(find.text('Battery: 0%'), findsNothing);
        expect(find.text('Tap to open station explorer'), findsOneWidget);
      },
    );

    testWidgets(
      'ShadToast, ShadAlert, ShadAlertDialog, and ShadVerifiedBadge render cleanly',
      (WidgetTester tester) async {
        var confirmed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: Scaffold(
                body: Builder(
                  builder: (context) => Column(
                    children: [
                      const ShadAlert(
                        title: 'Connection warning',
                        description: 'Offline cache active',
                        variant: ShadVariant.warning,
                      ),
                      const ShadVerifiedBadge(label: 'Verified'),
                      ElevatedButton(
                        onPressed: () => ShadToast.show(
                          context,
                          title: 'Saved changes',
                          description: 'Synced to cloud',
                          variant: ShadVariant.success,
                        ),
                        child: const Text('Show Toast'),
                      ),
                      ElevatedButton(
                        onPressed: () => ShadAlertDialog.show<void>(
                          context,
                          title: 'Confirm Reset',
                          description: 'Clear cached session?',
                          confirmLabel: 'Confirm',
                          destructive: true,
                          onConfirm: () => confirmed = true,
                        ),
                        child: const Text('Show Dialog'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Connection warning'), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);

        await tester.tap(find.text('Show Toast'));
        await tester.pump();
        expect(find.text('Saved changes'), findsOneWidget);
        expect(find.text('Synced to cloud'), findsOneWidget);

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Confirm Reset'), findsOneWidget);

        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(confirmed, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
