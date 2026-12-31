import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key, required this.repository});

  final AppRepository repository;

  Color _batteryColor(int percent) {
    if (percent < 20) return NexvoltColors.error;
    if (percent <= 50) return NexvoltColors.warning;
    return NexvoltColors.success;
  }

  Future<void> _editBattery(BuildContext context, VehicleModel vehicle) async {
    final controller = TextEditingController(
      text: vehicle.batteryPercent.toString(),
    );
    String? errorText;

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: theme.colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            title: Text('Update ${vehicle.model}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Battery % (0-100)',
                    prefixIcon: const Icon(Icons.battery_charging_full_rounded),
                    errorText: errorText,
                  ),
                  onChanged: (_) {
                    if (errorText != null) {
                      setDialogState(() => errorText = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [20, 50, 80, 100]
                      .map(
                        (preset) => ActionChip(
                          label: Text('$preset%'),
                          onPressed: () {
                            controller.text = preset.toString();
                            setDialogState(() => errorText = null);
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final parsed = int.tryParse(controller.text.trim());
                  if (parsed == null || parsed < 0 || parsed > 100) {
                    setDialogState(
                      () => errorText = 'Enter a whole number from 0 to 100',
                    );
                    return;
                  }
                  Navigator.of(dialogContext).pop(parsed);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    ).whenComplete(controller.dispose);

    if (result != null) {
      await repository.updateVehicleBattery(
        vehicleId: vehicle.id,
        batteryPercent: result,
      );
      if (context.mounted) {
        ShadToast.show(
          context,
          title: 'Battery updated to $result%',
          variant: ShadVariant.success,
        );
      }
    }
  }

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
    if (context.mounted) {
      ShadToast.show(
        context,
        title: 'Vehicle deleted',
        variant: ShadVariant.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Garage', style: theme.textTheme.headlineSmall),
            ),
            FilledButton.icon(
              onPressed: () => context.push('/vehicle-setup'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Vehicle'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        StreamBuilder<List<VehicleModel>>(
          stream: repository.watchVehicles(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AppCard(
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'Unable to load garage',
                  subtitle: 'Check your connection and try again.',
                  actionLabel: 'Add Vehicle',
                  onAction: () => context.push('/vehicle-setup'),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final vehicles = snapshot.data ?? const <VehicleModel>[];
            if (vehicles.isEmpty) {
              return AppCard(
                child: EmptyStateView(
                  icon: Icons.electric_car_outlined,
                  title: 'No vehicles found',
                  subtitle: 'Add your EV to track battery and connector type.',
                  actionLabel: 'Add Vehicle',
                  onAction: () => context.push('/vehicle-setup'),
                ),
              );
            }

            return Column(
              children: vehicles
                  .map(
                    (v) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer
                                        .withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.electric_car_rounded,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    onTap: () =>
                                        context.push('/vehicles/${v.id}'),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppSpacing.xs,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            v.model,
                                            style: theme.textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            [
                                              if (v.hasPlate) v.plate,
                                              if (v.batteryVoltage.isNotEmpty)
                                                v.batteryVoltage,
                                              if (v.connectorType.isNotEmpty)
                                                v.connectorType,
                                            ].join(' · '),
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                StatusBadge(
                                  label: '${v.batteryPercent}%',
                                  color: _batteryColor(v.batteryPercent),
                                ),
                                IconButton(
                                  tooltip: 'Edit battery',
                                  onPressed: () => _editBattery(context, v),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete vehicle',
                                  onPressed: () => _confirmDelete(context, v),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: LinearProgressIndicator(
                                value: (v.batteryPercent.clamp(0, 100)) / 100,
                                minHeight: 5,
                                backgroundColor: theme
                                    .colorScheme
                                    .surfaceContainerHighest,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _batteryColor(v.batteryPercent),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}
