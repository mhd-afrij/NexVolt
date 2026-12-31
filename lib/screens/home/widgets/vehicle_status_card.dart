import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../models/vehicle_model.dart';
import '../../../widgets/shad_feedback.dart';
import 'interactive_cockpit_card.dart';

class VehicleStatusCard extends StatelessWidget {
  const VehicleStatusCard({
    super.key,
    required this.repository,
    required this.onGoToGarage,
  });

  final AppRepository repository;
  final VoidCallback onGoToGarage;

  Color _batteryColor(int value, ColorScheme scheme) {
    if (value < 20) return AppColors.batteryLow;
    if (value <= 50) return AppColors.batteryMedium;
    return scheme.primary;
  }

  String _vehicleImageAsset(VehicleModel vehicle) {
    final modelLower = vehicle.model.toLowerCase();
    final plateLower = vehicle.plate.toLowerCase();
    if (plateLower.contains('bike') ||
        modelLower.contains('ather') ||
        modelLower.contains('ola') ||
        modelLower.contains('iqube')) {
      return 'assets/vehicles/ev_scooter.jpg';
    }
    if (modelLower.contains('atto') ||
        modelLower.contains('zs') ||
        modelLower.contains('nexon')) {
      return 'assets/vehicles/ev_suv.jpg';
    }
    if (modelLower.contains('leaf') || modelLower.contains('kona')) {
      return 'assets/vehicles/ev_hatchback.jpg';
    }
    return 'assets/vehicles/ev_sedan.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return StreamBuilder<List<VehicleModel>>(
      stream: repository.watchVehicles(),
      builder: (context, snapshot) {
        final hasVehicle = snapshot.data?.isNotEmpty == true;
        final vehicle = hasVehicle
            ? snapshot.data!.first
            : const VehicleModel(
                model: 'No Vehicle',
                plate: 'Not set',
                batteryPercent: 0,
              );
        final estimatedRangeKm = (vehicle.batteryPercent * 4.0).round();

        return InteractiveCockpitCard(
          semanticsLabel: hasVehicle
              ? 'Vehicle status: ${vehicle.model}. Tap to view details'
              : 'No vehicle added. Tap to add your EV',
          onTap: hasVehicle
              ? () => context.push('/vehicles/${vehicle.id}')
              : onGoToGarage,
          radius: AppRadius.xl,
          padding: const EdgeInsets.all(AppSpacing.lg),
          borderColor: AppColors.primary.withValues(alpha: 0.45),
          boxShadow: AppShadows.emeraldGlow,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            vehicle.model,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (hasVehicle) ...[
                          const SizedBox(width: AppSpacing.xs + 2),
                          const ShadVerifiedBadge(label: 'Verified'),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasVehicle
                                  ? scheme.primary
                                  : AppColors.warning,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            hasVehicle ? 'Connected' : 'Add vehicle',
                            style: TextStyle(
                              color: hasVehicle
                                  ? scheme.primary
                                  : (isDark
                                        ? AppColors.warning
                                        : const Color(0xFFB45309)),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (vehicle.batteryPercent > 0) ...[
                      Row(
                        children: [
                          Icon(
                            Icons.battery_charging_full_rounded,
                            size: 18,
                            color: _batteryColor(
                              vehicle.batteryPercent,
                              scheme,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${vehicle.batteryPercent}%',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Icon(
                            Icons.route_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '~$estimatedRangeKm km',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  'Est. Range',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: LinearProgressIndicator(
                          value: (vehicle.batteryPercent / 100).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: isDark
                              ? AppColors.elevated
                              : NexvoltColors.lightSurfaceMuted,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _batteryColor(vehicle.batteryPercent, scheme),
                          ),
                        ),
                      ),
                    ] else ...[
                      if (vehicle.batteryVoltage.isNotEmpty ||
                          vehicle.connectorType.isNotEmpty)
                        Text(
                          [
                            if (vehicle.batteryVoltage.isNotEmpty)
                              vehicle.batteryVoltage,
                            if (vehicle.connectorType.isNotEmpty)
                              vehicle.connectorType,
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        hasVehicle ? 'Ready to charge' : 'Tap to add your EV',
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 112,
                height: 82,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.background
                      : NexvoltColors.lightSurfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : NexvoltColors.lightBorder,
                    width: 1,
                  ),
                ),
                child: hasVehicle
                    ? Image.asset(
                        _vehicleImageAsset(vehicle),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.electric_car,
                          size: 34,
                          color: scheme.primary,
                        ),
                      )
                    : Icon(
                        Icons.electric_car,
                        size: 34,
                        color: scheme.primary,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
