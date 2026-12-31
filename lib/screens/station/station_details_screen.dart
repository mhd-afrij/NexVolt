import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../models/station_model.dart';
import '../../widgets/charger_type_chip.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';
import 'widgets/station_availability_dialog.dart';
import 'widgets/station_ports_section.dart';

class StationDetailsScreen extends StatefulWidget {
  const StationDetailsScreen({
    super.key,
    required this.repository,
    this.station,
    this.stationId,
    this.mainTabIndex = 0,
  });

  final AppRepository repository;
  final StationModel? station;
  final String? stationId;
  final int mainTabIndex;

  @override
  State<StationDetailsScreen> createState() => _StationDetailsScreenState();
}

class _StationDetailsScreenState extends State<StationDetailsScreen> {
  static const tabs = ['Overview', 'Ports', 'Reserve', 'Reviews'];
  static const ports = <StationPortData>[
    StationPortData(
      type: 'CCS2',
      availability: StationAvailabilityStatus.available,
      price: 'LKR 68 / kWh',
      powerKw: 150,
    ),
    StationPortData(
      type: 'CHAdeMO',
      availability: StationAvailabilityStatus.limited,
      price: 'LKR 62 / kWh',
      powerKw: 50,
    ),
    StationPortData(
      type: 'Type 2',
      availability: StationAvailabilityStatus.available,
      price: 'LKR 54 / kWh',
      powerKw: 22,
    ),
  ];

  int _selectedTab = 0;
  String _selectedPortType = 'CCS2';
  bool _isFavorite = false;
  bool _isAdmin = false;
  bool _checkingAdmin = true;
  int _reviewRating = 5;
  bool _submittingReview = false;
  final TextEditingController _reviewController = TextEditingController();
  StationModel? _activeStation;
  StreamSubscription<List<StationModel>>? _stationSub;

  @override
  void initState() {
    super.initState();
    _activeStation = widget.station;
    _loadAdminState();
    _watchStationIfNeeded();
  }

  @override
  void dispose() {
    _stationSub?.cancel();
    _reviewController.dispose();
    super.dispose();
  }

  void _watchStationIfNeeded() {
    final targetId = widget.stationId ?? widget.station?.id;
    if (targetId != null && targetId.trim().isNotEmpty) {
      _isFavorite = widget.repository.isFavoriteStation(targetId);
    }
    if (targetId == null || targetId.trim().isEmpty) return;

    _stationSub = widget.repository.watchStations().listen((stations) {
      for (final s in stations) {
        if (s.id == targetId) {
          if (mounted) {
            setState(() {
              _activeStation = s;
              _isFavorite = widget.repository.isFavoriteStation(s.id);
            });
          }
          break;
        }
      }
    }, onError: (_) {});
  }

  Future<void> _toggleFavorite(StationModel? station) async {
    if (station == null) {
      setState(() => _isFavorite = !_isFavorite);
      return;
    }
    await widget.repository.toggleFavoriteStation(station);
    if (!mounted) return;
    final fav = widget.repository.isFavoriteStation(station.id);
    setState(() => _isFavorite = fav);
    ShadToast.show(
      context,
      title: fav ? 'Added to favorites.' : 'Removed from favorites.',
      variant: ShadVariant.success,
    );
  }

  Future<void> _loadAdminState() async {
    final isAdmin = await widget.repository.isCurrentUserAdmin();
    if (!mounted) return;
    setState(() {
      _isAdmin = isAdmin;
      _checkingAdmin = false;
    });
  }

  Future<void> _showAvailabilityEditor() async {
    final station = _activeStation ?? widget.station;
    if (station == null) return;

    final updated = await showStationAvailabilityDialog(
      context: context,
      repository: widget.repository,
      station: station,
      onAdminRevoked: () {
        if (mounted) {
          setState(() => _isAdmin = false);
        }
      },
    );
    if (updated != null && mounted) {
      setState(() => _activeStation = updated);
    }
  }

  void _openReserveFlow(StationModel? station, String stationName) {
    context.push(
      '/reserve-slot',
      extra: <String, dynamic>{
        'station': station,
        'stationId': station?.id ?? widget.stationId,
        'stationName': stationName,
        'initialChargerType': _selectedPortType,
        'amountLkr': 350.0,
      },
    );
  }

  Future<void> _openGoogleMaps(StationModel? station) async {
    if (station == null) {
      ShadToast.show(
        context,
        title: 'Station coordinates are unavailable.',
        variant: ShadVariant.warning,
      );
      return;
    }

    final googleMapsUri = AppConfig.googleMapsSearchUri(
      latitude: station.latitude,
      longitude: station.longitude,
      placeName: station.name,
    );

    if (await canLaunchUrl(googleMapsUri)) {
      await launchUrl(googleMapsUri);
    } else if (mounted) {
      ShadToast.show(
        context,
        title: 'Could not open Google Maps',
        variant: ShadVariant.destructive,
      );
    }
  }

  void _navigateToNearbyStations() {
    context.go('/stations?tab=${widget.mainTabIndex}');
  }

  void _goToMainTab(int index) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/stations');
        break;
      case 2:
        context.go('/planner');
        break;
      case 3:
        context.go('/garage');
        break;
      case 4:
        context.go('/account');
        break;
      default:
        context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final station = _activeStation ?? widget.station;
    final stationName = station?.name ?? 'Station Details';
    final stationAddress = station?.address ?? 'Location details unavailable';
    final distance = station != null
        ? '${station.distanceKm.toStringAsFixed(1)} km away'
        : 'Distance unavailable';

    return Scaffold(
      backgroundColor: AppColors.backgroundTop,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.backgroundTop,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => _openReserveFlow(station, stationName),
                      child: const Text('Reserve a Slot'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.textPrimary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => context.push('/scan'),
                      child: const Text('Start Charging with QR'),
                    ),
                  ),
                ],
              ),
            ),
            if (_checkingAdmin)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: LinearProgressIndicator(minHeight: 2),
              )
            else if (_isAdmin && station != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _showAvailabilityEditor,
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Admin: Update Availability'),
                  ),
                ),
              ),
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 25,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: NavigationBar(
                  selectedIndex: widget.mainTabIndex.clamp(0, 4),
                  onDestinationSelected: _goToMainTab,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.ev_station_outlined),
                      selectedIcon: Icon(Icons.ev_station),
                      label: 'Stations',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.alt_route_outlined),
                      selectedIcon: Icon(Icons.alt_route),
                      label: 'Planner',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.directions_car_outlined),
                      selectedIcon: Icon(Icons.directions_car),
                      label: 'Garage',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: 'Account',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(tabs.length, (index) {
                          final active = _selectedTab == index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => setState(() => _selectedTab = index),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    tabs[index],
                                    style: TextStyle(
                                      color: active
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                    width: active ? 28 : 0,
                                    height: 2,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StationHeroBanner(
                        isFavorite: _isFavorite,
                        onToggleFavorite: () => _toggleFavorite(station),
                      ),
                      const SizedBox(height: 12),
                      _StationHeaderCard(
                        station: station,
                        stationName: stationName,
                        stationAddress: stationAddress,
                        distance: distance,
                      ),
                      const SizedBox(height: 14),
                      if (_selectedTab == 0)
                        _buildOverviewSection(station)
                      else if (_selectedTab == 1)
                        _buildPortsSection()
                      else if (_selectedTab == 2)
                        _buildReserveSection(station, stationName)
                      else
                        _buildReviewsSection(station),
                      const SizedBox(height: 14),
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

  Widget _buildOverviewSection(StationModel? station) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPortsHeader(),
        const SizedBox(height: 8),
        ...ports.map(
          (port) => StationPortCard(
            port: port,
            isSelected: _selectedPortType == port.type,
            onTap: () => setState(() => _selectedPortType = port.type),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackgroundElevated,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 40,
                offset: Offset(0, 15),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 180,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.cardBackgroundElevated,
                            AppColors.backgroundBottom,
                          ],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.map_outlined,
                        color: AppColors.textSecondary,
                        size: 44,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.backgroundTop,
                      ),
                      onPressed: () => _openGoogleMaps(station),
                      icon: const Icon(Icons.navigation),
                      label: const Text('Navigate'),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.textSecondary),
                      ),
                      onPressed: _navigateToNearbyStations,
                      icon: const Icon(Icons.ev_station),
                      label: const Text('Nearby stations'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPortsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPortsHeader(),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ports
              .map(
                (port) => ChargerTypeChip(
                  type: port.type,
                  isSelected: _selectedPortType == port.type,
                  onTap: () => setState(() => _selectedPortType = port.type),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        ...ports.map(
          (port) => StationPortCard(
            port: port,
            isSelected: _selectedPortType == port.type,
            onTap: () => setState(() => _selectedPortType = port.type),
          ),
        ),
      ],
    );
  }

  Widget _buildReserveSection(StationModel? station, String stationName) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Slot Reservation',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Selected connector: $_selectedPortType',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Reservation fee: LKR 350 (energy billed separately per kWh).',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openReserveFlow(station, stationName),
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              label: const Text('Choose Date & Time'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReview(String stationId) async {
    final comment = _reviewController.text.trim();
    if (comment.isEmpty) {
      ShadToast.show(
        context,
        title: 'Please write a short review before submitting.',
        variant: ShadVariant.warning,
      );
      return;
    }
    if (_submittingReview) return;
    setState(() => _submittingReview = true);
    try {
      await widget.repository.addStationReview(
        stationId: stationId,
        rating: _reviewRating,
        comment: comment,
      );
      if (!mounted) return;
      _reviewController.clear();
      setState(() {
        _reviewRating = 5;
        _submittingReview = false;
      });
      ShadToast.show(
        context,
        title: 'Thanks! Your review has been posted.',
        variant: ShadVariant.success,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _submittingReview = false);
      ShadToast.show(
        context,
        title: 'Could not submit review right now.',
        variant: ShadVariant.destructive,
      );
    }
  }

  Widget _buildReviewsSection(StationModel? station) {
    final stationId = station?.id ?? widget.stationId ?? 'station-default';
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: widget.repository.watchStationReviews(stationId),
      builder: (context, snapshot) {
        final reviews = snapshot.data ?? const <Map<String, dynamic>>[];
        final avgRating = reviews.isEmpty
            ? null
            : reviews
                    .map((r) => (r['rating'] as num?)?.toDouble() ?? 5.0)
                    .reduce((a, b) => a + b) /
                reviews.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Rate & Review Station',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (avgRating != null)
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Colors.amber,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${avgRating.toStringAsFixed(1)} (${reviews.length})',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(5, (index) {
                      final star = index + 1;
                      final selected = star <= _reviewRating;
                      return IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        onPressed: () => setState(() => _reviewRating = star),
                        icon: Icon(
                          selected
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: selected ? Colors.amber : AppColors.textSecondary,
                          size: 26,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _reviewController,
                    maxLines: 2,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Share your charging experience...',
                      hintStyle: const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.backgroundBottom,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _submittingReview
                          ? null
                          : () => _submitReview(stationId),
                      icon: _submittingReview
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.rate_review_outlined, size: 18),
                      label: Text(
                        _submittingReview ? 'Submitting...' : 'Submit Review',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (reviews.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'No driver reviews yet. Be the first to review this station!',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              )
            else
              ...reviews.map((review) {
                final rating = (review['rating'] as num?)?.toInt() ?? 5;
                final author = (review['authorName'] as String?) ?? 'Driver';
                final comment = (review['comment'] as String?) ?? '';
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            author,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Row(
                            children: List.generate(
                              5,
                              (i) => Icon(
                                i < rating
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: Colors.amber,
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        comment,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildPortsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: const [
        Text(
          'Charger ports',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        DataAvailabilityBadge(
          state: DataAvailabilityState.demo,
          detail: 'Sample port tariffs — live OCPP port telemetry unavailable',
        ),
      ],
    );
  }
}

class _StationHeroBanner extends StatelessWidget {
  const _StationHeroBanner({
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 190,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.cardBackgroundElevated,
                    AppColors.backgroundBottom,
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.ev_station,
                color: AppColors.textSecondary,
                size: 48,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xE6020617), Colors.transparent],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Material(
                color: AppColors.cardBackground.withValues(alpha: 0.67),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onToggleFavorite,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite
                          ? AppColors.warning
                          : AppColors.textPrimary,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(top: 12, left: 12, child: _RatingBadge()),
          ],
        ),
      ),
    );
  }
}

class _StationHeaderCard extends StatelessWidget {
  const _StationHeaderCard({
    required this.station,
    required this.stationName,
    required this.stationAddress,
    required this.distance,
  });

  final StationModel? station;
  final String stationName;
  final String stationAddress;
  final String distance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackgroundElevated.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stationName,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          DataAvailabilityBadge(
            state: station == null
                ? DataAvailabilityState.unavailable
                : (station!.hasAvailability
                    ? DataAvailabilityState.live
                    : DataAvailabilityState.unavailable),
            detail: station == null
                ? 'Station record unavailable'
                : (station!.hasAvailability
                    ? 'Slot count from Firestore station record'
                    : 'Live slot telemetry unavailable for this station'),
          ),
          const SizedBox(height: 6),
          Text(
            stationAddress,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                distance,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (station != null)
                StatusBadge(
                  label: station!.availabilityLabel,
                  color: station!.availabilityStatus.color,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        children: [
          Icon(Icons.star, size: 14, color: AppColors.star),
          SizedBox(width: 6),
          Text(
            '4.8',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
