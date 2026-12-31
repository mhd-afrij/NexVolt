import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import 'interactive_cockpit_card.dart';

class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({
    super.key,
    required this.onPlanTrip,
    required this.onFindCharger,
    required this.onChargingHistory,
    required this.onVehicleDetails,
  });

  final VoidCallback onPlanTrip;
  final VoidCallback onFindCharger;
  final VoidCallback onChargingHistory;
  final VoidCallback onVehicleDetails;

  @override
  Widget build(BuildContext context) {
    final items = [
      (icon: Icons.alt_route_rounded, label: 'Plan a trip', onTap: onPlanTrip),
      (
        icon: Icons.ev_station_rounded,
        label: 'Find charger',
        onTap: onFindCharger,
      ),
      (
        icon: Icons.history_rounded,
        label: 'Charging history',
        onTap: onChargingHistory,
      ),
      (
        icon: Icons.directions_car_outlined,
        label: 'Vehicle details',
        onTap: onVehicleDetails,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[0].icon,
                      label: items[0].label,
                      onTap: items[0].onTap,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[1].icon,
                      label: items[1].label,
                      onTap: items[1].onTap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[2].icon,
                      label: items[2].label,
                      onTap: items[2].onTap,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QuickActionTile(
                      icon: items[3].icon,
                      label: items[3].label,
                      onTap: items[3].onTap,
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Expanded(
                child: _QuickActionTile(
                  icon: items[i].icon,
                  label: items[i].label,
                  onTap: items[i].onTap,
                ),
              ),
              if (i < items.length - 1) const SizedBox(width: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InteractiveCockpitCard(
      semanticsLabel: label,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
