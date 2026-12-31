import 'dart:ui';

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
import '../../models/charging_session_model.dart';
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
        onGoToStations: () => _onTabSelected(1),
        onGoToPlanner: () => _onTabSelected(2),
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

    final isDark = theme.brightness == Brightness.dark;
    final bodyContent = DecoratedBox(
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
      child: SafeArea(
        child: ResponsiveContentContainer(
          child: IndexedStack(index: _currentIndex, children: pages),
        ),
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
      extendBody: true,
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
  GoogleMapController? _mapController;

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

  IconData _weatherIcon(String? summary) {
    final s = (summary ?? '').toLowerCase();
    if (s.contains('rain') || s.contains('drizzle') || s.contains('shower')) {
      return Icons.water_drop_outlined;
    }
    if (s.contains('thunder') || s.contains('storm')) {
      return Icons.thunderstorm_outlined;
    }
    if (s.contains('cloud') || s.contains('overcast') || s.contains('fog')) {
      return Icons.cloud_outlined;
    }
    return Icons.wb_sunny_outlined;
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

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

  Color _batteryColor(int value, ColorScheme scheme) {
    if (value < 20) return AppColors.batteryLow;
    if (value <= 50) return AppColors.batteryMedium;
    return scheme.primary;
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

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
          StreamBuilder<Map<String, dynamic>>(
            stream: widget.repository.watchProfile(),
            builder: (context, snapshot) {
              final profile = snapshot.data ?? const <String, dynamic>{};
              final name = _resolveWelcomeName(profile);
              return _InteractiveCockpitCard(
                semanticsLabel: 'Profile for $name. Tap to open Profile',
                onTap: widget.onGoToAccount,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary.withValues(alpha: 0.12),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.45),
                          width: 1.2,
                        ),
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back,',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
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
                          builder: (sheetCtx) => Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notifications',
                                  style: Theme.of(
                                    sheetCtx,
                                  ).textTheme.titleLarge,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                const EmptyState(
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
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<VehicleModel>>(
            stream: widget.repository.watchVehicles(),
            builder: (context, snapshot) {
              final hasVehicle = snapshot.data?.isNotEmpty == true;
              final vehicle = hasVehicle
                  ? snapshot.data!.first
                  : const VehicleModel(
                      model: 'No Vehicle',
                      plate: 'Not set',
                      batteryPercent: 0,
                    );
              final estimatedRangeKm = (vehicle.batteryPercent * 4.0).round();
              return _InteractiveCockpitCard(
                semanticsLabel: hasVehicle
                    ? 'Vehicle status: ${vehicle.model}. Tap to view details'
                    : 'No vehicle added. Tap to add your EV',
                onTap: hasVehicle
                    ? () => context.push('/vehicles/${vehicle.id}')
                    : widget.onGoToGarage,
                radius: AppRadius.xl,
                padding: const EdgeInsets.all(AppSpacing.lg),
                borderColor: AppColors.primary.withValues(alpha: 0.45),
                boxShadow: AppShadows.emeraldGlow,
                child: Row(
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
                              if (hasVehicle) ...[
                                const SizedBox(width: AppSpacing.xs + 2),
                                const ShadVerifiedBadge(label: 'Verified'),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasVehicle
                                        ? scheme.primary
                                        : AppColors.warning,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  hasVehicle ? 'Connected' : 'Add vehicle',
                                  style: TextStyle(
                                    color: hasVehicle
                                        ? scheme.primary
                                        : (isDark
                                              ? AppColors.warning
                                              : const Color(0xFFB45309)),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (vehicle.batteryPercent > 0) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.battery_charging_full_rounded,
                                  size: 18,
                                  color: _batteryColor(
                                    vehicle.batteryPercent,
                                    scheme,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${vehicle.batteryPercent}%',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Icon(
                                  Icons.route_outlined,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '~$estimatedRangeKm km',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      Text(
                                        'Est. Range',
                                        style: TextStyle(
                                          color: scheme.onSurfaceVariant,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: LinearProgressIndicator(
                                value: (vehicle.batteryPercent / 100).clamp(
                                  0.0,
                                  1.0,
                                ),
                                minHeight: 7,
                                backgroundColor: isDark
                                    ? AppColors.elevated
                                    : NexvoltColors.lightSurfaceMuted,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _batteryColor(vehicle.batteryPercent, scheme),
                                ),
                              ),
                            ),
                          ] else ...[
                            if (vehicle.batteryVoltage.isNotEmpty ||
                                vehicle.connectorType.isNotEmpty)
                              Text(
                                [
                                  if (vehicle.batteryVoltage.isNotEmpty)
                                    vehicle.batteryVoltage,
                                  if (vehicle.connectorType.isNotEmpty)
                                    vehicle.connectorType,
                                ].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              hasVehicle
                                  ? 'Ready to charge'
                                  : 'Tap to add your EV',
                              style: TextStyle(
                                color: scheme.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      width: 112,
                      height: 82,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.background
                            : NexvoltColors.lightSurfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.10)
                              : NexvoltColors.lightBorder,
                          width: 1,
                        ),
                      ),
                      child: hasVehicle
                          ? Image.asset(
                              _vehicleImageAsset(vehicle),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.electric_car,
                                size: 34,
                                color: scheme.primary,
                              ),
                            )
                          : Icon(
                              Icons.electric_car,
                              size: 34,
                              color: scheme.primary,
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final weatherCard = _InteractiveCockpitCard(
                semanticsLabel: _weather == null
                    ? 'Weather unavailable in $_locationLabel. Tap to view forecast'
                    : 'Weather in $_locationLabel: ${((_weather!.temperature - 32) * 5 / 9).toStringAsFixed(1)} degrees Celsius, ${_weather!.summary}. Tap to view forecast',
                onTap: () => context.push(
                  '/weather',
                  extra: {
                    'latitude': _currentLatLng.latitude,
                    'longitude': _currentLatLng.longitude,
                  },
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 16,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _locationLabel.split(',').first.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_loadingWeather)
                                SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.primary,
                                  ),
                                )
                              else
                                Text(
                                  _weather == null
                                      ? 'Unavailable'
                                      : '${((_weather!.temperature - 32) * 5 / 9).toStringAsFixed(1)} °C',
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: _weather == null
                                        ? scheme.onSurface
                                        : scheme.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                _weather?.summary ?? 'Tap for forecast',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          _weatherIcon(_weather?.summary),
                          size: 28,
                          color: scheme.primary.withValues(alpha: 0.85),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final favoriteCard = StreamBuilder<List<StationModel>>(
                stream: widget.repository.watchFavoriteStations(),
                builder: (context, snapshot) {
                  final station = snapshot.data?.isNotEmpty == true
                      ? snapshot.data!.first
                      : null;
                  return _InteractiveCockpitCard(
                    semanticsLabel: station != null
                        ? 'Favorite station: ${station.name}, ${station.distanceKm.toStringAsFixed(1)} kilometers away. Tap to manage'
                        : 'No favorite station yet. Tap to choose a station',
                    onTap: () => context.push('/favorites'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppColors.star,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Favorite Station',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          station?.name ?? 'No favorite yet',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          station?.address ??
                              'Tap to save your preferred station',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (station != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.elevated
                                  : NexvoltColors.lightSurfaceMuted,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: scheme.primary.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '${station.distanceKm.toStringAsFixed(1)} km',
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            width: double.infinity,
                            height: 34,
                            child: FilledButton.icon(
                              onPressed: widget.onGoToStations,
                              style: FilledButton.styleFrom(
                                backgroundColor: scheme.primary,
                                foregroundColor: scheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.search_rounded, size: 15),
                              label: const Text(
                                'Find a station',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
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
          _InteractiveCockpitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Map Explorer',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: openMapExplorer,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        side: BorderSide(color: theme.dividerColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      icon: const Icon(Icons.fullscreen, size: 16),
                      label: const Text(
                        'Maximize',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  button: true,
                  label: 'Open Map Explorer',
                  child: GestureDetector(
                    onTap: openMapExplorer,
                    child: SizedBox(
                      height: 210,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: StreamBuilder<List<StationModel>>(
                                stream: widget.repository.watchStations(),
                                builder: (context, stationSnap) {
                                  final stations =
                                      stationSnap.data ??
                                      const <StationModel>[];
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
                                      onMapCreated: (c) => _mapController = c,
                                      myLocationButtonEnabled: false,
                                      zoomControlsEnabled: false,
                                      markers: markers,
                                    );
                                  }
                                  return _OfflineMapPlaceholder(
                                    locationLabel: _locationLabel,
                                    stationCount: stations.length,
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              left: AppSpacing.md,
                              bottom: AppSpacing.md,
                              child: FilledButton.icon(
                                onPressed: widget.onGoToStations,
                                style: FilledButton.styleFrom(
                                  backgroundColor: scheme.primary,
                                  foregroundColor: scheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.near_me_rounded,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Explore stations ›',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: AppSpacing.md,
                              bottom: AppSpacing.md,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget.enableMaps &&
                                      MapAvailability.isSupported) ...[
                                    _MapMiniButton(
                                      icon: Icons.add,
                                      tooltip: 'Zoom in',
                                      onPressed: () => _zoomMap(1),
                                    ),
                                    const SizedBox(height: 6),
                                    _MapMiniButton(
                                      icon: Icons.remove,
                                      tooltip: 'Zoom out',
                                      onPressed: () => _zoomMap(-1),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  FloatingActionButton.small(
                                    heroTag: 'map-refresh',
                                    tooltip: 'Refresh current location',
                                    backgroundColor: scheme.primary,
                                    foregroundColor: scheme.onPrimary,
                                    onPressed: () => _loadLocationAndWeather(
                                      forceRefresh: true,
                                    ),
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
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _QuickActionsRow(
            onPlanTrip: widget.onGoToPlanner,
            onFindCharger: widget.onGoToStations,
            onChargingHistory: () => context.push('/booking-history'),
            onVehicleDetails: widget.onGoToGarage,
          ),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<ChargingSessionModel>>(
            stream: widget.repository.watchChargingActivity(),
            builder: (context, snapshot) {
              final sessions = snapshot.data ?? const <ChargingSessionModel>[];
              final latest = sessions.isNotEmpty ? sessions.first : null;
              final estCostLkr =
                  latest != null ? (latest.energyKwh * 65).round() : 0;

              return _InteractiveCockpitCard(
                semanticsLabel: latest != null
                    ? 'Recent charging at ${latest.stationName}, ${latest.energyKwh.toStringAsFixed(1)} kWh. Tap for history'
                    : 'No recent charging sessions. Tap to find a station',
                onTap: latest != null
                    ? () => context.push('/booking-history')
                    : widget.onGoToStations,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary.withValues(alpha: 0.14),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.bolt_rounded,
                        color: scheme.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recent Charging',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (latest != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: Text(
                                'Completed · ${_relativeTime(latest.timestamp)}',
                                style: TextStyle(
                                  color: scheme.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          else
                            Text(
                              'No recent sessions',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (latest != null) ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${latest.energyKwh.toStringAsFixed(1)} kWh',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            'LKR $estCostLkr',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 6),
                    ],
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InteractiveCockpitCard extends StatefulWidget {
  const _InteractiveCockpitCard({
    required this.child,
    this.onTap,
    this.semanticsLabel,
    this.padding = const EdgeInsets.all(AppSpacing.md + 2),
    this.radius = AppRadius.lg,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  State<_InteractiveCockpitCard> createState() =>
      _InteractiveCockpitCardState();
}

class _InteractiveCockpitCardState extends State<_InteractiveCockpitCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(widget.radius);

    Widget surface = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: isLight
                ? Colors.white.withValues(alpha: 0.72)
                : AppColors.surface.withValues(alpha: 0.78),
            borderRadius: borderRadius,
            border: Border.all(
              color: isLight
                  ? Colors.white.withValues(alpha: 0.90)
                  : (widget.borderColor ?? AppColors.border),
            ),
            boxShadow: isLight
                ? AppShadows.cardLight
                : (widget.boxShadow ??
                      [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: widget.onTap == null
                ? Padding(padding: widget.padding, child: widget.child)
                : InkWell(
                    onTap: widget.onTap,
                    onHighlightChanged: (active) {
                      if (_pressed != active) {
                        setState(() => _pressed = active);
                      }
                    },
                    borderRadius: borderRadius,
                    splashColor: theme.colorScheme.primary.withValues(
                      alpha: 0.10,
                    ),
                    highlightColor: theme.colorScheme.primary.withValues(
                      alpha: 0.05,
                    ),
                    child: Padding(padding: widget.padding, child: widget.child),
                  ),
          ),
        ),
      ),
    );

    if (widget.onTap != null && !disableAnimations) {
      surface = AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: surface,
      );
    }

    if (widget.semanticsLabel != null) {
      return Semantics(
        button: widget.onTap != null,
        label: widget.semanticsLabel,
        child: surface,
      );
    }

    return surface;
  }
}

class _OfflineMapPlaceholder extends StatelessWidget {
  const _OfflineMapPlaceholder({
    required this.locationLabel,
    required this.stationCount,
  });

  final String locationLabel;
  final int stationCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.background : const Color(0xFFDDECE4),
        gradient: RadialGradient(
          center: const Alignment(0.25, -0.2),
          radius: 0.95,
          colors: isDark
              ? const [AppColors.elevated, AppColors.background]
              : const [Color(0xFFEAF5EF), Color(0xFFD0E6DA)],
        ),
      ),
      child: Stack(
        children: [
          CustomPaint(
            painter: _RadarGridPainter(isDark: isDark, primary: scheme.primary),
            size: Size.infinite,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              54,
            ),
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
                    color: isDark
                        ? AppColors.surface.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.ev_station_rounded,
                        size: 14,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        stationCount > 0
                            ? '$stationCount nearby stations'
                            : locationLabel.split(',').first.trim(),
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tap to open station explorer',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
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
  const _RadarGridPainter({required this.isDark, required this.primary});

  final bool isDark;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = primary.withValues(alpha: isDark ? 0.07 : 0.12)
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
      ..color = primary.withValues(alpha: isDark ? 0.14 : 0.22)
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, 34, ringPaint);
    canvas.drawCircle(center, 68, ringPaint);
    canvas.drawCircle(
      center,
      5,
      Paint()..color = primary,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.primary != primary;
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.onPlanTrip,
    required this.onFindCharger,
    required this.onChargingHistory,
    required this.onVehicleDetails,
  });

  final VoidCallback onPlanTrip;
  final VoidCallback onFindCharger;
  final VoidCallback onChargingHistory;
  final VoidCallback onVehicleDetails;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.alt_route_rounded,
        label: 'Plan a trip',
        onTap: onPlanTrip,
      ),
      (
        icon: Icons.ev_station_rounded,
        label: 'Find charger',
        onTap: onFindCharger,
      ),
      (
        icon: Icons.history_rounded,
        label: 'Charging history',
        onTap: onChargingHistory,
      ),
      (
        icon: Icons.directions_car_outlined,
        label: 'Vehicle details',
        onTap: onVehicleDetails,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[0].icon,
                      label: items[0].label,
                      onTap: items[0].onTap,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[1].icon,
                      label: items[1].label,
                      onTap: items[1].onTap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[2].icon,
                      label: items[2].label,
                      onTap: items[2].onTap,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[3].icon,
                      label: items[3].label,
                      onTap: items[3].onTap,
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Expanded(
                child: _QuickActionTile(
                  icon: items[i].icon,
                  label: items[i].label,
                  onTap: items[i].onTap,
                ),
              ),
              if (i < items.length - 1) const SizedBox(width: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _InteractiveCockpitCard(
      semanticsLabel: label,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapMiniButton extends StatelessWidget {
  const _MapMiniButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark
            ? AppColors.surface.withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.92),
        shape: CircleBorder(
          side: BorderSide(
            color: isDark ? AppColors.border : NexvoltColors.lightBorder,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 18, color: theme.colorScheme.onSurface),
          ),
        ),
      ),
    );
  }
}
