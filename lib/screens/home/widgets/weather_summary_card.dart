import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../models/weather_snapshot.dart';
import 'interactive_cockpit_card.dart';

class WeatherSummaryCard extends StatelessWidget {
  const WeatherSummaryCard({
    super.key,
    required this.locationLabel,
    required this.weather,
    required this.loading,
    required this.onTap,
    required this.onRetry,
    this.usingFallbackLocation = false,
  });

  final String locationLabel;
  final WeatherSnapshot? weather;
  final bool loading;
  final VoidCallback onTap;
  final VoidCallback onRetry;
  final bool usingFallbackLocation;

  String _freshnessLabel(WeatherSnapshot snapshot) {
    final mins = DateTime.now().difference(snapshot.fetchedAt).inMinutes;
    final age = mins < 1 ? 'Just now' : '${mins}m ago';
    final prefix = snapshot.isFromCache ? 'Cached' : 'Live';
    return '$prefix · $age';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasError = !loading && weather == null;
    final tempLabel = weather != null
        ? '${weather!.temperature.toStringAsFixed(1)} °C'
        : 'Unavailable';

    return InteractiveCockpitCard(
      semanticsLabel: weather == null
          ? 'Weather unavailable in $locationLabel. Tap to view forecast'
          : 'Weather in $locationLabel: ${weather!.temperature.toStringAsFixed(1)} degrees Celsius, ${weather!.summary}. Tap to view forecast',
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  locationLabel.split(',').first.trim(),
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
          if (loading)
            Row(
              children: [
                SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Loading weather...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            )
          else if (hasError)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weather unavailable',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton.icon(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: scheme.primary,
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Retry',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tempLabel,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        weather!.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: weather!.isFromCache
                                  ? NexvoltColors.warning
                                  : scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              usingFallbackLocation
                                  ? '${_freshnessLabel(weather!)} · Default'
                                  : _freshnessLabel(weather!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  _weatherIcon(weather?.summary),
                  size: 28,
                  color: scheme.primary.withValues(alpha: 0.85),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
