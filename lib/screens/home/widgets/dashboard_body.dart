import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/weather_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../models/weather_snapshot.dart';
import '../../../widgets/shad_feedback.dart';
import 'favorite_station_card.dart';
import 'map_explorer_card.dart';
import 'quick_actions_row.dart';
import 'recent_charging_card.dart';
import 'vehicle_status_card.dart';
import 'weather_summary_card.dart';
import 'welcome_header_card.dart';

class DashboardBody extends StatefulWidget {
  const DashboardBody({
    super.key,
    required this.repository,
    required this.onGoToStations,
    required this.onGoToPlanner,
    required this.onGoToGarage,
    required this.onGoToAccount,
    this.startupWarning,
    required this.enableMaps,
  });

  final AppRepository repository;
  final VoidCallback onGoToStations;
  final VoidCallback onGoToPlanner;
  final VoidCallback onGoToGarage;
  final VoidCallback onGoToAccount;
  final String? startupWarning;
  final bool enableMaps;

  @override
  State<DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<DashboardBody> {
  WeatherSnapshot? _weather;
  String _locationLabel = 'Detecting location';
  LatLng _currentLatLng = const LatLng(
    AppConfig.fallbackLatitude,
    AppConfig.fallbackLongitude,
  );
  bool _usingFallbackLocation = false;
  bool _loadingWeather = true;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _loadLocationAndWeather();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _zoomMap(double delta) async {
    final controller = _mapController;
    if (controller == null) return;
    try {
      await controller.animateCamera(
        delta > 0 ? CameraUpdate.zoomIn() : CameraUpdate.zoomOut(),
      );
    } catch (_) {}
  }

  Future<void> _loadLocationAndWeather({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() => _loadingWeather = true);

    try {
      final location = await LocationService.getCurrentLocation();
      final usedFallback = location == null;
      if (location != null) {
        _currentLatLng = LatLng(location.latitude, location.longitude);
        _locationLabel = await LocationService.readableName(
          location.latitude,
          location.longitude,
        );
      } else {
        _locationLabel = await LocationService.readableName(
          _currentLatLng.latitude,
          _currentLatLng.longitude,
        );
      }

      final weather = await WeatherService.fetchWeather(
        latitude: _currentLatLng.latitude,
        longitude: _currentLatLng.longitude,
        forceRefresh: forceRefresh,
      );

      if (!mounted) return;
      setState(() {
        _weather = weather;
        _usingFallbackLocation = usedFallback;
        _loadingWeather = false;
      });
    } catch (e) {
      debugPrint('Home load failed: $e');
      if (!mounted) return;
      setState(() {
        _weather = null;
        _usingFallbackLocation = true;
        _locationLabel = 'Location unavailable';
        _loadingWeather = false;
      });
    }
  }

  void _openMapExplorer() {
    context.push(
      '/map-explorer',
      extra: {
        'initialLocation': _currentLatLng,
        'enableMaps': widget.enableMaps,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _loadLocationAndWeather(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          108,
        ),
        children: [
          if (widget.startupWarning != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: ShadAlert(
                title: 'Local Mode Active',
                description: widget.startupWarning,
                variant: ShadVariant.warning,
              ),
            ),
          WelcomeHeaderCard(
            repository: widget.repository,
            onTapProfile: widget.onGoToAccount,
          ),
          const SizedBox(height: AppSpacing.md),
          VehicleStatusCard(
            repository: widget.repository,
            onGoToGarage: widget.onGoToGarage,
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final weatherCard = WeatherSummaryCard(
                locationLabel: _locationLabel,
                weather: _weather,
                loading: _loadingWeather,
                usingFallbackLocation: _usingFallbackLocation,
                onTap: () => context.push(
                  '/weather',
                  extra: {
                    'latitude': _currentLatLng.latitude,
                    'longitude': _currentLatLng.longitude,
                    'usingFallbackLocation': _usingFallbackLocation,
                  },
                ),
                onRetry: () => _loadLocationAndWeather(forceRefresh: true),
              );

              final favoriteCard = FavoriteStationCard(
                repository: widget.repository,
                onGoToStations: widget.onGoToStations,
              );

              if (constraints.maxWidth < 360) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    weatherCard,
                    const SizedBox(height: AppSpacing.md),
                    favoriteCard,
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: weatherCard),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: favoriteCard),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          MapExplorerCard(
            repository: widget.repository,
            currentLatLng: _currentLatLng,
            locationLabel: _locationLabel,
            enableMaps: widget.enableMaps,
            onOpenMapExplorer: _openMapExplorer,
            onGoToStations: widget.onGoToStations,
            onRefreshLocation: () => _loadLocationAndWeather(forceRefresh: true),
            onMapCreated: (c) => _mapController = c,
            onZoomIn: () => _zoomMap(1),
            onZoomOut: () => _zoomMap(-1),
          ),
          const SizedBox(height: AppSpacing.md),
          QuickActionsRow(
            onPlanTrip: widget.onGoToPlanner,
            onFindCharger: widget.onGoToStations,
            onChargingHistory: () => context.push('/booking-history'),
            onVehicleDetails: widget.onGoToGarage,
          ),
          const SizedBox(height: AppSpacing.md),
          RecentChargingCard(
            repository: widget.repository,
            onGoToStations: widget.onGoToStations,
          ),
        ],
      ),
    );
  }
}
