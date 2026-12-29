import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/services/weather_service.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/map_availability.dart';
import '../../models/station_model.dart';
import '../../models/vehicle_model.dart';
import '../../models/weather_snapshot.dart';
import '../garage/garage_screen.dart';
import '../station/station_list_screen.dart';
import '../planner/trip_planner_screen.dart';
import '../profile/profile_screen.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    this.startupWarning,
    required this.enableMaps,
    this.initialTab = 0,
    this.child,
  });

  final AppRepository repository;
  final String? startupWarning;
  final bool enableMaps;
  final int initialTab;
  final Widget? child;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late int _currentIndex;

  final List<String> _tabPaths = [
    '/home',
    '/stations',
    '/planner',
    '/garage',
    '/account',
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, 4);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncIndexFromRoute();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncIndexFromRoute() {
    final location = GoRouterState.of(context).uri.toString();
    int matchedIndex = _tabPaths.indexWhere(location.startsWith);
    if (matchedIndex < 0) matchedIndex = 0;
    if (matchedIndex != _currentIndex) {
      setState(() => _currentIndex = matchedIndex);
    }
  }

  void _onTabSelected(int index) {
    if (index != _currentIndex) {
      context.go(_tabPaths[index]);
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardScreen(
        repository: widget.repository,
        startupWarning: widget.startupWarning,
        enableMaps: widget.enableMaps,
        onGoToGarage: () => _onTabSelected(3),
        onGoToAccount: () => _onTabSelected(4),
      ),
      StationListScreen(repository: widget.repository, embedded: true),
      TripPlannerScreen(repository: widget.repository),
      GarageScreen(repository: widget.repository),
      ProfileScreen(repository: widget.repository),
    ];

    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 768;
    final extendRail = width >= 1024;

    const destinations = [
      (
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: 'Home',
      ),
      (
        icon: Icons.ev_station_outlined,
        selectedIcon: Icons.ev_station_rounded,
        label: 'Stations',
      ),
      (
        icon: Icons.alt_route_outlined,
        selectedIcon: Icons.alt_route_rounded,
        label: 'Planner',
      ),
      (
        icon: Icons.directions_car_outlined,
        selectedIcon: Icons.directions_car_rounded,
        label: 'Garage',
      ),
      (
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: 'Profile',
      ),
    ];

    final bodyContent = SafeArea(
      child: ResponsiveContentContainer(
        child: IndexedStack(index: _currentIndex, children: pages),
      ),
    );

    if (useRail) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: _onTabSelected,
              extended: extendRail,
              labelType: extendRail
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      color: theme.colorScheme.primary,
                      size: 28,
                    ),
                    if (extendRail) ...[
                      const SizedBox(width: 8),
                      Text('NexVolt', style: theme.textTheme.titleLarge),
                    ],
                  ],
                ),
              ),
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: theme.dividerColor),
            Expanded(child: bodyContent),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: bodyContent,
      bottomNavigationBar: GlassBottomNavigation(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTabSelected,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _DashboardScreen extends StatefulWidget {
  const _DashboardScreen({
    required this.repository,
    required this.onGoToGarage,
    required this.onGoToAccount,
    this.startupWarning,
    required this.enableMaps,
  });

  final AppRepository repository;
  final VoidCallback onGoToGarage;
  final VoidCallback onGoToAccount;
  final String? startupWarning;
  final bool enableMaps;

  @override
  State<_DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<_DashboardScreen> {
  WeatherSnapshot? _weather;
  String _locationLabel = 'Detecting location';
  LatLng _currentLatLng = const LatLng(
    AppConfig.fallbackLatitude,
    AppConfig.fallbackLongitude,
  );
  bool _loadingWeather = true;

  String _resolveWelcomeName(Map<String, dynamic> profile) {
    final first = (profile['firstName'] as String?)?.trim();
    final last = (profile['lastName'] as String?)?.trim();
    final combined = [first, last]
        .whereType<String>()
        .where((v) => v.isNotEmpty && v.toLowerCase() != 'null')
        .join(' ')
        .trim();
    if (combined.isNotEmpty) return combined;

    final direct = (profile['name'] as String?)?.trim();
    if (direct != null && direct.isNotEmpty && direct.toLowerCase() != 'null') {
      return direct;
    }

    final displayName = (profile['displayName'] as String?)?.trim();
    if (displayName != null &&
        displayName.isNotEmpty &&
        displayName.toLowerCase() != 'null') {
      return displayName;
    }

    final authUser = LocalAuthService.currentUser;
    final authName = authUser?.displayName?.trim();
    if (authName != null &&
        authName.isNotEmpty &&
        authName.toLowerCase() != 'null') {
      return authName;
    }

    final email = (profile['email'] as String?)?.trim() ?? authUser?.email?.trim();
    if (email != null && email.contains('@')) {
      final localPart = email.split('@').first.trim();
      if (localPart.isNotEmpty && localPart.toLowerCase() != 'null') {
        return localPart;
      }
    }

    final phone = (profile['phone'] as String?)?.trim();
    if (phone != null && phone.isNotEmpty && phone.toLowerCase() != 'null') {
      return phone;
    }

    return 'Driver';
  }

  @override
  void initState() {
    super.initState();
    _loadLocationAndWeather();
  }

  Future<void> _loadLocationAndWeather({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() => _loadingWeather = true);

    try {
      final location = await LocationService.getCurrentLocation();
      if (location != null) {
        _currentLatLng = LatLng(location.latitude, location.longitude);
        _locationLabel = await LocationService.readableName(
          location.latitude,
          location.longitude,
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
        _loadingWeather = false;
      });
    } catch (e) {
      debugPrint('Home load failed: $e');
      if (!mounted) return;
      setState(() {
        _weather = null;
        _locationLabel = 'Location unavailable';
        _loadingWeather = false;
      });
    }
  }

  Color _batteryColor(int value) {
    if (value < 20) return AppColors.batteryLow;
    if (value <= 50) return AppColors.batteryMedium;
    return AppColors.batteryHigh;
  }

  String _vehicleImageAsset(VehicleModel vehicle) {
    final modelLower = vehicle.model.toLowerCase();
    final plateLower = vehicle.plate.toLowerCase();
    if (plateLower.contains('bike') ||
        modelLower.contains('ather') ||
        modelLower.contains('ola') ||
        modelLower.contains('iqube')) {
      return 'assets/vehicles/ev_scooter.jpg';
    }
    if (modelLower.contains('atto') ||
        modelLower.contains('zs') ||
        modelLower.contains('nexon')) {
      return 'assets/vehicles/ev_suv.jpg';
    }
    if (modelLower.contains('leaf') || modelLower.contains('kona')) {
      return 'assets/vehicles/ev_hatchback.jpg';
    }
    return 'assets/vehicles/ev_sedan.jpg';
  }

  @override
  Widget build(BuildContext context) {
    void openMapExplorer() {
      context.push(
        '/map-explorer',
        extra: {
          'initialLocation': _currentLatLng,
          'enableMaps': widget.enableMaps,
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadLocationAndWeather(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        children: [
          if (widget.startupWarning != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ShadAlert(
                title: 'Local Mode Active',
                description: widget.startupWarning,
                variant: ShadVariant.warning,
              ),
            ),
          StreamBuilder<Map<String, dynamic>>(
            stream: widget.repository.watchProfile(),
            builder: (context, snapshot) {
              final profile = snapshot.data ?? const <String, dynamic>{};
              final name = _resolveWelcomeName(profile);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onGoToAccount,
                child: GlassCard(
                  glow: true,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withValues(alpha: 0.14),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.65),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome back,',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              name,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                      GlowIconButton(
                        icon: Icons.notifications_none_rounded,
                        tooltip: 'Notifications',
                        onPressed: () {
                          GlassBottomSheet.show(
                            context: context,
                            builder: (_) => const Padding(
                              padding: EdgeInsets.all(AppSpacing.xl),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Notifications',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.white,
                                    ),
                                  ),
                                  SizedBox(height: AppSpacing.md),
                                  EmptyState(
                                    icon: Icons.notifications_off_outlined,
                                    title: 'All caught up',
                                    subtitle:
                                        'Charging alerts and booking updates will appear here.',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: widget.onGoToGarage,
            child: _CardBox(
              borderColor: AppColors.primary.withValues(alpha: 0.5),
              glowColor: AppColors.primary.withValues(alpha: 0.2),
              child: StreamBuilder<List<VehicleModel>>(
                stream: widget.repository.watchVehicles(),
                builder: (context, snapshot) {
                  final vehicle = snapshot.data?.isNotEmpty == true
                      ? snapshot.data!.first
                      : const VehicleModel(
                          model: 'No Vehicle',
                          plate: 'Not set',
                          batteryPercent: 0,
                        );
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    vehicle.model,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (snapshot.data?.isNotEmpty == true) ...[
                                  const SizedBox(width: 8),
                                  const ShadVerifiedBadge(label: 'Verified'),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              vehicle.plate,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (vehicle.batteryVoltage.isNotEmpty ||
                                vehicle.connectorType.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                [
                                  if (vehicle.batteryVoltage.isNotEmpty)
                                    vehicle.batteryVoltage,
                                  if (vehicle.connectorType.isNotEmpty)
                                    vehicle.connectorType,
                                ].join(' • '),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            if (vehicle.batteryPercent > 0) ...[
                              Text(
                                'Battery: ${vehicle.batteryPercent}%',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: (vehicle.batteryPercent / 100).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                  minHeight: 9,
                                  backgroundColor:
                                      AppColors.cardBackgroundElevated,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _batteryColor(vehicle.batteryPercent),
                                  ),
                                ),
                              ),
                            ] else
                              Text(
                                snapshot.data?.isNotEmpty == true
                                    ? 'Ready to charge'
                                    : 'Tap to add your EV',
                                style: const TextStyle(
                                  color: Color(0xFF00E58A),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 108,
                        height: 76,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        child: snapshot.data?.isNotEmpty == true
                            ? Image.asset(
                                _vehicleImageAsset(vehicle),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.electric_car,
                                  size: 34,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Icon(
                                Icons.electric_car,
                                size: 34,
                                color: AppColors.primary,
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => context.push(
                    '/weather',
                    extra: {
                      'latitude': _currentLatLng.latitude,
                      'longitude': _currentLatLng.longitude,
                    },
                  ),
                  child: _CardBox(
                    backgroundColor: const Color(0xFF101713),
                    borderColor: const Color(0xFF00E58A).withValues(alpha: 0.28),
                    glowColor: const Color(0xFF00E58A).withValues(alpha: 0.12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 18,
                              color: Color(0xFF00E58A),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _locationLabel.split(',').first.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF929D96),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_loadingWeather)
                          const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF00E58A),
                            ),
                          )
                        else
                          Text(
                            _weather == null
                                ? 'Weather unavailable'
                                : '${((_weather!.temperature - 32) * 5 / 9).toStringAsFixed(1)} °C',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: _weather == null
                                      ? AppColors.white
                                      : const Color(0xFF00E58A),
                                ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          _weather?.summary ?? 'Tap to retry forecast',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF929D96),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => context.push('/favorites'),
                  child: _CardBox(
                    backgroundColor: AppColors.cardBackgroundElevated,
                    child: StreamBuilder<List<StationModel>>(
                      stream: widget.repository.watchFavoriteStations(),
                      builder: (context, snapshot) {
                        final station = snapshot.data?.isNotEmpty == true
                            ? snapshot.data!.first
                            : null;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                  color: AppColors.star,
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Favorite Station',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              station?.name ?? 'Not selected',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              station?.address ?? 'Tap to manage',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.17),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Text(
                                '${station?.distanceKm.toStringAsFixed(1) ?? '0.0'} miles',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _CardBox(
            borderColor: AppColors.accent.withValues(alpha: 0.45),
            glowColor: AppColors.accent.withValues(alpha: 0.25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Map Explorer',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: openMapExplorer,
                      icon: const Icon(Icons.fullscreen),
                      label: const Text('Maximize'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: openMapExplorer,
                  child: SizedBox(
                    height: 220,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: StreamBuilder<List<StationModel>>(
                              stream: widget.repository.watchStations(),
                              builder: (context, stationSnap) {
                                final stations =
                                    stationSnap.data ?? const <StationModel>[];
                                if (widget.enableMaps &&
                                    MapAvailability.isSupported) {
                                  final markers = <Marker>{
                                    Marker(
                                      markerId: const MarkerId('preview-me'),
                                      position: _currentLatLng,
                                      infoWindow: const InfoWindow(
                                        title: 'You are here',
                                      ),
                                    ),
                                    ...stations.map(
                                      (s) => Marker(
                                        markerId: MarkerId('st-${s.id}'),
                                        position: LatLng(
                                          s.latitude,
                                          s.longitude,
                                        ),
                                        infoWindow: InfoWindow(
                                          title: s.name,
                                          snippet:
                                              '${s.availableSlots}/${s.totalSlots} ports',
                                        ),
                                      ),
                                    ),
                                  };
                                  return GoogleMap(
                                    initialCameraPosition: CameraPosition(
                                      target: _currentLatLng,
                                      zoom: 13,
                                    ),
                                    myLocationButtonEnabled: false,
                                    zoomControlsEnabled: false,
                                    markers: markers,
                                  );
                                }
                                return _OfflineMapPlaceholder(
                                  locationLabel: _locationLabel,
                                  stationCount: stations.length,
                                  onOpenExplorer: openMapExplorer,
                                );
                              },
                            ),
                          ),
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: Column(
                              children: [
                                FloatingActionButton.small(
                                  heroTag: 'map-open',
                                  backgroundColor: AppColors.primary,
                                  onPressed: openMapExplorer,
                                  child: const Icon(Icons.open_in_full),
                                ),
                                const SizedBox(height: 8),
                                FloatingActionButton.small(
                                  heroTag: 'map-refresh',
                                  backgroundColor: AppColors.accent,
                                  onPressed: _loadLocationAndWeather,
                                  child: const Icon(Icons.my_location),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.glowColor,
  });

  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isLight
            ? theme.cardColor
            : (backgroundColor ?? AppColors.cardBackground),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLight
              ? theme.dividerColor
              : (borderColor ?? AppColors.cardBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: isLight
                ? const Color(0x0F0F172A)
                : (glowColor ?? const Color(0x4D000000)),
            blurRadius: isLight ? 12 : 24,
            offset: Offset(0, isLight ? 4 : 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _OfflineMapPlaceholder extends StatelessWidget {
  const _OfflineMapPlaceholder({
    required this.locationLabel,
    required this.stationCount,
    required this.onOpenExplorer,
  });

  final String locationLabel;
  final int stationCount;
  final VoidCallback onOpenExplorer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF080D0A),
        gradient: RadialGradient(
          center: Alignment(0.25, -0.2),
          radius: 0.95,
          colors: [
            Color(0xFF122319),
            Color(0xFF080D0A),
          ],
        ),
      ),
      child: Stack(
        children: [
          CustomPaint(
            painter: _RadarGridPainter(),
            size: Size.infinite,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101713).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF00E58A).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.ev_station_rounded,
                        size: 14,
                        color: Color(0xFF00E58A),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        stationCount > 0
                            ? '$stationCount nearby stations'
                            : locationLabel.split(',').first.trim(),
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap to open station explorer',
                  style: TextStyle(
                    color: const Color(0xFF929D96).withValues(alpha: 0.95),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF00E58A).withValues(alpha: 0.07)
      ..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final center = Offset(size.width * 0.52, size.height * 0.42);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF00E58A).withValues(alpha: 0.14)
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, 34, ringPaint);
    canvas.drawCircle(center, 68, ringPaint);
    canvas.drawCircle(
      center,
      5,
      Paint()..color = const Color(0xFF00E58A),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
