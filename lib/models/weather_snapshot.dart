class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperature,
    required this.summary,
    required this.fetchedAt,
    this.source = 'Open-Meteo',
    this.isFromCache = false,
    this.humidityPercent,
    this.windSpeedKmh,
    this.feelsLikeC,
    this.precipitationMm,
    this.isDay,
  });

  final double temperature;
  final String summary;
  final DateTime fetchedAt;
  final String source;
  final bool isFromCache;
  final int? humidityPercent;
  final double? windSpeedKmh;
  final double? feelsLikeC;
  final double? precipitationMm;
  final bool? isDay;

  WeatherSnapshot copyWith({
    bool? isFromCache,
  }) {
    return WeatherSnapshot(
      temperature: temperature,
      summary: summary,
      fetchedAt: fetchedAt,
      source: source,
      isFromCache: isFromCache ?? this.isFromCache,
      humidityPercent: humidityPercent,
      windSpeedKmh: windSpeedKmh,
      feelsLikeC: feelsLikeC,
      precipitationMm: precipitationMm,
      isDay: isDay,
    );
  }
}
