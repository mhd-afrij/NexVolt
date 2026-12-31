import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexvolt/core/services/weather_service.dart';
import 'package:nexvolt/models/weather_snapshot.dart';
import 'package:nexvolt/screens/home/widgets/weather_summary_card.dart';

void main() {
  setUp(() {
    WeatherService.clearCache();
  });

  test(
    'WeatherService parses Open-Meteo real-time fields and marks cache hits',
    () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        expect(request.url.host, 'api.open-meteo.com');
        expect(request.url.path, '/v1/forecast');
        expect(request.url.queryParameters['temperature_unit'], 'celsius');
        expect(request.url.queryParameters['wind_speed_unit'], 'kmh');
        return http.Response(
          jsonEncode({
            'current': {
              'temperature_2m': 29.4,
              'relative_humidity_2m': 74,
              'apparent_temperature': 33.1,
              'is_day': 1,
              'precipitation': 0.2,
              'weather_code': 2,
              'wind_speed_10m': 14.5,
            },
          }),
          200,
        );
      });

      final live = await WeatherService.fetchWeather(
        latitude: 6.9271,
        longitude: 79.8612,
        client: client,
      );

      expect(calls, 1);
      expect(live, isNotNull);
      expect(live!.temperature, 29.4);
      expect(live.summary, 'Partly cloudy');
      expect(live.source, 'Open-Meteo');
      expect(live.isFromCache, isFalse);
      expect(live.humidityPercent, 74);
      expect(live.feelsLikeC, 33.1);
      expect(live.windSpeedKmh, 14.5);
      expect(live.precipitationMm, 0.2);
      expect(live.isDay, isTrue);

      final cached = await WeatherService.fetchWeather(
        latitude: 6.9271,
        longitude: 79.8612,
        client: client,
      );
      expect(calls, 1);
      expect(cached!.isFromCache, isTrue);

      final refreshed = await WeatherService.fetchWeather(
        latitude: 6.9271,
        longitude: 79.8612,
        forceRefresh: true,
        client: client,
      );
      expect(calls, 2);
      expect(refreshed!.isFromCache, isFalse);
    },
  );

  test(
    'WeatherService returns null when Open-Meteo lacks temperature_2m',
    () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'current': {'weather_code': 0},
          }),
          200,
        ),
      );

      final result = await WeatherService.fetchWeather(
        latitude: 7.2906,
        longitude: 80.6337,
        client: client,
      );
      expect(result, isNull);
    },
  );

  testWidgets(
    'WeatherSummaryCard shows Live indicator, Cached/Default indicator, and Retry state',
    (tester) async {
      var retried = false;
      final liveSnapshot = WeatherSnapshot(
        temperature: 28.5,
        summary: 'Rainy',
        fetchedAt: DateTime.now(),
        source: 'Open-Meteo',
        isFromCache: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeatherSummaryCard(
              locationLabel: 'Colombo',
              weather: liveSnapshot,
              loading: false,
              onTap: () {},
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text('28.5 °C'), findsOneWidget);
      expect(find.text('Live · Just now'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeatherSummaryCard(
              locationLabel: 'Colombo',
              weather: liveSnapshot.copyWith(isFromCache: true),
              loading: false,
              usingFallbackLocation: true,
              onTap: () {},
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      expect(find.text('Cached · Just now · Default'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeatherSummaryCard(
              locationLabel: 'Colombo',
              weather: null,
              loading: false,
              onTap: () {},
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      expect(find.text('Weather unavailable'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    },
  );
}
