import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/weather_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/weather_snapshot.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/shad_feedback.dart';
import 'widgets/interactive_cockpit_card.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({
    super.key,
    required this.repository,
    required this.initialLatitude,
    required this.initialLongitude,
    this.initialUsingFallbackLocation = false,
  });

  final AppRepository repository;
  final double initialLatitude;
  final double initialLongitude;
  final bool initialUsingFallbackLocation;

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  IconData _getWeatherIcon(String summary) {
    final s = summary.toLowerCase();
    if (s.contains('cloud')) return Icons.cloud_outlined;
    if (s.contains('rain') || s.contains('drizzle')) {
      return Icons.water_drop_outlined;
    }
    if (s.contains('clear') || s.contains('sun')) return Icons.wb_sunny_outlined;
    if (s.contains('snow')) return Icons.ac_unit;
    if (s.contains('thunder') || s.contains('storm')) {
      return Icons.thunderstorm_outlined;
    }
    if (s.contains('fog')) return Icons.blur_on;
    return Icons.wb_cloudy_outlined;
  }

  late final TextEditingController _latController;
  late final TextEditingController _lonController;
  late final TextEditingController _addressController;
  WeatherSnapshot? _weather;
  String _label = 'Current location';
  String? _errorMessage;
  Timer? _timer;
  bool _loading = true;
  late bool _usingFallbackLocation;

  @override
  void initState() {
    super.initState();
    _usingFallbackLocation = widget.initialUsingFallbackLocation;
    _latController = TextEditingController(
      text: widget.initialLatitude.toStringAsFixed(4),
    );
    _lonController = TextEditingController(
      text: widget.initialLongitude.toStringAsFixed(4),
    );
    _addressController = TextEditingController();
    _refreshWeather();
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshWeather(),
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _lonController.dispose();
    _addressController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final location = await LocationService.getCurrentLocation();
    if (location == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      ShadToast.show(
        context,
        title: 'Unable to access current location. Check GPS permissions.',
        variant: ShadVariant.warning,
      );
      return;
    }

    _latController.text = location.latitude.toStringAsFixed(4);
    _lonController.text = location.longitude.toStringAsFixed(4);
    _usingFallbackLocation = false;
    await _refreshWeather(forceRefresh: true);
  }

  Future<void> _refreshWeather({bool forceRefresh = false}) async {
    final latitude = double.tryParse(_latController.text.trim());
    final longitude = double.tryParse(_lonController.text.trim());
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Enter valid latitude (-90 to 90) and longitude (-180 to 180).';
      });
      ShadToast.show(
        context,
        title: _errorMessage!,
        variant: ShadVariant.warning,
      );
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final weather = await WeatherService.fetchWeather(
        latitude: latitude,
        longitude: longitude,
        forceRefresh: forceRefresh,
      );
      final label = await LocationService.readableName(latitude, longitude);
      await widget.repository.updateHomeLocation(
        city: label,
        latitude: latitude,
        longitude: longitude,
      );

      if (!mounted) return;
      setState(() {
        _weather = weather;
        _label = label;
        _loading = false;
        _errorMessage = weather == null
            ? 'Could not load weather forecast. Check your connection and retry.'
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _weather = null;
        _loading = false;
        _errorMessage = 'Could not load weather forecast. Please try again.';
      });
    }
  }

  Future<void> _searchAddress() async {
    if (_loading) return;
    final query = _addressController.text.trim();
    if (query.isEmpty) {
      ShadToast.show(
        context,
        title: 'Enter an address or city to search.',
        variant: ShadVariant.warning,
      );
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    final result = await LocationService.geocodeAddress(query);
    if (result == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      ShadToast.show(
        context,
        title: 'Address lookup failed.',
        variant: ShadVariant.destructive,
      );
      return;
    }

    _latController.text = result.latitude.toStringAsFixed(6);
    _lonController.text = result.longitude.toStringAsFixed(6);
    _label = result.formattedAddress;
    _usingFallbackLocation = false;
    await _refreshWeather(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Weather & Location')),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isDark
              ? const RadialGradient(
                  center: Alignment(0.85, -0.75),
                  radius: 1.25,
                  colors: [
                    Color(0xFF0E2419),
                    NexvoltColors.darkBackground,
                  ],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFE1F2E9),
                    Color(0xFFEAF1EE),
                    Color(0xFFDCE9E3),
                  ],
                ),
        ),
        child: RefreshIndicator(
          onRefresh: () => _refreshWeather(forceRefresh: true),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              InteractiveCockpitCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_label, style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _addressController,
                      decoration: const InputDecoration(labelText: 'Address'),
                      onSubmitted: (_) => _searchAddress(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _latController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Latitude',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: _lonController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Longitude',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: _loading
                              ? null
                              : () => _refreshWeather(forceRefresh: true),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Update Weather'),
                        ),
                        FilledButton.icon(
                          onPressed: _loading ? null : _searchAddress,
                          icon: const Icon(Icons.search),
                          label: const Text('Search Address'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _useCurrentLocation,
                          icon: const Icon(Icons.my_location),
                          label: const Text('Use My Location'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              InteractiveCockpitCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _weather == null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const DataAvailabilityBadge(
                                state: DataAvailabilityState.unavailable,
                                detail: 'Weather feed unavailable',
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _errorMessage ??
                                    'Weather data is currently unavailable.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              FilledButton.icon(
                                onPressed: () =>
                                    _refreshWeather(forceRefresh: true),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Icon(
                                    _getWeatherIcon(_weather!.summary),
                                    color: scheme.primary,
                                    size: 36,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        DataAvailabilityBadge(
                                          state: _weather!.isFromCache
                                              ? DataAvailabilityState.estimated
                                              : DataAvailabilityState.live,
                                          detail:
                                              '${_weather!.source} · ${_weather!.isFromCache ? 'Cached (5m TTL)' : 'Live'}',
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _label.split(',').first.trim(),
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        Text(
                                          '${_weather!.temperature.toStringAsFixed(1)} °C',
                                          style: theme.textTheme.headlineSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: scheme.primary,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                        Text(_weather!.summary),
                                        if (_usingFallbackLocation) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'GPS unavailable — showing default coordinates',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: NexvoltColors.warning,
                                                ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          'Last update: ${_weather!.fetchedAt.toLocal().toString().substring(0, 19)}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (_weather!.feelsLikeC != null ||
                                  _weather!.humidityPercent != null ||
                                  _weather!.windSpeedKmh != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                Wrap(
                                  spacing: AppSpacing.md,
                                  runSpacing: AppSpacing.sm,
                                  children: [
                                    if (_weather!.feelsLikeC != null)
                                      _WeatherMetricChip(
                                        icon: Icons.thermostat_outlined,
                                        label: 'Feels like',
                                        value:
                                            '${_weather!.feelsLikeC!.toStringAsFixed(1)} °C',
                                      ),
                                    if (_weather!.humidityPercent != null)
                                      _WeatherMetricChip(
                                        icon: Icons.water_drop_outlined,
                                        label: 'Humidity',
                                        value: '${_weather!.humidityPercent}%',
                                      ),
                                    if (_weather!.windSpeedKmh != null)
                                      _WeatherMetricChip(
                                        icon: Icons.air_rounded,
                                        label: 'Wind',
                                        value:
                                            '${_weather!.windSpeedKmh!.toStringAsFixed(1)} km/h',
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherMetricChip extends StatelessWidget {
  const _WeatherMetricChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
