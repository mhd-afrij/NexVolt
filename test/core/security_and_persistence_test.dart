import 'package:flutter_test/flutter_test.dart';
import 'package:nexvolt/core/services/firestore_service.dart';
import 'package:nexvolt/models/trip_plan_model.dart';

void main() {
  group('Admin authorization regression tests', () {
    test('returns false when Firebase is uninitialized / unauthenticated', () async {
      final repo = AppRepository();
      expect(await repo.isCurrentUserAdmin(), isFalse);
      expect(await repo.refreshAdminClaims(), isFalse);
    });

    test('denies normal user without admin claim and blocks station write', () async {
      final repo = AppRepository(
        claimsLoader: ({bool forceRefresh = false}) async => {'admin': false},
      );

      expect(await repo.isCurrentUserAdmin(), isFalse);
      await expectLater(
        repo.updateStationAvailability(
          stationId: 'st-1',
          availableSlots: 2,
          totalSlots: 4,
          status: 'active',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('allows admin user with valid non-expired custom claim', () async {
      final futureExp =
          DateTime.now().add(const Duration(minutes: 30)).millisecondsSinceEpoch ~/
              1000;
      final repo = AppRepository(
        claimsLoader: ({bool forceRefresh = false}) async => {
          'admin': true,
          'exp': futureExp,
        },
      );

      expect(await repo.isCurrentUserAdmin(), isTrue);
      await repo.updateStationAvailability(
        stationId: 'st-1',
        availableSlots: 1,
        totalSlots: 4,
        status: 'active',
      );
    });

    test('refreshes expired claim once and fails closed if still expired', () async {
      final pastExp =
          DateTime.now().subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/
              1000;
      final futureExp =
          DateTime.now().add(const Duration(minutes: 15)).millisecondsSinceEpoch ~/
              1000;

      var calls = 0;
      final repoRecovering = AppRepository(
        claimsLoader: ({bool forceRefresh = false}) async {
          calls++;
          if (!forceRefresh) return {'admin': true, 'exp': pastExp};
          return {'admin': true, 'exp': futureExp};
        },
      );
      expect(await repoRecovering.isCurrentUserAdmin(), isTrue);
      expect(calls, 2);

      final repoStillExpired = AppRepository(
        claimsLoader: ({bool forceRefresh = false}) async => {
          'admin': true,
          'exp': pastExp,
        },
      );
      expect(await repoStillExpired.isCurrentUserAdmin(), isFalse);
    });

    test('fails closed when claims loader throws', () async {
      final repo = AppRepository(
        claimsLoader: ({bool forceRefresh = false}) async =>
            throw Exception('network error'),
      );
      expect(await repo.isCurrentUserAdmin(), isFalse);
    });
  });

  group('Repository persistence & duplicate guard tests', () {
    test('createBooking prevents duplicate reservations within 5 minutes', () async {
      final repo = AppRepository();
      final scheduled = DateTime(2026, 12, 30, 18, 0);

      await repo.createBooking(
        stationName: 'Colombo Fast Hub',
        scheduledAt: scheduled,
      );

      await expectLater(
        repo.createBooking(
          stationName: 'Colombo Fast Hub',
          scheduledAt: scheduled.add(const Duration(minutes: 2)),
        ),
        throwsA(isA<StateError>()),
      );

      // Different time window (> 5 min) succeeds
      await repo.createBooking(
        stationName: 'Colombo Fast Hub',
        scheduledAt: scheduled.add(const Duration(minutes: 30)),
      );

      final bookings = await repo.watchBookings().first;
      expect(bookings.length, 2);
      await repo.dispose();
    });

    test('saveTripPlan deduplicates by tripId and clearUserCache isolates state', () async {
      final repo = AppRepository();
      final trip = TripPlanModel(
        tripId: 'trip-1',
        userId: 'u1',
        vehicleId: 'v1',
        startLocationName: 'Colombo',
        destinationName: 'Kandy',
        startLatitude: 6.9271,
        startLongitude: 79.8612,
        destinationLatitude: 7.2906,
        destinationLongitude: 80.6337,
        distanceKm: 115,
        estimatedDurationMinutes: 160,
        batteryAtStart: 85,
        estimatedBatteryRequired: 42,
        estimatedBatteryRemaining: 43,
        needsChargingStop: false,
        status: 'saved',
        createdAt: DateTime(2026, 12, 30),
      );

      await repo.saveTripPlan(trip);
      await repo.saveTripPlan(trip.copyWith(status: 'completed'));

      final plans = await repo.watchTripPlans().first;
      expect(plans.length, 1);
      expect(plans.first.status, 'completed');

      await repo.updateHomeLocation(
        city: 'Colombo',
        latitude: 6.9271,
        longitude: 79.8612,
      );
      expect((await repo.watchProfile().first)['homeCity'], 'Colombo');

      repo.clearUserCache();
      expect(await repo.watchTripPlans().first, isEmpty);
      expect(await repo.watchProfile().first, isEmpty);
      await repo.dispose();
    });
  });
}
