import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:nexvolt/core/constants/data_availability.dart';
import 'package:nexvolt/core/services/trip_calculation_service.dart';
import 'package:nexvolt/models/station_model.dart';
import 'package:nexvolt/models/vehicle_model.dart';

void main() {
  late TripCalculationService service;

  setUp(() {
    service = TripCalculationService();
  });

  group('TripCalculationService.calculateBattery', () {
    const defaultVehicle = VehicleModel(
      model: 'BYD Atto 3',
      plate: 'WP-EV-2026',
      batteryPercent: 80,
      connectorType: 'CCS2',
    );

    test('computes energy, remaining SOC, and no stop when above reserve', () {
      final result = service.calculateBattery(
        distanceKm: 100.0,
        vehicle: defaultVehicle,
        batteryCapacityKWh: 60.0,
        consumptionKWhPer100Km: 16.5,
      );

      expect(result.energyRequiredKWh, closeTo(16.5, 0.001));
      expect(result.availableEnergyKWh, closeTo(48.0, 0.001));
      expect(result.remainingEnergyKWh, closeTo(31.5, 0.001));
      expect(result.remainingBatteryPercent, closeTo(52.5, 0.001));
      expect(result.batteryRequiredPercent, closeTo(27.5, 0.001));
      expect(result.needsChargingStop, isFalse);
      expect(result.recommendedStops, 0);
    });

    test('recommends 1 charging stop when remaining SOC falls below 15% reserve', () {
      final result = service.calculateBattery(
        distanceKm: 250.0,
        vehicle: defaultVehicle,
        batteryCapacityKWh: 60.0,
        consumptionKWhPer100Km: 16.5,
      );

      // 250 * 0.165 = 41.25 kWh used; 48.0 - 41.25 = 6.75 kWh (11.25% < 15%)
      expect(result.energyRequiredKWh, closeTo(41.25, 0.001));
      expect(result.remainingBatteryPercent, closeTo(11.25, 0.001));
      expect(result.needsChargingStop, isTrue);
      expect(result.recommendedStops, 1);
    });

    test('recommends multiple stops for long-distance trips exceeding capacity', () {
      const lowSocVehicle = VehicleModel(
        model: 'Nissan Leaf',
        plate: 'WP-1010',
        batteryPercent: 50,
      );
      final result = service.calculateBattery(
        distanceKm: 700.0,
        vehicle: lowSocVehicle,
        batteryCapacityKWh: 60.0,
        consumptionKWhPer100Km: 16.5,
      );

      expect(result.needsChargingStop, isTrue);
      expect(result.recommendedStops, greaterThanOrEqualTo(2));
      expect(result.remainingBatteryPercent, lessThan(0));
    });

    test('includes detourKm and clamps negative inputs safely', () {
      final withDetour = service.calculateBattery(
        distanceKm: 100.0,
        detourKm: 20.0,
        vehicle: defaultVehicle,
        batteryCapacityKWh: 60.0,
        consumptionKWhPer100Km: 15.0,
      );
      expect(withDetour.energyRequiredKWh, closeTo(18.0, 0.001));

      final negativeInputs = service.calculateBattery(
        distanceKm: -50.0,
        detourKm: -10.0,
        vehicle: const VehicleModel(
          model: 'Test EV',
          plate: 'TEST',
          batteryPercent: 150,
        ),
      );
      expect(negativeInputs.energyRequiredKWh, 0.0);
      expect(negativeInputs.availableEnergyKWh, closeTo(60.0, 0.001));
      expect(negativeInputs.remainingBatteryPercent, closeTo(100.0, 0.001));
    });

    test('throws ArgumentError for non-positive capacity or consumption', () {
      expect(
        () => service.calculateBattery(
          distanceKm: 50,
          vehicle: defaultVehicle,
          batteryCapacityKWh: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => service.calculateBattery(
          distanceKm: 50,
          vehicle: defaultVehicle,
          consumptionKWhPer100Km: -5,
        ),
        throwsArgumentError,
      );
    });
  });

  group('TripCalculationService.estimateChargingStop', () {
    test('calculates energy, duration with efficiency, cost, and detour energy', () {
      final estimate = service.estimateChargingStop(
        currentSocPercent: 20.0,
        targetSocPercent: 80.0,
        batteryCapacityKWh: 60.0,
        chargerPowerKw: 50.0,
        tariffLkrPerKwh: 68.0,
        chargingEfficiency: 0.90,
        detourKm: 5.0,
        consumptionKWhPer100Km: 16.5,
      );

      // 60% of 60 kWh = 36 kWh; 36 / (50 * 0.9) * 60 = 48 min
      expect(estimate.energyToChargeKWh, closeTo(36.0, 0.001));
      expect(estimate.estimatedDurationMinutes, 48);
      expect(estimate.estimatedCostLkr, closeTo(2448.0, 0.001));
      expect(estimate.detourEnergyKWh, closeTo(0.825, 0.001));
    });

    test('returns zero charge and duration when current SOC >= target SOC', () {
      final estimate = service.estimateChargingStop(
        currentSocPercent: 85.0,
        targetSocPercent: 80.0,
      );

      expect(estimate.energyToChargeKWh, 0.0);
      expect(estimate.estimatedDurationMinutes, 0);
      expect(estimate.estimatedCostLkr, 0.0);
    });

    test('throws ArgumentError for invalid charger power or efficiency', () {
      expect(
        () => service.estimateChargingStop(
          currentSocPercent: 20,
          chargerPowerKw: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => service.estimateChargingStop(
          currentSocPercent: 20,
          chargingEfficiency: 1.2,
        ),
        throwsArgumentError,
      );
    });
  });

  group('TripCalculationService.recommendStation', () {
    const stations = [
      StationModel(
        id: 'st-offline',
        name: 'Offline Hub',
        address: 'Midpoint Rd',
        distanceKm: 1.0,
        latitude: 7.10,
        longitude: 80.25,
        availableSlots: 4,
        totalSlots: 4,
        status: 'offline',
      ),
      StationModel(
        id: 'st-full',
        name: 'Full Hub',
        address: 'Midpoint Ave',
        distanceKm: 1.0,
        latitude: 7.10,
        longitude: 80.25,
        availableSlots: 0,
        totalSlots: 2,
        status: 'active',
      ),
      StationModel(
        id: 'st-far',
        name: 'Far CCS2 Hub',
        address: 'Kandy Rd',
        distanceKm: 50.0,
        latitude: 7.29,
        longitude: 80.63,
        availableSlots: 2,
        totalSlots: 4,
        status: 'active',
      ),
      StationModel(
        id: 'st-mid',
        name: 'Midpoint CCS2 Hub',
        address: 'Kegalle',
        distanceKm: 10.0,
        latitude: 7.12,
        longitude: 80.28,
        availableSlots: 3,
        totalSlots: 4,
        status: 'active',
      ),
    ];

    test('selects closest active available station matching connector type', () {
      final recommended = service.recommendStation(
        allStations: stations,
        routeStart: const LatLng(6.9271, 79.8612),
        routeEnd: const LatLng(7.2906, 80.6337),
        preferredConnectorType: 'ccs2',
        chargerTypesByStationId: const {
          'st-far': ['CCS2'],
          'st-mid': ['CCS2', 'Type 2'],
        },
      );

      expect(recommended, isNotNull);
      expect(recommended!.stationId, 'st-mid');
      expect(recommended.isConnectorMatch, isTrue);
      expect(recommended.availableSlots, 3);
    });

    test('returns null when no station matches availability and connector', () {
      final recommended = service.recommendStation(
        allStations: stations,
        routeStart: const LatLng(6.9271, 79.8612),
        routeEnd: const LatLng(7.2906, 80.6337),
        preferredConnectorType: 'CHAdeMO',
        chargerTypesByStationId: const {
          'st-far': ['CCS2'],
          'st-mid': ['CCS2'],
        },
      );

      expect(recommended, isNull);
    });
  });

  group('DataAvailabilityState', () {
    test('exposes expected uppercase labels for all 5 states', () {
      expect(DataAvailabilityState.live.label, 'LIVE');
      expect(DataAvailabilityState.estimated.label, 'ESTIMATED');
      expect(DataAvailabilityState.unavailable.label, 'UNAVAILABLE');
      expect(DataAvailabilityState.offline.label, 'OFFLINE');
      expect(DataAvailabilityState.demo.label, 'DEMO');
    });
  });
}
