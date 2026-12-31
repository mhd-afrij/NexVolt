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

  Future<void> _editBattery(BuildContext context, VehicleModel vehicle) async {
    final controller = TextEditingController(
      text: vehicle.batteryPercent.toString(),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF101713),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: Color(0x1FFFFFFF)),
        ),
        title: Text('Update ${vehicle.model}'),
        content: GlassTextField(
          controller: controller,
          keyboardType: TextInputType.number,
          hintText: 'Battery % (0-100)',
          prefixIcon: Icons.battery_charging_full_rounded,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          PrimaryGlowButton(
            label: 'Save',
            fullWidth: false,
            height: 40,
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null) {
                Navigator.of(dialogContext).pop(parsed.clamp(0, 100));
              }
            },
          ),
        ],
      ),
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

  Future<void> _confirmDelete(BuildContext context, VehicleModel vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${vehicle.model}?'),
        content: const Text('This removes the vehicle from your garage.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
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
                        child: Row(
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
                                onTap: () => context.push('/vehicles/${v.id}'),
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
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          if (v.hasPlate) v.plate,
                                          if (v.batteryVoltage.isNotEmpty)
                                            'Voltage: ${v.batteryVoltage}',
                                          if (v.connectorType.isNotEmpty)
                                            'Connector: ${v.connectorType}',
                                        ].join(' · '),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            StatusBadge(
                              label: '${v.batteryPercent}%',
                              color: v.batteryPercent < 20
                                  ? NexvoltColors.error
                                  : v.batteryPercent <= 50
                                  ? NexvoltColors.warning
                                  : NexvoltColors.success,
                            ),
                            IconButton(
                              tooltip: 'Edit battery',
                              onPressed: () => _editBattery(context, v),
                              icon: const Icon(Icons.edit_outlined, size: 20),
                            ),
                            IconButton(
                              tooltip: 'Delete vehicle',
                              onPressed: () => _confirmDelete(context, v),
                              icon: const Icon(Icons.delete_outline, size: 20),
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
