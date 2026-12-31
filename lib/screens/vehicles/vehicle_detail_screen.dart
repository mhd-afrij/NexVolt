import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/vehicle_catalog.dart';
import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

/// Shows one vehicle's details and specs, with Edit and Delete actions.
class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({
    super.key,
    required this.repository,
    required this.vehicleId,
  });

  final AppRepository repository;
  final String vehicleId;

  Future<void> _confirmDelete(
    BuildContext context,
    VehicleModel vehicle,
  ) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        title: Text('Delete ${vehicle.model}?'),
        content: const Text('This removes the vehicle from your garage.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: NexvoltColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await repository.deleteVehicle(vehicleId: vehicle.id);
    if (!context.mounted) return;
    ShadToast.show(
      context,
      title: 'Vehicle deleted',
      variant: ShadVariant.success,
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/garage');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle details')),
      body: StreamBuilder<List<VehicleModel>>(
        stream: repository.watchVehicles(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: 'Unable to load vehicle',
                subtitle: 'Check your connection and try again.',
                actionLabel: 'Back to Garage',
                onAction: () => context.go('/garage'),
              ),
            );
          }

          final vehicles = snapshot.data ?? const <VehicleModel>[];
          final index = vehicles.indexWhere((v) => v.id == vehicleId);

          if (index < 0) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return Center(
              child: EmptyStateView(
                icon: Icons.electric_car_outlined,
                title: 'Vehicle not found',
                subtitle: 'It may have been deleted.',
                actionLabel: 'Back to Garage',
                onAction: () => context.go('/garage'),
              ),
            );
          }

          final vehicle = vehicles[index];
          final spec = catalogSpecFor(vehicle.model);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              if (spec != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Image.asset(
                    spec['image']!,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 180,
                      child: Center(child: Icon(Icons.electric_car_rounded)),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        vehicle.model,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    StatusBadge(
                      label: '${vehicle.batteryPercent}%',
                      color: vehicle.batteryPercent < 20
                          ? NexvoltColors.error
                          : vehicle.batteryPercent <= 50
                          ? NexvoltColors.warning
                          : scheme.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                child: Column(
                  children: [
                    _SpecRow(
                      label: 'Plate',
                      value: vehicle.hasPlate ? vehicle.plate : 'Not set',
                    ),
                    _SpecRow(
                      label: 'Battery voltage',
                      value: vehicle.batteryVoltage.isEmpty
                          ? 'Not set'
                          : vehicle.batteryVoltage,
                    ),
                    _SpecRow(
                      label: 'Connector',
                      value: vehicle.connectorType.isEmpty
                          ? 'Not set'
                          : vehicle.connectorType,
                    ),
                    _SpecRow(
                      label: 'Battery level',
                      value: '${vehicle.batteryPercent}%',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          context.push('/vehicles/${vehicle.id}/edit'),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: NexvoltColors.error,
                        side: BorderSide(
                          color: NexvoltColors.error.withValues(alpha: 0.5),
                        ),
                      ),
                      onPressed: () => _confirmDelete(context, vehicle),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
