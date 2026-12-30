import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/location_service.dart';
import '../../models/station_model.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/shad_feedback.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.repository,
    required this.initialLocation,
    required this.enableMaps,
  });

  final AppRepository repository;
  final LatLng initialLocation;
  final bool enableMaps;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _anim300 = Duration(milliseconds: 300);
  static const ClusterManagerId _stationClusterManagerId = ClusterManagerId(
    'ev-station-clusters',
  );

  final bool _useClusterManagers = !kIsWeb;
  GoogleMapController? _controller;
  ClusterManager? _stationClusterManager;
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<Position>? _locationSubscription;
  StreamSubscription<List<StationModel>>? _stationSubscription;
  LatLng? _currentPosition;
  Marker? _searchMarker;
  String? _searchedAddress;
  bool _isSearching = false;
  List<StationModel> _stations = const [];
  Set<Marker> _stationMarkers = <Marker>{};
  StationModel? _selectedStation;
  bool _isNavigating = false;
  bool _isLoadingRoute = false;
  bool _isRouteRequestActive = false;
  String? _routeError;
  Set<Polyline> _navigationPolylines = <Polyline>{};
  RouteInfo? _routeInfo;

  static const String _darkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#050706"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#050706"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#A3AEA7"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#101713"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#1B2921"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#081410"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]}
]
''';

  @override
  void initState() {
    super.initState();
    _currentPosition = widget.initialLocation;
    if (_useClusterManagers) {
      _stationClusterManager = ClusterManager(
        clusterManagerId: _stationClusterManagerId,
        onClusterTap: (cluster) async {
          final controller = _controller;
          if (controller == null) {
            return;
          }

          await controller.animateCamera(
            CameraUpdate.newLatLngBounds(cluster.bounds, 80),
          );
        },
      );
    }
    _trackLiveLocation();
    _watchStations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _locationSubscription?.cancel();
    _stationSubscription?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _searchAndMove(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty || _isSearching) return;

    setState(() => _isSearching = true);

    // First, try to find a matching station by name or address
    final lowerQuery = query.toLowerCase();
    StationModel? matchingStation;
    for (final station in _stations) {
      if (station.name.toLowerCase().contains(lowerQuery) ||
          station.address.toLowerCase().contains(lowerQuery)) {
        matchingStation = station;
        break;
      }
    }

    if (matchingStation != null) {
      if (!mounted) return;
      setState(() {
        _selectedStation = matchingStation;
        _searchController.text = matchingStation!.name;
        _searchedAddress = null;
        _searchMarker = null;
        _isSearching = false;
      });
      await _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(matchingStation.latitude, matchingStation.longitude),
          15,
        ),
      );
      return;
    }

    final geocoded = await LocationService.geocodeAddress(query);

    if (!mounted) return;

    if (geocoded == null) {
      setState(() => _isSearching = false);
      ShadToast.show(
        context,
        title: 'Location not found. Try another query.',
        variant: ShadVariant.warning,
      );
      return;
    }

    final label = geocoded.formattedAddress;

    final target = LatLng(geocoded.latitude, geocoded.longitude);
    _searchController.text = query;

    if (!mounted) return;
    setState(() {
      _currentPosition = target;
      _searchedAddress = label;
      _searchMarker = Marker(
        markerId: const MarkerId('searched-location'),
        position: target,
        infoWindow: InfoWindow(title: 'Selected location', snippet: label),
      );
      _isSearching = false;
    });

    await _controller?.animateCamera(CameraUpdate.newLatLngZoom(target, 15));
  }

  Future<void> _trackLiveLocation() async {
    final current = await LocationService.getCurrentLocation();
    if (current != null && mounted) {
      setState(() {
        _currentPosition = LatLng(current.latitude, current.longitude);
      });
    }

    final permission = await Geolocator.checkPermission();
    if (!mounted ||
        permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    await _locationSubscription?.cancel();
    _locationSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 20,
          ),
        ).listen((position) {
          if (!mounted) return;
          setState(() {
            _currentPosition = LatLng(position.latitude, position.longitude);
          });
        }, onError: (_) {});
  }

  void _watchStations() {
    _stationSubscription?.cancel();
    _stationSubscription = widget.repository.watchStations().listen((stations) {
      _stations = stations;
      final markers = stations.map(_buildStationMarker).toSet();

      if (!mounted) return;
      setState(() => _stationMarkers = markers);
    }, onError: (_) {});
  }

  Marker _buildStationMarker(StationModel station) {
    final markerColor = station.isAvailable
        ? BitmapDescriptor.hueGreen
        : BitmapDescriptor.hueRed;

    return Marker(
      markerId: MarkerId(station.id),
      position: LatLng(station.latitude, station.longitude),
      infoWindow: InfoWindow(
        title: station.name,
        snippet: station.availabilityLabel,
      ),
      onTap: () {
        setState(() => _selectedStation = station);
        _controller?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(station.latitude, station.longitude),
            15,
          ),
        );
      },
      icon: BitmapDescriptor.defaultMarkerWithHue(markerColor),
      clusterManagerId: _useClusterManagers ? _stationClusterManagerId : null,
    );
  }

  StationModel? get _highlightStation {
    // If user tapped a marker, show that station
    if (_selectedStation != null) {
      return _selectedStation;
    }

    if (_stations.isEmpty) {
      return null;
    }

    final current = _currentPosition;

    if (current == null) {
      return _stations.first;
    }

    StationModel nearest = _stations.first;
    var nearestDistance = Geolocator.distanceBetween(
      current.latitude,
      current.longitude,
      nearest.latitude,
      nearest.longitude,
    );

    for (final station in _stations.skip(1)) {
      final distance = Geolocator.distanceBetween(
        current.latitude,
        current.longitude,
        station.latitude,
        station.longitude,
      );
      if (distance < nearestDistance) {
        nearest = station;
        nearestDistance = distance;
      }
    }

    return nearest;
  }

  Future<void> _centerOnCurrentLocation() async {
    final location = _currentPosition ?? widget.initialLocation;
    await _controller?.animateCamera(CameraUpdate.newLatLngZoom(location, 15));
  }

  void _navigateToStationDetails(StationModel station) {
    context.push('/stations/${station.id}?tab=0');
  }

  void _startNavigation() {
    final station = _selectedStation;
    final current = _currentPosition;
    if (station == null || current == null) return;

    setState(() {
      _isRouteRequestActive = true;
      _isLoadingRoute = true;
      _routeError = null;
    });

    LocationService.getDirections(
      startLatitude: current.latitude,
      startLongitude: current.longitude,
      endLatitude: station.latitude,
      endLongitude: station.longitude,
      apiKey: AppConfig.mapsApiKey,
    ).then((result) {
      if (!mounted || !_isRouteRequestActive) return;

      if (result != null) {
        final polyline = Polyline(
          polylineId: const PolylineId('navigation-route'),
          points: result.points,
          color: AppColors.primary,
          width: 5,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        );

        setState(() {
          _isRouteRequestActive = false;
          _isNavigating = true;
          _isLoadingRoute = false;
          _routeInfo = result.route;
          _navigationPolylines = {polyline};
        });

        // Fit camera to show entire route
        if (result.points.isNotEmpty) {
          _controller?.animateCamera(
            CameraUpdate.newLatLngBounds(
              _boundsFromLatLngList(result.points),
              50, // padding
            ),
          );
        }
      } else {
        setState(() {
          _isLoadingRoute = false;
          _routeError = 'Could not fetch route. Using straight-line estimate.';
        });
        // Fallback: use straight-line polyline as before
        _useFallbackRoute(current, station);
      }
    });
  }

  void _useFallbackRoute(LatLng current, StationModel station) {
    final route = LocationService.calculateRoute(
      startLatitude: current.latitude,
      startLongitude: current.longitude,
      endLatitude: station.latitude,
      endLongitude: station.longitude,
    );

    final polyline = Polyline(
      polylineId: const PolylineId('navigation-route'),
      points: [current, LatLng(station.latitude, station.longitude)],
      color: AppColors.primary,
      width: 4,
    );

    setState(() {
      _isRouteRequestActive = false;
      _isNavigating = true;
      _isLoadingRoute = false;
      _routeInfo = route;
      _navigationPolylines = {polyline};
    });

    _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(station.latitude, station.longitude),
        14,
      ),
    );
  }

  /// Helper to calculate bounds from a list of LatLng points
  static LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    double? x0, x1, y0, y1;
    for (final latLng in list) {
      if (x0 == null || latLng.latitude < x0) {
        x0 = latLng.latitude;
      }
      if (x1 == null || latLng.latitude > x1) {
        x1 = latLng.latitude;
      }
      if (y0 == null || latLng.longitude < y0) {
        y0 = latLng.longitude;
      }
      if (y1 == null || latLng.longitude > y1) {
        y1 = latLng.longitude;
      }
    }
    return LatLngBounds(
      southwest: LatLng(x0!, y0!),
      northeast: LatLng(x1!, y1!),
    );
  }

  void _cancelNavigation() {
    setState(() {
      _isRouteRequestActive = false;
      _isNavigating = false;
      _isLoadingRoute = false;
      _routeError = null;
      _routeInfo = null;
      _navigationPolylines.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final location = _currentPosition ?? widget.initialLocation;
    final myMarker = Marker(
      markerId: const MarkerId('live-user'),
      position: location,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      infoWindow: const InfoWindow(title: 'My live location'),
    );
    final station = _highlightStation;

    return Scaffold(
      backgroundColor: AppColors.backgroundTop,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: AnimatedContainer(
                      duration: _anim300,
                      curve: Curves.easeOutCubic,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.24),
                            blurRadius: 15,
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _searchAndMove,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search location',
                          hintStyle: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            size: 20,
                            color: AppColors.accent,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                            horizontal: 12,
                          ),
                          suffixIcon: IconButton(
                            tooltip: 'Search',
                            onPressed: _isSearching
                                ? null
                                : () => _searchAndMove(_searchController.text),
                            icon: _isSearching
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.cardBackgroundElevated.withValues(
                        alpha: 0.7,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.55),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.26),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed: _centerOnCurrentLocation,
                      iconSize: 20,
                      icon: const Icon(Icons.tune, color: AppColors.primary),
                      tooltip: 'Filters',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Stack(
                  children: [
                    AnimatedContainer(
                      duration: _anim300,
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.35),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x99000000),
                            blurRadius: 36,
                            offset: Offset(0, 14),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: widget.enableMaps
                            ? RepaintBoundary(
                                child: GoogleMap(
                                  initialCameraPosition: CameraPosition(
                                    target: location,
                                    zoom: 13.5,
                                  ),
                                  myLocationEnabled: true,
                                  myLocationButtonEnabled: false,
                                  zoomControlsEnabled: false,
                                  markers: {
                                    ..._stationMarkers,
                                    myMarker,
                                    ...?(_searchMarker == null
                                        ? null
                                        : {_searchMarker!}),
                                  },
                                  polylines: _navigationPolylines.isEmpty
                                      ? <Polyline>{}
                                      : _navigationPolylines,
                                  clusterManagers:
                                      _useClusterManagers &&
                                          _stationClusterManager != null
                                      ? {_stationClusterManager!}
                                      : <ClusterManager>{},
                                  style: _darkMapStyle,
                                  onMapCreated: (c) {
                                    _controller = c;
                                  },
                                ),
                              )
                            : Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.cardBackground,
                                      AppColors.backgroundTop,
                                    ],
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    DataAvailabilityBadge(
                                      state: DataAvailabilityState.offline,
                                      detail:
                                          'Map tiles disabled or unavailable on this platform',
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Map preview unavailable on this platform',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: Column(
                        children: [
                          _GlowCircleButton(
                            heroTag: 'map-locate',
                            icon: Icons.my_location,
                            color: AppColors.accent,
                            shadowColor: AppColors.accent.withValues(
                              alpha: 0.6,
                            ),
                            onTap: _centerOnCurrentLocation,
                          ),
                          const SizedBox(height: 10),
                          _GlowCircleButton(
                            heroTag: 'map-qr',
                            icon: Icons.qr_code_scanner,
                            color: AppColors.primary,
                            shadowColor: AppColors.accent.withValues(
                              alpha: 0.8,
                            ),
                            onTap: () => context.push('/scan'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: station == null
                    ? null
                    : () => _navigateToStationDetails(station),

                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: _anim300,
                  curve: Curves.easeOutCubic,
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackgroundElevated.withValues(
                      alpha: 0.8,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x80000000),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: station == null
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            'Station Details\nNo nearby favorite stations yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    station.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (_isLoadingRoute)
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                else if (_isNavigating)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      color: AppColors.warning,
                                      size: 20,
                                    ),
                                    onPressed: _cancelNavigation,
                                    tooltip: 'Cancel navigation',
                                  )
                                else
                                  IconButton(
                                    icon: const Icon(
                                      Icons.navigation,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    onPressed: _startNavigation,
                                    tooltip: 'Start navigation',
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              station.address,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (_isNavigating) ...[
                              const SizedBox(height: 6),
                              DataAvailabilityBadge(
                                state: _routeError != null
                                    ? DataAvailabilityState.estimated
                                    : DataAvailabilityState.live,
                                detail: _routeError ??
                                    'Route from Google Directions API',
                              ),
                            ],
                            if (_routeError != null && _isNavigating) ...[
                              const SizedBox(height: 6),
                              Text(
                                _routeError!,
                                style: const TextStyle(
                                  color: AppColors.warning,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 15,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${station.distanceKm.toStringAsFixed(1)} miles away',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (_routeInfo != null) ...[
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.2,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.directions_car,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _routeInfo!.durationLabel,
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (_searchedAddress != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Selected: $_searchedAddress',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            if (station.hasAvailability) ...[
                              const SizedBox(height: 6),
                              Text(
                                station.availabilityLabel,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: const [
                                _InfoChip(
                                  icon: Icons.event_available,
                                  label: 'Live availability',
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 8),
                                _InfoChip(
                                  icon: Icons.flash_on,
                                  label: '150 kW fast',
                                  color: AppColors.accent,
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowCircleButton extends StatelessWidget {
  const _GlowCircleButton({
    required this.heroTag,
    required this.icon,
    required this.color,
    required this.shadowColor,
    required this.onTap,
  });

  final String heroTag;
  final IconData icon;
  final Color color;
  final Color shadowColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: heroTag,
      backgroundColor: color,
      elevation: 0,
      onPressed: onTap,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: shadowColor, blurRadius: 18, spreadRadius: 1),
          ],
        ),
        child: Icon(icon, color: AppColors.backgroundTop),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.cardBackground.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
