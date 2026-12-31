import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/trip_calculation_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/trip_plan_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/battery_status_card.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/route_summary_card.dart';
import '../../widgets/shad_feedback.dart';

class PlanTripScreen extends StatefulWidget {
  const PlanTripScreen({super.key, this.repository});

  final AppRepository? repository;

  @override
  State<PlanTripScreen> createState() => _PlanTripScreenState();
}

class _PlanTripScreenState extends State<PlanTripScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _distanceController = TextEditingController(text: '120');
  final _batteryController = TextEditingController(text: '70');
  final TripCalculationService _calcService = TripCalculationService();

  String _result = 'No route calculated yet.';
  String? _routeError;
  String? _distanceError;
  String? _batteryError;

  TripCalculationResult? _calcResult;
  ChargingStopEstimate? _stopEstimate;
  String _plannedFrom = 'Current Location';
  String _plannedTo = 'Destination';
  double _plannedDistanceKm = 120.0;
  int _plannedDurationMinutes = 140;
  double _plannedBattery = 70.0;

  bool _saving = false;
  bool _saved = false;

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _distanceController.dispose();
    _batteryController.dispose();
    super.dispose();
  }

  double _finite(double value, [double fallback = 0.0]) =>
      value.isFinite ? value : fallback;

  void _calculate() {
    final rawFrom = _fromController.text.trim();
    final rawTo = _toController.text.trim();
    final rawDistance = _distanceController.text.trim();
    final rawBattery = _batteryController.text.trim();

    String? routeErr;
    String? distErr;
    String? batErr;

    if (rawFrom.isNotEmpty &&
        rawTo.isNotEmpty &&
        rawFrom.toLowerCase() == rawTo.toLowerCase()) {
      routeErr = 'Origin and destination must be different.';
    }

    final parsedDistance = double.tryParse(rawDistance);
    if (rawDistance.isEmpty ||
        parsedDistance == null ||
        !parsedDistance.isFinite ||
        parsedDistance <= 0 ||
        parsedDistance > 5000) {
      distErr = 'Enter a valid distance between 1 and 5000 km.';
    }

    final parsedBattery = double.tryParse(rawBattery);
    if (rawBattery.isEmpty ||
        parsedBattery == null ||
        !parsedBattery.isFinite ||
        parsedBattery < 0 ||
        parsedBattery > 100) {
      batErr = 'Enter a valid battery percentage (0–100%).';
    }

    if (routeErr != null || distErr != null || batErr != null) {
      setState(() {
        _routeError = routeErr;
        _distanceError = distErr;
        _batteryError = batErr;
      });
      ShadToast.show(
        context,
        title: 'Check Trip Inputs',
        description: routeErr ?? distErr ?? batErr,
        variant: ShadVariant.destructive,
      );
      return;
    }

    final from = rawFrom.isEmpty ? 'Current Location' : rawFrom;
    final to = rawTo.isEmpty ? 'Destination' : rawTo;
    final distanceKm = parsedDistance!;
    final battery = parsedBattery!.round().clamp(0, 100);
    final durationMinutes = ((distanceKm / 50.0) * 60).round().clamp(1, 9999);

    final vehicle = VehicleModel(
      model: 'Default EV (60 kWh)',
      plate: '-',
      batteryPercent: battery,
    );
    final calc = _calcService.calculateBattery(
      distanceKm: distanceKm,
      vehicle: vehicle,
    );
    final stopEst = calc.needsChargingStop
        ? _calcService.estimateChargingStop(
            currentSocPercent: _finite(calc.remainingBatteryPercent)
                .clamp(0.0, 100.0),
          )
        : null;

    setState(() {
      _routeError = null;
      _distanceError = null;
      _batteryError = null;
      _calcResult = calc;
      _stopEstimate = stopEst;
      _plannedFrom = from;
      _plannedTo = to;
      _plannedDistanceKm = distanceKm;
      _plannedDurationMinutes = durationMinutes;
      _plannedBattery = battery.toDouble();
      _saved = false;
      _result = battery > 50
          ? 'Estimated: 1 stop recommended on this trip.'
          : 'Estimated: 2 stops recommended for safe arrival.';
    });
  }

  Future<void> _saveTripPlan() async {
    final calc = _calcResult;
    if (calc == null || _saving || widget.repository == null) return;

    setState(() => _saving = true);
    try {
      await widget.repository!.saveTripPlan(
        TripPlanModel(
          tripId: DateTime.now().microsecondsSinceEpoch.toString(),
          userId: '',
          vehicleId: '',
          startLocationName: _plannedFrom,
          destinationName: _plannedTo,
          startLatitude: 0,
          startLongitude: 0,
          destinationLatitude: 0,
          destinationLongitude: 0,
          distanceKm: _finite(_plannedDistanceKm, 120.0),
          estimatedDurationMinutes: _plannedDurationMinutes,
          batteryAtStart: _finite(_plannedBattery, 70.0),
          estimatedBatteryRequired: _finite(calc.batteryRequiredPercent),
          estimatedBatteryRemaining:
              _finite(calc.remainingBatteryPercent).clamp(0.0, 100.0),
          needsChargingStop: calc.needsChargingStop || _plannedBattery <= 50,
          status: 'saved',
          createdAt: DateTime.now(),
        ),
      );
      if (!mounted) return;
      setState(() => _saved = true);
      ShadToast.show(
        context,
        title: 'Trip Plan Saved',
        description: '$_plannedFrom → $_plannedTo added to your trip history.',
        variant: ShadVariant.success,
      );
    } catch (_) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Save Failed',
        description: 'Could not save trip plan. Please try again.',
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
    final calc = _calcResult;
    final stopEst = _stopEstimate;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan Trip'),
        actions: [
          IconButton(
            tooltip: 'Trip History',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/trip-history'),
          ),
        ],
      ),
      body: ResponsiveContentContainer(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextField(
              controller: _fromController,
              decoration: InputDecoration(
                labelText: 'From',
                hintText: 'Current Location',
                errorText: _routeError,
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            TextField(
              controller: _toController,
              decoration: const InputDecoration(
                labelText: 'To',
                hintText: 'Destination',
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            TextField(
              controller: _distanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Estimated Distance (km)',
                errorText: _distanceError,
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            TextField(
              controller: _batteryController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Current Battery %',
                errorText: _batteryError,
              ),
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
                        state: calc == null
                            ? DataAvailabilityState.unavailable
                            : DataAvailabilityState.estimated,
                        detail: calc == null
                            ? 'Run calculation to generate an estimate'
                            : 'Uses ${_plannedDistanceKm.toStringAsFixed(0)} km route, 60 kWh pack, 16.5 kWh/100 km',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(_result),
                  if (calc != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Energy needed: ${_finite(calc.energyRequiredKWh).toStringAsFixed(1)} kWh '
                      '(${_finite(calc.batteryRequiredPercent).toStringAsFixed(0)}%) · '
                      'Est. arrival SOC: ${_finite(calc.remainingBatteryPercent).toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (stopEst != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Charge to 80%: ${_finite(stopEst.energyToChargeKWh).toStringAsFixed(1)} kWh · '
                      '~${stopEst.estimatedDurationMinutes} min @ 50 kW · '
                      'Est. LKR ${_finite(stopEst.estimatedCostLkr).round()}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (calc != null) ...[
              const SizedBox(height: AppSpacing.md),
              RouteSummaryCard(
                from: _plannedFrom,
                to: _plannedTo,
                distanceKm: _plannedDistanceKm,
                durationMinutes: _plannedDurationMinutes,
              ),
              const SizedBox(height: AppSpacing.md),
              BatteryStatusCard(
                batteryAtStart: _plannedBattery,
                batteryRequired: _finite(calc.batteryRequiredPercent),
                batteryRemaining: _finite(calc.remainingBatteryPercent),
                needsChargingStop: calc.needsChargingStop,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (widget.repository != null)
                PrimaryGlowButton(
                  label: _saved
                      ? 'Saved to Trip History'
                      : (_saving ? 'Saving...' : 'Save Trip Plan'),
                  icon: _saved ? Icons.check_circle_rounded : Icons.bookmark_add_outlined,
                  onPressed: (_saving || _saved) ? null : _saveTripPlan,
                ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryGlassButton(
                label: 'View Trip History',
                icon: Icons.history_rounded,
                onPressed: () => context.push('/trip-history'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
