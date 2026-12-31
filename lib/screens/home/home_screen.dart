import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/nexvolt_ui.dart';
import '../garage/garage_screen.dart';
import '../planner/trip_planner_screen.dart';
import '../profile/profile_screen.dart';
import '../station/station_list_screen.dart';
import 'widgets/dashboard_body.dart';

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
      DashboardBody(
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
