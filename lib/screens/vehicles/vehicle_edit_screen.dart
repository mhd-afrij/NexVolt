import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/vehicle_catalog.dart';
import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

/// Edits an existing vehicle's model, plate, battery and connector details.
class VehicleEditScreen extends StatefulWidget {
  const VehicleEditScreen({
    super.key,
    required this.repository,
    required this.vehicleId,
  });

  final AppRepository repository;
  final String vehicleId;

  @override
  State<VehicleEditScreen> createState() => _VehicleEditScreenState();
}

class _VehicleEditScreenState extends State<VehicleEditScreen> {
  final _plateController = TextEditingController();
  final _batteryController = TextEditingController();
  final _voltageController = TextEditingController();

  String? _model;
  String? _connector;
  bool _initialised = false;
  bool _saving = false;

  @override
  void dispose() {
    _plateController.dispose();
    _batteryController.dispose();
    _voltageController.dispose();
    super.dispose();
  }

  /// Fills the form once, from the stored vehicle.
  void _initFrom(VehicleModel vehicle) {
    if (_initialised) return;
    _initialised = true;
    _model = vehicle.model;
    _connector = vehicle.connectorType.isEmpty ? null : vehicle.connectorType;
    _plateController.text = vehicle.hasPlate ? vehicle.plate : '';
    _batteryController.text = vehicle.batteryPercent.toString();
    _voltageController.text = vehicle.batteryVoltage;
  }

  Future<void> _save(VehicleModel current) async {
    if (_saving) return;

    final battery = int.tryParse(_batteryController.text.trim());
    if (battery == null || battery < 0 || battery > 100) {
      ShadToast.show(
        context,
        title: 'Battery must be between 0 and 100',
        variant: ShadVariant.destructive,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final plate = _plateController.text.trim();
      await widget.repository.updateVehicle(
        vehicleId: current.id,
        model: _model ?? current.model,
        plate: plate.isEmpty ? '-' : plate,
        batteryPercent: battery,
        batteryVoltage: _voltageController.text.trim(),
        connectorType: _connector ?? '',
      );

      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Vehicle updated',
        variant: ShadVariant.success,
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/garage');
      }
    } catch (_) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Failed to update vehicle',
        variant: ShadVariant.destructive,
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit vehicle')),
      body: StreamBuilder<List<VehicleModel>>(
        stream: widget.repository.watchVehicles(),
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
          final index = vehicles.indexWhere((v) => v.id == widget.vehicleId);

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
          _initFrom(vehicle);

          final models = {...catalogModels(), vehicle.model}.toList()..sort();
          final connectors = {
            ...catalogConnectors(),
            if (vehicle.connectorType.isNotEmpty) vehicle.connectorType,
          }.toList()..sort();

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _model,
                decoration: const InputDecoration(labelText: 'Model'),
                items: [
                  for (final m in models)
                    DropdownMenuItem(value: m, child: Text(m)),
                ],
                onChanged: (value) => setState(() => _model = value),
              ),
              const SizedBox(height: AppSpacing.md),
              GlassTextField(
                controller: _plateController,
                hintText: 'Plate number (optional)',
                prefixIcon: Icons.pin_outlined,
              ),
              const SizedBox(height: AppSpacing.md),
              GlassTextField(
                controller: _batteryController,
                keyboardType: TextInputType.number,
                hintText: 'Battery % (0-100)',
                prefixIcon: Icons.battery_charging_full_rounded,
              ),
              const SizedBox(height: AppSpacing.md),
              GlassTextField(
                controller: _voltageController,
                hintText: 'Battery voltage, e.g. 400V',
                prefixIcon: Icons.bolt_rounded,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _connector,
                decoration: const InputDecoration(labelText: 'Connector'),
                items: [
                  for (final c in connectors)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (value) => setState(() => _connector = value),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryGlowButton(
                label: _saving ? 'Saving...' : 'Save changes',
                onPressed: _saving ? null : () => _save(vehicle),
              ),
            ],
          );
        },
      ),
    );
  }
}
