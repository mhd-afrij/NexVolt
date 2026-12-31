import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/services/map_availability.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../models/station_model.dart';
import 'interactive_cockpit_card.dart';

class MapExplorerCard extends StatelessWidget {
  const MapExplorerCard({
    super.key,
    required this.repository,
    required this.currentLatLng,
    required this.locationLabel,
    required this.enableMaps,
    required this.onOpenMapExplorer,
    required this.onGoToStations,
    required this.onRefreshLocation,
    required this.onMapCreated,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final AppRepository repository;
  final LatLng currentLatLng;
  final String locationLabel;
  final bool enableMaps;
  final VoidCallback onOpenMapExplorer;
  final VoidCallback onGoToStations;
  final VoidCallback onRefreshLocation;
  final void Function(GoogleMapController controller) onMapCreated;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mapsActive = enableMaps && MapAvailability.isSupported;

    return InteractiveCockpitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Map Explorer',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOpenMapExplorer,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: BorderSide(color: theme.dividerColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                icon: const Icon(Icons.fullscreen, size: 16),
                label: const Text('Maximize', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            button: true,
            label: 'Open Map Explorer',
            child: GestureDetector(
              onTap: onOpenMapExplorer,
              child: SizedBox(
                height: 210,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: StreamBuilder<List<StationModel>>(
                          stream: repository.watchStations(),
                          builder: (context, stationSnap) {
                            final stations =
                                stationSnap.data ?? const <StationModel>[];
                            if (mapsActive) {
                              final markers = <Marker>{
                                Marker(
                                  markerId: const MarkerId('preview-me'),
                                  position: currentLatLng,
                                  infoWindow: const InfoWindow(
                                    title: 'You are here',
                                  ),
                                ),
                                ...stations.map(
                                  (s) => Marker(
                                    markerId: MarkerId('st-${s.id}'),
                                    position: LatLng(s.latitude, s.longitude),
                                    infoWindow: InfoWindow(
                                      title: s.name,
                                      snippet:
                                          '${s.availableSlots}/${s.totalSlots} ports',
                                    ),
                                  ),
                                ),
                              };
                              return GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: currentLatLng,
                                  zoom: 13,
                                ),
                                onMapCreated: onMapCreated,
                                myLocationButtonEnabled: false,
                                zoomControlsEnabled: false,
                                markers: markers,
                              );
                            }
                            return OfflineMapPlaceholder(
                              locationLabel: locationLabel,
                              stationCount: stations.length,
                            );
                          },
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.md,
                        bottom: AppSpacing.md,
                        child: FilledButton.icon(
                          onPressed: onGoToStations,
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.near_me_rounded, size: 14),
                          label: const Text(
                            'Explore stations ›',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: AppSpacing.md,
                        bottom: AppSpacing.md,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (mapsActive) ...[
                              _MapMiniButton(
                                icon: Icons.add,
                                tooltip: 'Zoom in',
                                onPressed: onZoomIn,
                              ),
                              const SizedBox(height: 6),
                              _MapMiniButton(
                                icon: Icons.remove,
                                tooltip: 'Zoom out',
                                onPressed: onZoomOut,
                              ),
                              const SizedBox(height: 6),
                            ],
                            FloatingActionButton.small(
                              heroTag: 'map-refresh',
                              tooltip: 'Refresh current location',
                              backgroundColor: scheme.primary,
                              foregroundColor: scheme.onPrimary,
                              onPressed: onRefreshLocation,
                              child: const Icon(Icons.my_location),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OfflineMapPlaceholder extends StatelessWidget {
  const OfflineMapPlaceholder({
    super.key,
    required this.locationLabel,
    required this.stationCount,
  });

  final String locationLabel;
  final int stationCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.background : const Color(0xFFDDECE4),
        gradient: RadialGradient(
          center: const Alignment(0.25, -0.2),
          radius: 0.95,
          colors: isDark
              ? const [AppColors.elevated, AppColors.background]
              : const [Color(0xFFEAF5EF), Color(0xFFD0E6DA)],
        ),
      ),
      child: Stack(
        children: [
          CustomPaint(
            painter: _RadarGridPainter(isDark: isDark, primary: scheme.primary),
            size: Size.infinite,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              54,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.surface.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.ev_station_rounded,
                        size: 14,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        stationCount > 0
                            ? '$stationCount nearby stations'
                            : locationLabel.split(',').first.trim(),
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tap to open station explorer',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarGridPainter extends CustomPainter {
  const _RadarGridPainter({required this.isDark, required this.primary});

  final bool isDark;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = primary.withValues(alpha: isDark ? 0.07 : 0.12)
      ..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final center = Offset(size.width * 0.52, size.height * 0.42);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = primary.withValues(alpha: isDark ? 0.14 : 0.22)
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, 34, ringPaint);
    canvas.drawCircle(center, 68, ringPaint);
    canvas.drawCircle(center, 5, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(covariant _RadarGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.primary != primary;
}

class _MapMiniButton extends StatelessWidget {
  const _MapMiniButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark
            ? AppColors.surface.withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.92),
        shape: CircleBorder(
          side: BorderSide(
            color: isDark ? AppColors.border : NexvoltColors.lightBorder,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 18, color: theme.colorScheme.onSurface),
          ),
        ),
      ),
    );
  }
}
