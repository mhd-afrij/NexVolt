import 'package:flutter_test/flutter_test.dart';
import 'package:nexvolt/models/charging_session_model.dart';
import 'package:nexvolt/models/station_model.dart';
import 'package:nexvolt/models/trip_plan_model.dart';
import 'package:nexvolt/models/vehicle_model.dart';
import 'package:nexvolt/models/weather_snapshot.dart';

void main() {
  group('StationModel', () {
    test('fromMap and toMap preserve fields and handle defaults', () {
      final station = StationModel.fromMap('st-1', {
        'name': 'Colombo Fast Hub',
        'address': 'Galle Road',
        'distanceKm': 3.5,
        'latitude': 6.9271,
        'longitude': 79.8612,
        'availableSlots': 2,
        'totalSlots': 4,
        'status': 'Available',
      });

      expect(station.id, 'st-1');
      expect(station.hasAvailability, isTrue);
      expect(station.isAvailable, isTrue);
      expect(station.availabilityStatus, StationAvailabilityStatus.limited);
      expect(station.availabilityLabel, '2 / 4 slots · Limited');
      expect(station.toMap()['name'], 'Colombo Fast Hub');

      final empty = StationModel.fromMap('st-2', {});
      expect(empty.name, 'Station');
      expect(empty.hasAvailability, isFalse);
      expect(empty.isAvailable, isFalse);
      expect(empty.availabilityLabel, 'Availability unknown');
    });

    test('copyWith overrides selected fields', () {
      const original = StationModel(
        id: 'st-1',
        name: 'Hub A',
        address: 'Main St',
        distanceKm: 1.2,
        latitude: 6.9,
        longitude: 79.8,
        availableSlots: 1,
        totalSlots: 2,
      );
      final updated = original.copyWith(availableSlots: 0, status: 'Full');
      expect(updated.availableSlots, 0);
      expect(updated.isAvailable, isFalse);
      expect(updated.status, 'Full');
      expect(updated.name, 'Hub A');
    });
  });

  group('VehicleModel', () {
    test('fromMap parses explicit and legacy fields', () {
      final explicit = VehicleModel.fromMap({
        'model': 'BYD Atto 3',
        'plate': 'CAB-1234',
        'batteryPercent': 82,
        'batteryVoltage': '400V',
        'connectorType': 'CCS2',
      });
      expect(explicit.model, 'BYD Atto 3');
      expect(explicit.plate, 'CAB-1234');
      expect(explicit.batteryPercent, 82);
      expect(explicit.toMap()['connectorType'], 'CCS2');

      final legacy = VehicleModel.fromMap({
        'model': 'Nissan Leaf',
        'vehicleType': 'Hatchback',
        'company': 'Nissan',
        'battery': '65%',
      });
      expect(legacy.plate, 'Hatchback Nissan');
      expect(legacy.batteryPercent, 65);
    });
  });

  group('ChargingSessionModel', () {
    test('fromMap handles DateTime, epoch millis, ISO string, and fallback', () {
      final now = DateTime(2026, 1, 15, 10, 30);
      final fromMillis = ChargingSessionModel.fromMap({
        'stationName': 'Kandy Hub',
        'energyKwh': 24.5,
        'timestamp': now.millisecondsSinceEpoch,
      });
      expect(fromMillis.stationName, 'Kandy Hub');
      expect(fromMillis.energyKwh, 24.5);
      expect(fromMillis.timestamp, now);

      final fromIso = ChargingSessionModel.fromMap({
        'stationName': 'Galle Hub',
        'energyKwh': 10,
        'timestamp': now.toIso8601String(),
      });
      expect(fromIso.timestamp, now);
      expect(fromIso.toMap()['stationName'], 'Galle Hub');
    });
  });

  group('TripPlanModel', () {
    test('fromMap, toMap, and copyWith roundtrip correctly', () {
      final createdAt = DateTime(2026, 2, 1, 9, 0);
      final trip = TripPlanModel(
        tripId: 'trip-1',
        userId: 'user-1',
        vehicleId: 'veh-1',
        startLocationName: 'Colombo',
        destinationName: 'Kandy',
        startLatitude: 6.9271,
        startLongitude: 79.8612,
        destinationLatitude: 7.2906,
        destinationLongitude: 80.6337,
        distanceKm: 115.0,
        estimatedDurationMinutes: 180,
        batteryAtStart: 80.0,
        estimatedBatteryRequired: 45.0,
        estimatedBatteryRemaining: 35.0,
        needsChargingStop: false,
        status: 'saved',
        createdAt: createdAt,
      );

      final restored = TripPlanModel.fromMap(trip.toMap());
      expect(restored.tripId, 'trip-1');
      expect(restored.destinationName, 'Kandy');
      expect(restored.distanceKm, 115.0);
      expect(restored.createdAt, createdAt);

      final started = restored.copyWith(status: 'started');
      expect(started.status, 'started');
      expect(started.tripId, 'trip-1');
    });
  });

  group('WeatherSnapshot', () {
    test('stores weather snapshot fields', () {
      final ts = DateTime(2026, 3, 1);
      final snap = WeatherSnapshot(
        temperature: 84.5,
        summary: 'Clear sky',
        fetchedAt: ts,
      );
      expect(snap.temperature, 84.5);
      expect(snap.summary, 'Clear sky');
      expect(snap.fetchedAt, ts);
    });
  });
}
