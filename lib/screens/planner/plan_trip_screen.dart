import 'package:flutter/material.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/trip_plan_model.dart';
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
  String _result = 'No route calculated yet.';
  bool _saving = false;

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _batteryController.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    final battery = int.tryParse(_batteryController.text.trim()) ?? 0;
    final from = _fromController.text.trim().isEmpty
        ? 'Current Location'
        : _fromController.text.trim();
    final to = _toController.text.trim().isEmpty
        ? 'Destination'
        : _toController.text.trim();
    final needsStop = battery <= 50;

    setState(() {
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
          distanceKm: 0,
          estimatedDurationMinutes: 0,
          batteryAtStart: battery.toDouble().clamp(0, 100),
          estimatedBatteryRequired: 40,
          estimatedBatteryRemaining: (battery - 40).toDouble().clamp(0, 100),
          needsChargingStop: needsStop,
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
            AppCard(child: Text(_result)),
          ],
        ),
      ),
    );
  }
}
