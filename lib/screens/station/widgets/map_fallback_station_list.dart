import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/data_availability.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../models/station_model.dart';
import '../../../widgets/data_availability_badge.dart';
import '../../../widgets/nexvolt_ui.dart';

/// Usable station list fallback when map tiles are disabled or no API key is configured.
class MapFallbackStationList extends StatelessWidget {
  const MapFallbackStationList({
    super.key,
    required this.stations,
    required this.selectedStationId,
    required this.availableOnly,
    required this.onToggleAvailableOnly,
    required this.onSelectStation,
    required this.onOpenDetails,
  });

  final List<StationModel> stations;
  final String? selectedStationId;
  final bool availableOnly;
  final ValueChanged<bool> onToggleAvailableOnly;
  final ValueChanged<StationModel> onSelectStation;
  final ValueChanged<StationModel> onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.cardBackground, AppColors.backgroundTop],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: DataAvailabilityBadge(
                    state: DataAvailabilityState.offline,
                    detail:
                        'Map view unavailable — showing searchable station list',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilterChip(
                  label: const Text('Available'),
                  selected: availableOnly,
                  onSelected: onToggleAvailableOnly,
                ),
              ],
            ),
          ),
          Expanded(
            child: stations.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: EmptyStateView(
                        icon: Icons.ev_station_outlined,
                        title: 'No matching stations',
                        subtitle:
                            'Try clearing your search or turning off the availability filter.',
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    itemCount: stations.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final station = stations[index];
                      final isSelected = station.id == selectedStationId;
                      final status = station.availabilityStatus;
                      return Material(
                        color: isSelected
                            ? AppColors.cardBackgroundElevated
                            : AppColors.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          onTap: () => onSelectStation(station),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: 0.65)
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  decoration: BoxDecoration(
                                    color: status.color.withValues(alpha: 0.14),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.md),
                                  ),
                                  child: Icon(
                                    Icons.ev_station_rounded,
                                    color: status.color,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        station.name,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        station.address,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Wrap(
                                        spacing: AppSpacing.sm,
                                        runSpacing: AppSpacing.xs,
                                        children: [
                                          StatusBadge(
                                            label: station.availabilityLabel,
                                            color: status.color,
                                          ),
                                          if (station.distanceKm > 0)
                                            StatusBadge(
                                              label:
                                                  '${station.distanceKm.toStringAsFixed(1)} km',
                                              color: AppColors.accent,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'View station details',
                                  onPressed: () => onOpenDetails(station),
                                  icon: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
