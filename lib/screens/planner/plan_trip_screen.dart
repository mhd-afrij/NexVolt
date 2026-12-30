import 'package:flutter/material.dart';

import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/trip_calculation_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/trip_plan_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';

class PlanTripScreen extends StatefulWidget {
  const PlanTripScreen({super.key, this.repository});

  final AppRepository? repository;

  @override
  State<PlanTripScreen> createState() => _PlanTripScreenState();
}

class _PlanTripScreenState extends State<PlanTripScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _batteryController = TextEditingController(text: '70');
  final TripCalculationService _calcService = TripCalculationService();
  String _result = 'No route calculated yet.';
  TripCalculationResult? _calcResult;
  ChargingStopEstimate? _stopEstimate;
  bool _saving = false;

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _batteryController.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    final battery = (int.tryParse(_batteryController.text.trim()) ?? 0).clamp(
      0,
      100,
    );
    final from = _fromController.text.trim().isEmpty
        ? 'Current Location'
        : _fromController.text.trim();
    final to = _toController.text.trim().isEmpty
        ? 'Destination'
        : _toController.text.trim();
    final needsStop = battery <= 50;

    // Reference distance (120 km) used for honest baseline estimation when
    // geocoded route telemetry is not yet attached to this quick planner.
    const referenceDistanceKm = 120.0;
    final vehicle = VehicleModel(
      model: 'Default EV (60 kWh)',
      plate: '-',
      batteryPercent: battery,
    );
    final calc = _calcService.calculateBattery(
      distanceKm: referenceDistanceKm,
      vehicle: vehicle,
    );
    final stopEst = calc.needsChargingStop
        ? _calcService.estimateChargingStop(
            currentSocPercent: calc.remainingBatteryPercent.clamp(0.0, 100.0),
          )
        : null;

    setState(() {
      _calcResult = calc;
      _stopEstimate = stopEst;
      _result = battery > 50
          ? 'Estimated: 1 stop recommended on this trip.'
          : 'Estimated: 2 stops recommended for safe arrival.';
    });

    if (widget.repository != null) {
      setState(() => _saving = true);
      await widget.repository!.saveTripPlan(
        TripPlanModel(
          tripId: DateTime.now().microsecondsSinceEpoch.toString(),
          userId: '',
          vehicleId: '',
          startLocationName: from,
          destinationName: to,
          startLatitude: 0,
          startLongitude: 0,
          destinationLatitude: 0,
          destinationLongitude: 0,
          distanceKm: referenceDistanceKm,
          estimatedDurationMinutes: 140,
          batteryAtStart: battery.toDouble(),
          estimatedBatteryRequired: calc.batteryRequiredPercent,
          estimatedBatteryRemaining: calc.remainingBatteryPercent.clamp(0, 100),
          needsChargingStop: needsStop || calc.needsChargingStop,
          status: 'saved',
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan Trip')),
      body: ResponsiveContentContainer(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextField(
              controller: _fromController,
              decoration: const InputDecoration(labelText: 'From'),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            TextField(
              controller: _toController,
              decoration: const InputDecoration(labelText: 'To'),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            TextField(
              controller: _batteryController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Current Battery %'),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: _saving ? null : _calculate,
              icon: const Icon(Icons.route),
              label: const Text('Calculate Route'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Trip Assessment',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      DataAvailabilityBadge(
                        state: _calcResult == null
                            ? DataAvailabilityState.unavailable
                            : DataAvailabilityState.estimated,
                        detail: _calcResult == null
                            ? 'Run calculation to generate an estimate'
                            : 'Uses 120 km reference route, 60 kWh pack, 16.5 kWh/100 km',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(_result),
                  if (_calcResult != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Energy needed: ${_calcResult!.energyRequiredKWh.toStringAsFixed(1)} kWh '
                      '(${_calcResult!.batteryRequiredPercent.toStringAsFixed(0)}%) · '
                      'Est. arrival SOC: ${_calcResult!.remainingBatteryPercent.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (_stopEstimate != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Charge to 80%: ${_stopEstimate!.energyToChargeKWh.toStringAsFixed(1)} kWh · '
                      '~${_stopEstimate!.estimatedDurationMinutes} min @ 50 kW · '
                      'Est. LKR ${_stopEstimate!.estimatedCostLkr.round()}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
