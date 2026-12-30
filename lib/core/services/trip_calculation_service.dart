import 'dart:math';

import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/route_station_model.dart';
import '../../models/station_model.dart';
import '../../models/vehicle_model.dart';

/// Result of a trip battery calculation.
class TripCalculationResult {
  /// Energy required for the trip in kWh (including any detour).
  final double energyRequiredKWh;

  /// Energy available in the battery at departure in kWh.
  final double availableEnergyKWh;

  /// Estimated remaining energy after the trip in kWh.
  final double remainingEnergyKWh;

  /// Estimated remaining battery percentage after the trip.
  final double remainingBatteryPercent;

  /// Battery percentage required for this trip (0–200+).
  final double batteryRequiredPercent;

  /// Whether a charging stop is recommended.
  final bool needsChargingStop;

  /// Recommended minimum number of charging stops (0, 1, or 2+).
  final int recommendedStops;

  const TripCalculationResult({
    required this.energyRequiredKWh,
    required this.availableEnergyKWh,
    required this.remainingEnergyKWh,
    required this.remainingBatteryPercent,
    required this.batteryRequiredPercent,
    required this.needsChargingStop,
    this.recommendedStops = 0,
  });
}

/// Result of a charging stop duration, energy, and cost estimate.
class ChargingStopEstimate {
  /// Energy needed to reach [targetSocPercent] in kWh.
  final double energyToChargeKWh;

  /// Estimated charging duration in minutes.
  final int estimatedDurationMinutes;

  /// Estimated charging cost in LKR.
  final double estimatedCostLkr;

  /// Extra energy consumed by the station detour in kWh.
  final double detourEnergyKWh;

  const ChargingStopEstimate({
    required this.energyToChargeKWh,
    required this.estimatedDurationMinutes,
    required this.estimatedCostLkr,
    required this.detourEnergyKWh,
  });
}

/// Pure business-logic service for EV trip calculations and
/// charging station recommendations.
///
/// No UI or Firebase dependencies — fully testable in isolation.
class TripCalculationService {
  /// Safety reserve threshold (15 % of battery capacity).
  static const double safetyReservePercent = 15.0;

  /// Default EV battery capacity when vehicle metadata omits capacity.
  static const double defaultBatteryCapacityKWh = 60.0;

  /// Default EV energy consumption in kWh per 100 km.
  static const double defaultConsumptionKWhPer100Km = 16.5;

  /// Default AC/DC charger power in kW when station telemetry is unavailable.
  static const double defaultChargerPowerKw = 50.0;

  /// Default energy tariff in LKR per kWh.
  static const double defaultTariffLkrPerKwh = 68.0;

  /// Typical grid-to-battery charging efficiency factor.
  static const double defaultChargingEfficiency = 0.90;

  // ─────────────────────────────────────────────────────────────────────
  // Battery calculation
  // ─────────────────────────────────────────────────────────────────────

  /// Calculates battery usage and whether a charging stop is needed.
  ///
  /// [distanceKm] – route distance in kilometres (negative values clamped to 0).
  /// [vehicle] – selected vehicle providing current SOC (%).
  /// [batteryCapacityKWh] – usable battery capacity in kWh (must be > 0).
  /// [consumptionKWhPer100Km] – consumption rate in kWh/100km (must be > 0).
  /// [reservePercent] – safety reserve SOC % (0–100, defaults to 15%).
  /// [detourKm] – optional detour distance in km (negative values clamped to 0).
  TripCalculationResult calculateBattery({
    required double distanceKm,
    required VehicleModel vehicle,
    double batteryCapacityKWh = defaultBatteryCapacityKWh,
    double consumptionKWhPer100Km = defaultConsumptionKWhPer100Km,
    double reservePercent = safetyReservePercent,
    double detourKm = 0.0,
  }) {
    if (batteryCapacityKWh <= 0) {
      throw ArgumentError.value(
        batteryCapacityKWh,
        'batteryCapacityKWh',
        'Battery capacity must be greater than 0 kWh.',
      );
    }
    if (consumptionKWhPer100Km <= 0) {
      throw ArgumentError.value(
        consumptionKWhPer100Km,
        'consumptionKWhPer100Km',
        'Consumption must be greater than 0 kWh/100km.',
      );
    }

    final safeDistanceKm = max(0.0, distanceKm) + max(0.0, detourKm);
    final safeSocPercent = vehicle.batteryPercent.toDouble().clamp(0.0, 100.0);
    final safeReservePercent = reservePercent.clamp(0.0, 100.0);
    final efficiencyKWhPerKm = consumptionKWhPer100Km / 100.0;

    // Energy required = total distance × efficiency (kWh/km)
    final energyRequiredKWh = safeDistanceKm * efficiencyKWhPerKm;

    // Available energy = capacity × current SOC percentage
    final availableEnergyKWh = batteryCapacityKWh * (safeSocPercent / 100.0);

    // Remaining energy after trip
    final remainingEnergyKWh = availableEnergyKWh - energyRequiredKWh;

    // Remaining battery percentage
    final remainingBatteryPercent =
        (remainingEnergyKWh / batteryCapacityKWh) * 100.0;

    // Percentage of battery capacity required for this trip
    final batteryRequiredPercent =
        (energyRequiredKWh / batteryCapacityKWh) * 100.0;

    // A charging stop is needed if remaining battery falls below the reserve.
    final needsChargingStop = remainingBatteryPercent < safeReservePercent;

    int recommendedStops = 0;
    if (needsChargingStop) {
      final deficitPercent = safeReservePercent - remainingBatteryPercent;
      final usableChargePerStop = (80.0 - safeReservePercent).clamp(10.0, 80.0);
      recommendedStops = max(1, (deficitPercent / usableChargePerStop).ceil());
    }

    return TripCalculationResult(
      energyRequiredKWh: energyRequiredKWh,
      availableEnergyKWh: availableEnergyKWh,
      remainingEnergyKWh: remainingEnergyKWh.clamp(
        -batteryCapacityKWh,
        batteryCapacityKWh,
      ),
      remainingBatteryPercent: remainingBatteryPercent.clamp(-100.0, 100.0),
      batteryRequiredPercent: batteryRequiredPercent.clamp(0.0, 500.0),
      needsChargingStop: needsChargingStop,
      recommendedStops: recommendedStops,
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Charging stop & cost estimation
  // ─────────────────────────────────────────────────────────────────────

  /// Estimates energy to charge, charging time, detour energy, and cost.
  ChargingStopEstimate estimateChargingStop({
    required double currentSocPercent,
    double targetSocPercent = 80.0,
    double batteryCapacityKWh = defaultBatteryCapacityKWh,
    double chargerPowerKw = defaultChargerPowerKw,
    double tariffLkrPerKwh = defaultTariffLkrPerKwh,
    double chargingEfficiency = defaultChargingEfficiency,
    double detourKm = 0.0,
    double consumptionKWhPer100Km = defaultConsumptionKWhPer100Km,
  }) {
    if (batteryCapacityKWh <= 0) {
      throw ArgumentError.value(
        batteryCapacityKWh,
        'batteryCapacityKWh',
        'Battery capacity must be greater than 0 kWh.',
      );
    }
    if (chargerPowerKw <= 0) {
      throw ArgumentError.value(
        chargerPowerKw,
        'chargerPowerKw',
        'Charger power must be greater than 0 kW.',
      );
    }
    if (chargingEfficiency <= 0 || chargingEfficiency > 1.0) {
      throw ArgumentError.value(
        chargingEfficiency,
        'chargingEfficiency',
        'Charging efficiency must be in (0, 1].',
      );
    }

    final safeCurrent = currentSocPercent.clamp(0.0, 100.0);
    final safeTarget = targetSocPercent.clamp(safeCurrent, 100.0);
    final deltaSoc = safeTarget - safeCurrent;

    final energyToChargeKWh = batteryCapacityKWh * (deltaSoc / 100.0);
    final detourEnergyKWh =
        max(0.0, detourKm) * (max(0.1, consumptionKWhPer100Km) / 100.0);

    final effectivePowerKw = chargerPowerKw * chargingEfficiency;
    final estimatedDurationMinutes = energyToChargeKWh <= 0
        ? 0
        : ((energyToChargeKWh / effectivePowerKw) * 60.0).ceil();

    final estimatedCostLkr =
        energyToChargeKWh * max(0.0, tariffLkrPerKwh);

    return ChargingStopEstimate(
      energyToChargeKWh: energyToChargeKWh,
      estimatedDurationMinutes: estimatedDurationMinutes,
      estimatedCostLkr: estimatedCostLkr,
      detourEnergyKWh: detourEnergyKWh,
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Station recommendation
  // ─────────────────────────────────────────────────────────────────────

  /// Returns the best recommended [RouteStationModel] from [allStations],
  /// or `null` if none is suitable.
  ///
  /// Selection criteria (in order):
  ///   1. Station must not be inactive/offline/maintenance.
  ///   2. Station must have available slots (> 0).
  ///   3. If [preferredConnectorType] and [chargerTypesByStationId] are
  ///      provided, station charger types must include it.
  ///   4. The closest station to the route midpoint is chosen.
  RouteStationModel? recommendStation({
    required List<StationModel> allStations,
    required LatLng routeStart,
    required LatLng routeEnd,
    String? preferredConnectorType,
    Map<String, List<String>> chargerTypesByStationId = const {},
  }) {
    final midpoint = _midpoint(routeStart, routeEnd);
    final preferred = preferredConnectorType?.trim().toLowerCase() ?? '';

    final candidates = allStations.where((s) {
      final statusLower = s.status?.trim().toLowerCase() ?? '';
      if (statusLower == 'inactive' ||
          statusLower == 'offline' ||
          statusLower == 'maintenance') {
        return false;
      }
      if (!s.isAvailable) return false;

      final types = chargerTypesByStationId[s.id] ?? const <String>[];
      if (preferred.isNotEmpty && types.isNotEmpty) {
        final match = types.any((t) => t.toLowerCase() == preferred);
        if (!match) return false;
      }
      return true;
    }).toList();

    if (candidates.isEmpty) return null;

    final scored = candidates.map((s) {
      final dist = _haversineKm(
        midpoint.latitude,
        midpoint.longitude,
        s.latitude,
        s.longitude,
      );
      final types = chargerTypesByStationId[s.id] ?? const <String>[];
      final isMatch = preferred.isEmpty ||
          types.any((t) => t.toLowerCase() == preferred);

      return RouteStationModel(
        stationId: s.id,
        name: s.name,
        position: LatLng(s.latitude, s.longitude),
        chargerTypes: types,
        availableSlots: s.availableSlots ?? 0,
        distanceFromRouteMidpointKm: dist,
        isConnectorMatch: isMatch,
      );
    }).toList();

    scored.sort(
      (a, b) => a.distanceFromRouteMidpointKm
          .compareTo(b.distanceFromRouteMidpointKm),
    );

    return scored.first;
  }

  // ─────────────────────────────────────────────────────────────────────
  // Private helpers
  // ─────────────────────────────────────────────────────────────────────

  LatLng _midpoint(LatLng a, LatLng b) {
    return LatLng(
      (a.latitude + b.latitude) / 2.0,
      (a.longitude + b.longitude) / 2.0,
    );
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _toRad(double deg) => deg * pi / 180.0;
}
