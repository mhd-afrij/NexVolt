import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/firestore_service.dart';
import '../../../models/station_model.dart';
import '../../../widgets/shad_feedback.dart';

Future<StationModel?> showStationAvailabilityDialog({
  required BuildContext context,
  required AppRepository repository,
  required StationModel station,
  required VoidCallback onAdminRevoked,
}) async {
  final availableController = TextEditingController(
    text: station.availableSlots?.toString() ?? '',
  );
  final totalController = TextEditingController(
    text: station.totalSlots?.toString() ?? '',
  );
  String selectedStatus = station.status?.trim().toLowerCase() ??
      (station.isAvailable ? 'available' : 'full');
  if (!const ['available', 'limited', 'full', 'offline']
      .contains(selectedStatus)) {
    selectedStatus = station.isAvailable ? 'available' : 'full';
  }
  final formKey = GlobalKey<FormState>();

  try {
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.cardBackgroundElevated,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0x1FFFFFFF)),
              ),
              title: const Text('Update Availability'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: availableController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Available slots',
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Enter a valid non-negative number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: totalController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Total slots'),
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid positive number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(
                          value: 'available',
                          child: Text('Available'),
                        ),
                        DropdownMenuItem(
                          value: 'limited',
                          child: Text('Limited'),
                        ),
                        DropdownMenuItem(
                          value: 'full',
                          child: Text('Full'),
                        ),
                        DropdownMenuItem(
                          value: 'offline',
                          child: Text('Offline'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedStatus = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (shouldSave != true) return null;

    final availableSlots = int.parse(availableController.text.trim());
    final totalSlots = int.parse(totalController.text.trim());
    if (availableSlots > totalSlots) {
      if (context.mounted) {
        ShadToast.show(
          context,
          title: 'Available slots cannot exceed total slots.',
          variant: ShadVariant.warning,
        );
      }
      return null;
    }

    try {
      await repository.updateStationAvailability(
        stationId: station.id,
        availableSlots: availableSlots,
        totalSlots: totalSlots,
        status: selectedStatus,
      );
    } catch (_) {
      final stillAdmin = await repository.refreshAdminClaims();
      if (!stillAdmin) {
        onAdminRevoked();
      }
      if (context.mounted) {
        ShadToast.show(
          context,
          title: stillAdmin
              ? 'Unable to update station availability.'
              : 'Admin authorization required.',
          variant: ShadVariant.destructive,
        );
      }
      return null;
    }

    if (context.mounted) {
      ShadToast.show(
        context,
        title: 'Availability updated.',
        variant: ShadVariant.success,
      );
    }

    return station.copyWith(
      availableSlots: availableSlots,
      totalSlots: totalSlots,
      status: selectedStatus,
    );
  } finally {
    availableController.dispose();
    totalController.dispose();
  }
}
