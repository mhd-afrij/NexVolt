import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../models/weather_snapshot.dart';

class WeatherService {
  const WeatherService._();

  static const Duration _cacheTtl = Duration(minutes: 5);
  static final Map<String, WeatherSnapshot> _cache = {};

  @visibleForTesting
  static void clearCache() => _cache.clear();

  static Future<WeatherSnapshot?> fetchWeather({
    required double latitude,
    required double longitude,
    bool forceRefresh = false,
    http.Client? client,
  }) async {
    final cacheKey =
        '${latitude.toStringAsFixed(2)},${longitude.toStringAsFixed(2)}';
    if (!forceRefresh) {
      final cached = _cache[cacheKey];
      if (cached != null &&
          DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
        return cached.copyWith(isFromCache: true);
      }
    }

    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    try {
      // Primary: Open-Meteo real-time forecast API (https://open-meteo.com/en/docs).
      final openMeteo = await _fetchFromOpenMeteo(
        latitude: latitude,
        longitude: longitude,
        client: httpClient,
      );
      final result =
          openMeteo ??
          await _fetchFromOpenWeather(
            latitude: latitude,
            longitude: longitude,
            client: httpClient,
          );
      if (result != null) {
        if (_cache.length >= 16) {
          _cache.remove(_cache.keys.first);
        }
        _cache[cacheKey] = result;
      }
      return result;
    } finally {
      if (ownsClient) {
        httpClient.close();
      }
    }
  }

  static Future<WeatherSnapshot?> _fetchFromOpenMeteo({
    required double latitude,
    required double longitude,
    required http.Client client,
  }) async {
    final uri = Uri.parse(AppConfig.openMeteoForecastUrl).replace(
      queryParameters: <String, String>{
        'latitude': '$latitude',
        'longitude': '$longitude',
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m',
        'temperature_unit': 'celsius',
        'wind_speed_unit': 'kmh',
        'timezone': 'auto',
      },
    );

    try {
      final response =
          await client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        return null;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final current = body['current'] as Map<String, dynamic>?;
      if (current == null) {
        return null;
      }

      final temp = (current['temperature_2m'] as num?)?.toDouble();
      if (temp == null || !temp.isFinite) {
        return null;
      }

      final code = (current['weather_code'] as num?)?.toInt();
      final humidity = (current['relative_humidity_2m'] as num?)?.round();
      final feelsLike = (current['apparent_temperature'] as num?)?.toDouble();
      final windSpeed = (current['wind_speed_10m'] as num?)?.toDouble();
      final precipitation = (current['precipitation'] as num?)?.toDouble();
      final isDayRaw = (current['is_day'] as num?)?.toInt();

      return WeatherSnapshot(
        temperature: temp,
        summary: _description(code),
        fetchedAt: DateTime.now(),
        source: 'Open-Meteo',
        isFromCache: false,
        humidityPercent: humidity,
        windSpeedKmh:
            windSpeed != null && windSpeed.isFinite ? windSpeed : null,
        feelsLikeC: feelsLike != null && feelsLike.isFinite ? feelsLike : null,
        precipitationMm:
            precipitation != null && precipitation.isFinite
                ? precipitation
                : null,
        isDay: isDayRaw == null ? null : isDayRaw == 1,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<WeatherSnapshot?> _fetchFromOpenWeather({
    required double latitude,
    required double longitude,
    required http.Client client,
  }) async {
    final key = AppConfig.weatherApiKey.trim();
    if (key.isEmpty) {
      return null;
    }

    final uri = Uri.https(
      AppConfig.openWeatherHost,
      AppConfig.openWeatherPath,
      {
        'lat': '$latitude',
        'lon': '$longitude',
        'appid': key,
        'units': 'metric',
      },
    );

    try {
      final response =
          await client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        return null;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final main = body['main'] as Map<String, dynamic>?;
      final weatherList = body['weather'] as List<dynamic>?;
      if (main == null || weatherList == null || weatherList.isEmpty) {
        return null;
      }

      final weather = weatherList.first as Map<String, dynamic>?;
      final temp = (main['temp'] as num?)?.toDouble();
      final summary = (weather?['description'] as String?)?.trim();
      if (temp == null || !temp.isFinite) {
        return null;
      }

      final humidity = (main['humidity'] as num?)?.round();
      final feelsLike = (main['feels_like'] as num?)?.toDouble();
      final windMs =
          ((body['wind'] as Map<String, dynamic>?)?['speed'] as num?)
              ?.toDouble();

      return WeatherSnapshot(
        temperature: temp,
        summary: summary == null || summary.isEmpty
            ? 'Weather update available'
            : summary,
        fetchedAt: DateTime.now(),
        source: 'OpenWeather',
        isFromCache: false,
        humidityPercent: humidity,
        windSpeedKmh: windMs != null && windMs.isFinite ? windMs * 3.6 : null,
        feelsLikeC: feelsLike != null && feelsLike.isFinite ? feelsLike : null,
      );
    } catch (_) {
      return null;
    }
  }

  /// WMO Weather interpretation codes from Open-Meteo docs.
  static String _description(int? code) {
    if (code == null) return 'Weather update available';
    switch (code) {
      case 0:
        return 'Clear sky';
      case 1:
        return 'Mainly clear';
      case 2:
        return 'Partly cloudy';
      case 3:
        return 'Overcast';
      case 45:
      case 48:
        return 'Foggy';
      case 51:
      case 53:
      case 55:
      case 56:
      case 57:
        return 'Drizzle';
      case 61:
      case 63:
      case 65:
      case 66:
      case 67:
      case 80:
      case 81:
      case 82:
        return 'Rainy';
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return 'Snowy';
      case 95:
      case 96:
      case 99:
        return 'Thunderstorms';
      default:
        return 'Weather update available';
    }
  }
}
