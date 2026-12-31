import 'package:flutter/material.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/charging_session_model.dart';
import '../../models/station_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.repository});

  final AppRepository repository;

  Future<void> _removeFavorite(
    BuildContext context,
    StationModel station,
  ) async {
    try {
      await repository.removeFavoriteStation(station.id);
      if (!context.mounted) return;
      ShadToast.show(
        context,
        title: 'Removed ${station.name} from favorites',
        variant: ShadVariant.success,
      );
    } catch (_) {
      if (!context.mounted) return;
      ShadToast.show(
        context,
        title: 'Failed to remove favorite',
        variant: ShadVariant.destructive,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Favorite Charging'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Stations'),
              Tab(text: 'Activity'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            StreamBuilder<List<StationModel>>(
              stream: repository.watchFavoriteStations(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: EmptyStateView(
                        icon: Icons.error_outline_rounded,
                        title: 'Unable to load favorites',
                        subtitle: 'Check your connection and try again.',
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final stations = snapshot.data ?? const <StationModel>[];
                if (stations.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: EmptyStateView(
                        icon: Icons.favorite_border_rounded,
                        title: 'No favorite stations yet',
                        subtitle:
                            'Save charging stations you visit often for quick access.',
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: stations.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final station = stations[index];
                    return AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Icon(
                              Icons.ev_station_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  station.name,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  station.address,
                                  style: theme.textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${station.distanceKm.toStringAsFixed(1)} km away',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove from favorites',
                            onPressed: () => _removeFavorite(context, station),
                            icon: const Icon(
                              Icons.favorite_rounded,
                              color: NexvoltColors.error,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            StreamBuilder<List<ChargingSessionModel>>(
              stream: repository.watchChargingActivity(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: EmptyStateView(
                        icon: Icons.error_outline_rounded,
                        title: 'Unable to load activity',
                        subtitle: 'Check your connection and try again.',
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final activities =
                    snapshot.data ?? const <ChargingSessionModel>[];
                if (activities.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: EmptyStateView(
                        icon: Icons.bolt_outlined,
                        title: 'No charging activity yet',
                        subtitle:
                            'Completed charging sessions will appear here.',
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: activities.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = activities[index];
                    return AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.stationName,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.timestamp
                                      .toLocal()
                                      .toString()
                                      .substring(0, 16),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(
                            label: '${item.energyKwh.toStringAsFixed(1)} kWh',
                            color: NexvoltColors.success,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
