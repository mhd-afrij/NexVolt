import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/station_model.dart';
import '../../widgets/nexvolt_ui.dart';

class StationListScreen extends StatefulWidget {
  const StationListScreen({
    super.key,
    required this.repository,
    this.mainTabIndex = 1,
    this.embedded = false,
  });

  final AppRepository repository;
  final int mainTabIndex;
  final bool embedded;

  @override
  State<StationListScreen> createState() => _StationListScreenState();
}

class _StationListScreenState extends State<StationListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _availableOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.embedded) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Charging Stations',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/map-explorer'),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Map'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Search stations by name or address',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  FilterChip(
                    label: const Text('All stations'),
                    selected: !_availableOnly,
                    onSelected: (_) => setState(() => _availableOnly = false),
                  ),
                  FilterChip(
                    label: const Text('Available now'),
                    selected: _availableOnly,
                    onSelected: (selected) =>
                        setState(() => _availableOnly = selected),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<StationModel>>(
            stream: widget.repository.watchStations(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const EmptyStateView(
                  icon: Icons.cloud_off_rounded,
                  title: 'Unable to load stations',
                  subtitle: 'Check your connection and try again.',
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final allStations = snapshot.data ?? const <StationModel>[];
              if (allStations.isEmpty) {
                return const Center(child: Text('No stations available yet.'));
              }

              final lower = _query.toLowerCase();
              final stations = allStations
                  .where((station) {
                    if (_availableOnly && !station.isAvailable) {
                      return false;
                    }
                    if (lower.isEmpty) return true;
                    return station.name.toLowerCase().contains(lower) ||
                        station.address.toLowerCase().contains(lower);
                  })
                  .toList(growable: false);

              if (stations.isEmpty) {
                return EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No matching stations',
                  subtitle: 'Try clearing your search or availability filter.',
                  actionLabel: 'Reset filters',
                  onAction: () {
                    _searchController.clear();
                    setState(() {
                      _query = '';
                      _availableOnly = false;
                    });
                  },
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                itemCount: stations.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final station = stations[index];
                  return AppCard(
                    onTap: () => context.push(
                      '/stations/${station.id}?tab=${widget.mainTabIndex}',
                      extra: {
                        'station': station,
                        'stationId': station.id,
                        'mainTabIndex': widget.mainTabIndex,
                      },
                    ),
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
                              ),
                              const SizedBox(height: 2),
                              Text(
                                station.address,
                                style: theme.textTheme.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  StatusBadge(
                                    label: station.availabilityLabel,
                                    color: station.availabilityStatus.color,
                                  ),
                                  if (station.distanceKm > 0)
                                    StatusBadge(
                                      label:
                                          '${station.distanceKm.toStringAsFixed(1)} km',
                                      color: NexvoltColors.accent,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Stations'),
        actions: [
          IconButton(
            tooltip: 'Open map explorer',
            onPressed: () => context.push('/map-explorer'),
            icon: const Icon(Icons.map_outlined),
          ),
        ],
      ),
      body: ResponsiveContentContainer(child: body),
    );
  }
}
