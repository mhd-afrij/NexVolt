import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/data_availability.dart';
import '../../../core/services/location_service.dart';
import '../../../models/station_model.dart';
import '../../../widgets/data_availability_badge.dart';
import '../../../widgets/nexvolt_ui.dart';

/// Bottom highlight card for the selected or nearest station on [MapScreen].
class MapStationCard extends StatelessWidget {
  const MapStationCard({
    super.key,
    required this.station,
    required this.isLoadingRoute,
    required this.isNavigating,
    required this.routeError,
    required this.routeInfo,
    required this.searchedAddress,
    required this.onTapCard,
    required this.onStartNavigation,
    required this.onCancelNavigation,
  });

  final StationModel? station;
  final bool isLoadingRoute;
  final bool isNavigating;
  final String? routeError;
  final RouteInfo? routeInfo;
  final String? searchedAddress;
  final VoidCallback? onTapCard;
  final VoidCallback onStartNavigation;
  final VoidCallback onCancelNavigation;

  @override
  Widget build(BuildContext context) {
    final current = station;
    return InkWell(
      onTap: current == null ? null : onTapCard,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackgroundElevated.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x80000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: current == null
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No charging stations available yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, height: 1.4),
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
                          current.name,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isLoadingRoute)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      else if (isNavigating)
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          onPressed: onCancelNavigation,
                          tooltip: 'Cancel navigation',
                        )
                      else
                        IconButton(
                          icon: const Icon(
                            Icons.navigation,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          onPressed: onStartNavigation,
                          tooltip: 'Start navigation',
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    current.address,
                    style: const TextStyle(color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (isNavigating) ...[
                    const SizedBox(height: 6),
                    DataAvailabilityBadge(
                      state: routeError != null
                          ? DataAvailabilityState.estimated
                          : DataAvailabilityState.live,
                      detail:
                          routeError ?? 'Route from Google Directions API',
                    ),
                  ],
                  if (routeError != null && isNavigating) ...[
                    const SizedBox(height: 6),
                    Text(
                      routeError!,
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${current.distanceKm.toStringAsFixed(1)} km away',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (routeInfo != null) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.2),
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
                                routeInfo!.durationLabel,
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
                  if (searchedAddress != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Selected: $searchedAddress',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge(
                        label: current.availabilityLabel,
                        color: current.availabilityStatus.color,
                      ),
                      const StatusBadge(
                        label: 'Tap for details',
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
