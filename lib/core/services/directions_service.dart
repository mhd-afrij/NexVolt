import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';

class DirectionsService {
  static const int _maxCachedRoutes = 20;
  static final Map<String, List<LatLng>> _routeCache = {};
  static final Map<String, Future<List<LatLng>?>> _inFlight = {};

  @visibleForTesting
  static void clearCache() {
    _routeCache.clear();
    _inFlight.clear();
  }

  /// Fetches a route between two points using Google Directions API
  /// Returns list of LatLng points representing the route polyline, or null if failed
  static Future<List<LatLng>?> getRoute({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
    required String apiKey,
  }) async {
    if (apiKey.trim().isEmpty) {
      return null;
    }

    final key =
        '${startLatitude.toStringAsFixed(4)},${startLongitude.toStringAsFixed(4)}->'
        '${endLatitude.toStringAsFixed(4)},${endLongitude.toStringAsFixed(4)}';
    final cached = _routeCache[key];
    if (cached != null) {
      return cached;
    }

    final pending = _inFlight[key];
    if (pending != null) {
      return pending;
    }

    final future = _fetchAndCacheRoute(
      cacheKey: key,
      startLatitude: startLatitude,
      startLongitude: startLongitude,
      endLatitude: endLatitude,
      endLongitude: endLongitude,
      apiKey: apiKey.trim(),
    );
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  static Future<List<LatLng>?> _fetchAndCacheRoute({
    required String cacheKey,
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
    required String apiKey,
  }) async {
    try {
      final uri =
          Uri.https('maps.googleapis.com', '/maps/api/directions/json', {
            'origin': '$startLatitude,$startLongitude',
            'destination': '$endLatitude,$endLongitude',
            'key': apiKey,
          });

      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['status'] != 'OK') {
        return null;
      }

      final routes = data['routes'] as List<dynamic>;
      if (routes.isEmpty) {
        return null;
      }

      // Get the first route's overview polyline
      final overviewPolyline =
          routes[0]['overview_polyline']['points'] as String;

      // Decode the polyline into list of LatLng points
      final points = _decodePolyline(overviewPolyline);
      if (_routeCache.length >= _maxCachedRoutes) {
        _routeCache.remove(_routeCache.keys.first);
      }
      _routeCache[cacheKey] = points;
      return points;
    } catch (e) {
      return null;
    }
  }

  /// Decodes an encoded polyline string into a list of LatLng points
  /// Uses the Google polyline encoding algorithm
  static List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    final len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }
}
