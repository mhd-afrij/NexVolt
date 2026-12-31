import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../models/station_model.dart';
import 'interactive_cockpit_card.dart';

class FavoriteStationCard extends StatelessWidget {
  const FavoriteStationCard({
    super.key,
    required this.repository,
    required this.onGoToStations,
  });

  final AppRepository repository;
  final VoidCallback onGoToStations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return StreamBuilder<List<StationModel>>(
      stream: repository.watchFavoriteStations(),
      builder: (context, snapshot) {
        final station = snapshot.data?.isNotEmpty == true
            ? snapshot.data!.first
            : null;

        return InteractiveCockpitCard(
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
                station?.address ?? 'Tap to save your preferred station',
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
                    borderRadius: BorderRadius.circular(AppRadius.pill),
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
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 34,
                  child: FilledButton.icon(
                    onPressed: onGoToStations,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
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
  }
}
