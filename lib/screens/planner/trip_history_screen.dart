import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/trip_plan_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/trip_card.dart';
import '../../widgets/trip_empty_state.dart';

class TripHistoryScreen extends StatelessWidget {
  const TripHistoryScreen({super.key, this.repository});

  final AppRepository? repository;

  double _finite(double value, [double fallback = 0.0]) =>
      value.isFinite ? value : fallback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip History')),
      body: ResponsiveContentContainer(
        child: StreamBuilder<List<TripPlanModel>>(
          stream:
              repository?.watchTripPlans() ??
              Stream<List<TripPlanModel>>.value(const []),
          builder: (context, snapshot) {
            final trips = snapshot.data ?? const <TripPlanModel>[];
            if (trips.isEmpty) {
              return TripEmptyState(
                icon: Icons.history_rounded,
                title: 'No trip history yet',
                subtitle: 'Saved trip plans will appear here.',
                actionLabel: 'Plan New Trip',
                onAction: () => context.push('/plan-trip'),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: trips.length,
              itemBuilder: (context, index) {
                final t = trips[index];
                final dist = _finite(t.distanceKm).clamp(0.0, 99999.0);
                final startBat = _finite(t.batteryAtStart).clamp(0.0, 100.0);
                return TripCard(
                  label: '${t.startLocationName} → ${t.destinationName}',
                  subtitle:
                      '${dist.toStringAsFixed(0)} km · Start: ${startBat.round()}% · '
                      '${t.needsChargingStop ? 'Stop needed' : 'Direct'} · ${t.status}',
                );
              },
            );
          },
        ),
      ),
    );
  }
}
