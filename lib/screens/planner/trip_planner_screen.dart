import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/trip_plan_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/trip_card.dart';
import '../../widgets/trip_empty_state.dart';

class TripPlannerScreen extends StatelessWidget {
  const TripPlannerScreen({super.key, this.repository});

  final AppRepository? repository;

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
        Text('Trip Planner', style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Plan routes, estimate charging stops, and review saved trips.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => context.push('/plan-trip'),
                icon: const Icon(Icons.add_road_rounded),
                label: const Text('Plan New Trip'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/trip-history'),
                icon: const Icon(Icons.history_rounded),
                label: const Text('Trip History'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        StreamBuilder<List<TripPlanModel>>(
          stream:
              repository?.watchTripPlans() ??
              Stream<List<TripPlanModel>>.value(const []),
          builder: (context, snapshot) {
            final trips = snapshot.data ?? const <TripPlanModel>[];
            if (trips.isEmpty) {
              return AppCard(
                child: TripEmptyState(
                  icon: Icons.route_outlined,
                  title: 'No saved trips yet',
                  subtitle: 'Calculate a route to save your EV trip plan here.',
                  actionLabel: 'Plan New Trip',
                  onAction: () => context.push('/plan-trip'),
                ),
              );
            }

            return Column(
              children: trips
                  .map(
                    (trip) => TripCard(
                      label:
                          '${trip.startLocationName} → ${trip.destinationName}',
                      subtitle: trip.needsChargingStop
                          ? 'Charging stop recommended'
                          : 'Direct arrival expected',
                      onTap: () => context.push('/trip-history'),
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
