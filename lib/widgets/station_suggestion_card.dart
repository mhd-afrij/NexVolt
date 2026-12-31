import 'package:flutter/material.dart';

import '../core/theme/app_tokens.dart';
import '../models/route_station_model.dart';

/// Displays a recommended charging station card on the trip result screen.
class StationSuggestionCard extends StatelessWidget {
  final RouteStationModel station;

  /// Called when the user taps "Book Charger".
  final VoidCallback onBookCharger;

  const StationSuggestionCard({
    super.key,
    required this.station,
    required this.onBookCharger,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasSlots = station.availableSlots > 0;
    final slotColor = hasSlots ? NexvoltColors.success : NexvoltColors.error;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.ev_station_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recommended Station',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      station.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs + 2,
            children: [
              _InfoChip(
                icon: Icons.near_me_rounded,
                label:
                    '${station.distanceFromRouteMidpointKm.toStringAsFixed(1)} km off-route',
                color: colorScheme.onSurfaceVariant,
              ),
              _InfoChip(
                icon: Icons.event_seat_rounded,
                label: hasSlots
                    ? '${station.availableSlots} slots · Available'
                    : '0 slots · Full',
                color: slotColor,
              ),
              ...station.chargerTypes.map(
                (t) => _InfoChip(
                  icon: Icons.power_rounded,
                  label: t,
                  color: station.isConnectorMatch
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onBookCharger,
              icon: const Icon(Icons.bolt_rounded, size: 18),
              label: const Text('Book Charger'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small inline chip for station metadata.
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
