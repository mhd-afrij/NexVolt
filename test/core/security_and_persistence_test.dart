import 'package:flutter_test/flutter_test.dart';
import 'package:nexvolt/core/services/firestore_service.dart';
import 'package:nexvolt/models/app_notification_model.dart';
import 'package:nexvolt/models/payment_method_model.dart';
import 'package:nexvolt/models/station_model.dart';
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

    test(
      'payment methods: add, remove, default toggle, clearUserCache, and reject/strip PAN & CVV',
      () async {
        final repo = AppRepository();
        addTearDown(repo.dispose);

        await repo.addPaymentMethod(
          const PaymentMethodModel(
            id: 'pm-1',
            label: 'Personal Visa',
            brand: 'Visa',
            holderName: 'A. Perera',
            last4: '4242',
            expiry: '12/28',
            isDefault: true,
          ),
        );
        await repo.addPaymentMethod(
          const PaymentMethodModel(
            id: 'pm-2',
            label: 'Work Mastercard',
            brand: 'Mastercard',
            holderName: 'A. Perera',
            last4: '8295',
            expiry: '06/29',
            isDefault: true,
          ),
        );

        final methods = await repo.watchPaymentMethods().first;
        expect(methods.length, 2);
        expect(methods.first.id, 'pm-2');
        expect(methods.first.isDefault, isTrue);
        expect(methods.last.isDefault, isFalse);

        // Rejects 16-digit card number in last4 or label
        await expectLater(
          repo.addPaymentMethod(
            const PaymentMethodModel(
              id: 'pm-bad-1',
              label: 'Unsafe Card',
              brand: 'Visa',
              holderName: 'Test',
              last4: '4111111111111111',
              expiry: '12/28',
            ),
          ),
          throwsArgumentError,
        );
        await expectLater(
          repo.addPaymentMethod(
            const PaymentMethodModel(
              id: 'pm-bad-2',
              label: '4111 1111 1111 1111',
              brand: 'Visa',
              holderName: 'Test',
              last4: '1111',
              expiry: '12/28',
            ),
          ),
          throwsArgumentError,
        );
        await expectLater(
          repo.addPaymentMethod(
            const PaymentMethodModel(
              id: 'pm-bad-3',
              label: '13-digit PAN',
              brand: 'Visa',
              holderName: 'Test',
              last4: '4111-1111-1111-1',
              expiry: '12/28',
            ),
          ),
          throwsArgumentError,
        );

        // Strips CVV and cardNumber/PAN in fromMap & toMap
        final parsed = PaymentMethodModel.fromMap({
          'label': 'Card 4111 2222 3333 4444',
          'brand': 'Visa',
          'holderName': 'Test User',
          'last4': '4111222233334444',
          'expiry': '01/30',
          'cvv': '999',
          'cardNumber': '4111222233334444',
        }, id: 'pm-sanitized');
        expect(parsed.last4, isEmpty);
        expect(parsed.label.contains('4111'), isFalse);
        final serialized = parsed.toMap();
        expect(serialized.containsKey('cvv'), isFalse);
        expect(serialized.containsKey('cardNumber'), isFalse);

        await repo.removePaymentMethod('pm-1');
        expect((await repo.watchPaymentMethods().first).length, 1);

        repo.clearUserCache();
        expect(await repo.watchPaymentMethods().first, isEmpty);
      },
    );

    test(
      'notifications: add, watch, markNotificationRead, and clearUserCache',
      () async {
        final repo = AppRepository();
        addTearDown(repo.dispose);

        await repo.addNotification(
          AppNotificationModel(
            notificationId: 'n-1',
            userId: 'u-1',
            title: 'Charge Complete',
            message: 'Your vehicle is at 90%.',
            type: 'session',
            isRead: false,
            createdAt: DateTime(2026, 12, 31, 9, 0),
          ),
        );

        var items = await repo.watchNotifications().first;
        expect(items.length, 1);
        expect(items.first.isRead, isFalse);

        await repo.markNotificationRead('n-1');
        items = await repo.watchNotifications().first;
        expect(items.first.isRead, isTrue);

        repo.clearUserCache();
        expect(await repo.watchNotifications().first, isEmpty);
      },
    );

    test(
      'favorites: add, toggle, remove, and clearUserCache',
      () async {
        final repo = AppRepository();
        addTearDown(repo.dispose);

        const station = StationModel(
          id: 'st-fav-1',
          name: 'Colombo City Hub',
          address: 'Galle Face',
          distanceKm: 2.4,
          latitude: 6.9271,
          longitude: 79.8612,
        );

        expect(repo.isFavoriteStation('st-fav-1'), isFalse);
        await repo.addFavoriteStation(station);
        expect(repo.isFavoriteStation('st-fav-1'), isTrue);
        var favs = await repo.watchFavoriteStations().first;
        expect(favs.map((s) => s.id), ['st-fav-1']);

        await repo.toggleFavoriteStation(station);
        expect(repo.isFavoriteStation('st-fav-1'), isFalse);
        favs = await repo.watchFavoriteStations().first;
        expect(favs, isEmpty);

        await repo.addFavoriteStation(station);
        await repo.removeFavoriteStation('st-fav-1');
        expect(await repo.watchFavoriteStations().first, isEmpty);

        await repo.addFavoriteStation(station);
        repo.clearUserCache();
        expect(await repo.watchFavoriteStations().first, isEmpty);
      },
    );
  });
}
