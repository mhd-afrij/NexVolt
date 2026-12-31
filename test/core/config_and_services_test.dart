import 'package:flutter_test/flutter_test.dart';
import 'package:nexvolt/core/config/app_config.dart';
import 'package:nexvolt/core/constants/app_strings.dart';
import 'package:nexvolt/core/services/directions_service.dart';
import 'package:nexvolt/core/services/firestore_service.dart';
import 'package:nexvolt/core/services/local_auth_service.dart';
import 'package:nexvolt/core/services/location_service.dart';
import 'package:nexvolt/core/services/session_timeout_service.dart';
import 'package:nexvolt/models/trip_plan_model.dart';

void main() {
  group('AppConfig', () {
    test('googleMapsSearchUri formats coordinates and optional placeName', () {
      final uri = AppConfig.googleMapsSearchUri(
        latitude: 6.9271,
        longitude: 79.8612,
        placeName: ' Colombo Hub ',
      );
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['query'], '6.9271,79.8612');
      expect(uri.queryParameters['query_place_id'], 'Colombo Hub');

      final noPlace = AppConfig.googleMapsSearchUri(
        latitude: 0.0,
        longitude: 0.0,
      );
      expect(noPlace.queryParameters.containsKey('query_place_id'), isFalse);
    });
  });

  group('AppStrings', () {
    test('returns localized strings for en, si, ta and falls back to en', () {
      expect(const AppStrings('en').loginTitle, 'Login');
      expect(const AppStrings('si').loginTitle, 'පිවිසෙන්න');
      expect(const AppStrings('ta').loginTitle, 'உள்நுழைக');
      expect(const AppStrings('fr').loginTitle, 'Login');
    });
  });

  group('LocationService', () {
    test('calculateRoute estimates distance and duration', () {
      final samePoint = LocationService.calculateRoute(
        startLatitude: 6.9271,
        startLongitude: 79.8612,
        endLatitude: 6.9271,
        endLongitude: 79.8612,
      );
      expect(samePoint.distanceKm, closeTo(0.0, 0.01));
      expect(samePoint.durationMinutes, 0);

      final colomboToKandy = LocationService.calculateRoute(
        startLatitude: 6.9271,
        startLongitude: 79.8612,
        endLatitude: 7.2906,
        endLongitude: 80.6337,
      );
      expect(colomboToKandy.distanceKm, inInclusiveRange(85.0, 110.0));
      expect(colomboToKandy.durationMinutes, greaterThan(150));
    });
  });

  group('DirectionsService', () {
    test('getRoute returns null immediately when apiKey is empty', () async {
      final result = await DirectionsService.getRoute(
        startLatitude: 6.9,
        startLongitude: 79.8,
        endLatitude: 7.2,
        endLongitude: 80.6,
        apiKey: '   ',
      );
      expect(result, isNull);
    });
  });

  group('LocalAuthService', () {
    test('tracks local sign-in and sign-out state', () async {
      await LocalAuthService.signOut();
      expect(LocalAuthService.isSignedIn, isFalse);
      expect(LocalAuthService.currentUser, isNull);
      expect(LocalAuthService.currentUserId, isNull);

      await LocalAuthService.signIn(
        email: 'driver@nexvolt.test',
        password: 'password123',
      );
      expect(LocalAuthService.isSignedIn, isTrue);
      expect(LocalAuthService.currentUser?.email, 'driver@nexvolt.test');

      await LocalAuthService.signOut();
      expect(LocalAuthService.isSignedIn, isFalse);
    });
  });

  group('AppRepository (local mode & lifecycle)', () {
    test('seedDefaults emits empty collections in offline mode', () async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);

      await repo.seedDefaults();

      expect(await repo.watchProfile().first, isEmpty);
      expect(await repo.watchVehicles().first, isEmpty);
      expect(await repo.watchStations().first, isEmpty);
      expect(await repo.watchFavoriteStations().first, isEmpty);
      expect(await repo.watchChargingActivity().first, isEmpty);
    });

    test('vehicles are keyed by id: edit and delete touch only one car', () async {
      final repo = AppRepository(useRemoteDb: false);
      addTearDown(repo.dispose);

      final firstId = await repo.addVehicle(
        model: 'MG ZS EV',
        plate: '-',
        batteryPercent: 50,
      );
      final secondId = await repo.addVehicle(
        model: 'MG ZS EV',
        plate: '-',
        batteryPercent: 60,
      );
      expect(secondId, isNot(firstId));
      expect(await repo.watchVehicles().first, hasLength(2));

      await repo.updateVehicle(
        vehicleId: secondId,
        plate: 'WP-9999',
        batteryPercent: 120,
      );
      final vehicles = await repo.watchVehicles().first;
      expect(vehicles.first.id, firstId);
      expect(vehicles.first.plate, '-');
      expect(vehicles.last.id, secondId);
      expect(vehicles.last.plate, 'WP-9999');
      expect(vehicles.last.batteryPercent, 100);

      await repo.deleteVehicle(vehicleId: firstId);
      final remaining = await repo.watchVehicles().first;
      expect(remaining.map((v) => v.id), [secondId]);
    });

    test('local mutations update streams and dispose is idempotent', () async {
      final repo = AppRepository(useRemoteDb: false);

      await repo.addVehicle(
        model: 'MG ZS EV',
        plate: 'WP-EV-100',
        batteryPercent: 78,
      );
      final vehicles = await repo.watchVehicles().first;
      expect(vehicles, hasLength(1));
      expect(vehicles.first.model, 'MG ZS EV');

      await repo.addChargingActivity(stationName: 'Galle Hub', energyKwh: 18.5);
      final activity = await repo.watchChargingActivity().first;
      expect(activity, hasLength(1));
      expect(activity.first.stationName, 'Galle Hub');

      await repo.updateHomeLocation(
        city: 'Colombo',
        latitude: 6.9271,
        longitude: 79.8612,
      );
      final profile = await repo.watchProfile().first;
      expect(profile['homeCity'], 'Colombo');

      expect(repo.isDisposed, isFalse);
      await repo.dispose();
      expect(repo.isDisposed, isTrue);

      // Post-dispose calls must be safe no-ops.
      await repo.dispose();
      await repo.seedDefaults();
      await repo.addVehicle(
        model: 'After Dispose',
        plate: 'NONE',
        batteryPercent: 10,
      );
    });

    test(
      'bookings, trip plans, and vehicle updates/deletes emit cleanly',
      () async {
        final repo = AppRepository(useRemoteDb: false);
        addTearDown(repo.dispose);

        await repo.createBooking(
          stationName: 'Colombo Fast Hub',
          scheduledAt: DateTime(2026, 5, 1, 9, 0),
        );
        final bookings = await repo.watchBookings().first;
        expect(bookings, hasLength(1));
        expect(bookings.first.stationName, 'Colombo Fast Hub');

        await repo.saveTripPlan(
          TripPlanModel(
            tripId: 't-1',
            userId: '',
            vehicleId: '',
            startLocationName: 'Colombo',
            destinationName: 'Galle',
            startLatitude: 0,
            startLongitude: 0,
            destinationLatitude: 0,
            destinationLongitude: 0,
            distanceKm: 120,
            estimatedDurationMinutes: 150,
            batteryAtStart: 80,
            estimatedBatteryRequired: 40,
            estimatedBatteryRemaining: 40,
            needsChargingStop: false,
            status: 'saved',
            createdAt: DateTime(2026, 5, 1),
          ),
        );
        final trips = await repo.watchTripPlans().first;
        expect(trips, hasLength(1));
        expect(trips.first.destinationName, 'Galle');

        final leafId = await repo.addVehicle(
          model: 'Nissan Leaf',
          plate: 'WP-1010',
          batteryPercent: 45,
        );
        await repo.updateVehicleBattery(vehicleId: leafId, batteryPercent: 90);
        expect((await repo.watchVehicles().first).first.batteryPercent, 90);

        await repo.deleteVehicle(vehicleId: leafId);
        expect(await repo.watchVehicles().first, isEmpty);
      },
    );

    test(
      'bookings, trip plans, and vehicle updates/deletes emit cleanly',
      () async {
        final repo = AppRepository(useRemoteDb: false);
        addTearDown(repo.dispose);

        await repo.createBooking(
          stationName: 'Colombo Fast Hub',
          scheduledAt: DateTime(2026, 5, 1, 9, 0),
        );
        final bookings = await repo.watchBookings().first;
        expect(bookings, hasLength(1));
        expect(bookings.first.stationName, 'Colombo Fast Hub');

        await repo.saveTripPlan(
          TripPlanModel(
            tripId: 't-1',
            userId: '',
            vehicleId: '',
            startLocationName: 'Colombo',
            destinationName: 'Galle',
            startLatitude: 0,
            startLongitude: 0,
            destinationLatitude: 0,
            destinationLongitude: 0,
            distanceKm: 120,
            estimatedDurationMinutes: 150,
            batteryAtStart: 80,
            estimatedBatteryRequired: 40,
            estimatedBatteryRemaining: 40,
            needsChargingStop: false,
            status: 'saved',
            createdAt: DateTime(2026, 5, 1),
          ),
        );
        final trips = await repo.watchTripPlans().first;
        expect(trips, hasLength(1));
        expect(trips.first.destinationName, 'Galle');

        final leafId = await repo.addVehicle(
          model: 'Nissan Leaf',
          plate: 'WP-1010',
          batteryPercent: 45,
        );
        await repo.updateVehicleBattery(vehicleId: leafId, batteryPercent: 90);
        expect((await repo.watchVehicles().first).first.batteryPercent, 90);

        await repo.deleteVehicle(vehicleId: leafId);
        expect(await repo.watchVehicles().first, isEmpty);
      },
    );

    test(
      'AppRepository(useRemoteDb: true) falls back locally when uninitialized and clearUserCache clears user records',
      () async {
        final repo = AppRepository(useRemoteDb: true);
        addTearDown(repo.dispose);

        await repo.updateProfile(
          name: 'Nimal Perera',
          email: 'nimal@example.com',
          homeCity: 'Colombo',
        );
        await repo.addVehicle(
          model: 'MG ZS EV',
          plate: 'WP-2020',
          batteryPercent: 72,
        );
        await repo.createBooking(
          stationName: 'Galle Hub',
          scheduledAt: DateTime(2026, 7, 1, 14, 0),
        );

        expect((await repo.watchProfile().first)['email'], 'nimal@example.com');
        expect(await repo.watchVehicles().first, hasLength(1));
        expect(await repo.watchBookings().first, hasLength(1));

        repo.clearUserCache();

        expect(await repo.watchProfile().first, isEmpty);
        expect(await repo.watchVehicles().first, isEmpty);
        expect(await repo.watchBookings().first, isEmpty);
        expect(await repo.watchTripPlans().first, isEmpty);
      },
    );
  });

  group('SessionTimeoutService', () {
    test('defaults to 15-minute timeout and expires after inactivity', () async {
      final defaultService = SessionTimeoutService();
      expect(defaultService.timeout, const Duration(minutes: 15));
      defaultService.dispose();

      var expired = false;
      final service = SessionTimeoutService(
        timeout: const Duration(milliseconds: 40),
        onSessionExpired: () => expired = true,
      );

      service.startSession();
      expect(service.isActive, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 25));
      service.recordActivity();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(expired, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 35));
      expect(expired, isTrue);
      expect(service.isActive, isFalse);
      service.dispose();
    });

    test('endSession cancels pending timeout and checkExpiration handles sleep', () {
      var now = DateTime(2026, 12, 29, 10, 0);
      var expiredCount = 0;
      final service = SessionTimeoutService(
        timeout: const Duration(minutes: 15),
        clock: () => now,
        onSessionExpired: () => expiredCount++,
      );

      service.startSession();
      now = now.add(const Duration(minutes: 14));
      service.checkExpiration();
      expect(expiredCount, 0);

      now = now.add(const Duration(minutes: 2));
      service.checkExpiration();
      expect(expiredCount, 1);
      expect(service.isActive, isFalse);

      service.startSession();
      service.endSession();
      expect(service.isActive, isFalse);
      service.dispose();
    });
  });
}
