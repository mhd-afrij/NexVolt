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
  });

  final String locationLabel;
  final WeatherSnapshot? weather;
  final bool loading;
  final VoidCallback onTap;
  final VoidCallback onRetry;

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
