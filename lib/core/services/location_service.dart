import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'directions_service.dart';

class GeocodeResult {
  const GeocodeResult({
    required this.latitude,
    required this.longitude,
    required this.formattedAddress,
  });

  final double latitude;
  final double longitude;
  final String formattedAddress;
}

class RouteInfo {
  const RouteInfo({required this.distanceKm, required this.durationMinutes});

  final double distanceKm;
  final int durationMinutes;

  String get distanceLabel {
    if (distanceKm >= 1) {
      return '${distanceKm.toStringAsFixed(1)} km';
    }
    return '${(distanceKm * 1000).toInt()} m';
  }

  String get durationLabel {
    if (durationMinutes >= 60) {
      final hours = durationMinutes ~/ 60;
      final mins = durationMinutes % 60;
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
    return '$durationMinutes min';
  }
}

class LocationService {
  static Future<GeocodeResult?> geocodeAddress(String address) async {
    try {
      final locations = await locationFromAddress(address);
      if (locations.isEmpty) return null;
      final first = locations.first;
      final lat = first.latitude;
      final lon = first.longitude;
      final formatted = await readableName(lat, lon);

      return GeocodeResult(
        latitude: lat,
        longitude: lon,
        formattedAddress: formatted,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<Position?> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String> readableName(double latitude, double longitude) async {
    try {
      final places = await placemarkFromCoordinates(latitude, longitude);
      if (places.isEmpty) {
        return '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}';
      }
      final place = places.first;
      final city =
          place.locality ?? place.subAdministrativeArea ?? 'Unknown City';
      final country = place.country ?? '';
      return '$city, $country';
    } catch (_) {
      return '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}';
    }
  }

  /// Fetches directions from Google Directions API.
  /// Returns a tuple of (`RouteInfo`, `List<LatLng>` polyline points) or null if failed.
  static Future<({RouteInfo route, List<LatLng> points})?> getDirections({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
    required String apiKey,
  }) async {
    final points = await DirectionsService.getRoute(
      startLatitude: startLatitude,
      startLongitude: startLongitude,
      endLatitude: endLatitude,
      endLongitude: endLongitude,
      apiKey: apiKey,
    );

    if (points == null || points.isEmpty) {
      return null;
    }

    // Calculate total distance from the polyline points (sum of segment distances)
    double totalDistanceMeters = 0;
    for (int i = 0; i < points.length - 1; i++) {
      totalDistanceMeters += Geolocator.distanceBetween(
        points[i].latitude,
        points[i].longitude,
        points[i + 1].latitude,
        points[i + 1].longitude,
      );
    }
    final distanceKm = totalDistanceMeters / 1000;

    // Estimate duration: assume average urban driving speed of 30 km/h
    const double averageSpeedKmH = 30.0;
    final int durationMinutes = (distanceKm / averageSpeedKmH * 60).round();

    final route = RouteInfo(
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
    );

    return (route: route, points: points);
  }

  static RouteInfo calculateRoute({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    // Calculate straight-line distance using Haversine formula
    const double earthRadius = 6371000; // meters

    final double lat1Rad = startLatitude * 3.141592653589793 / 180;
    final double lat2Rad = endLatitude * 3.141592653589793 / 180;
    final double deltaLat =
        (endLatitude - startLatitude) * 3.141592653589793 / 180;
    final double deltaLon =
        (endLongitude - startLongitude) * 3.141592653589793 / 180;

    final double a =
        _sin(deltaLat / 2) * _sin(deltaLat / 2) +
        _cos(lat1Rad) * _cos(lat2Rad) * _sin(deltaLon / 2) * _sin(deltaLon / 2);
    final double c = 2 * _atan2(_sqrt(a), _sqrt(1 - a));

    final double distanceMeters = earthRadius * c;
    final double distanceKm = distanceMeters / 1000;

    // Estimate duration: assume average urban driving speed of 30 km/h
    const double averageSpeedKmH = 30.0;
    final int durationMinutes = (distanceKm / averageSpeedKmH * 60).round();

    return RouteInfo(distanceKm: distanceKm, durationMinutes: durationMinutes);
  }

  // Simple math helpers to avoid dart:math import
  static double _sin(double x) {
    return x - (x * x * x) / 6 + (x * x * x * x * x) / 120;
  }

  static double _cos(double x) {
    return 1 - (x * x) / 2 + (x * x * x * x) / 24;
  }

  static double _sqrt(double x) {
    if (x <= 0) return 0;
    double guess = x / 2;
    for (int i = 0; i < 10; i++) {
      guess = (guess + x / guess) / 2;
    }
    return guess;
  }

  static double _atan2(double y, double x) {
    if (x > 0) return _atan(y / x);
    if (x < 0 && y >= 0) return _atan(y / x) + 3.141592653589793;
    if (x < 0 && y < 0) return _atan(y / x) - 3.141592653589793;
    if (x == 0 && y > 0) return 3.141592653589793 / 2;
    if (x == 0 && y < 0) return -3.141592653589793 / 2;
    return 0;
  }

  static double _atan(double x) {
    if (x.abs() > 1) {
      return (3.141592653589793 / 2) - _atan(1 / x);
    }
    return x - (x * x * x) / 3 + (x * x * x * x * x) / 5;
  }
}
