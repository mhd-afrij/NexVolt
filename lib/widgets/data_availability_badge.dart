import 'package:flutter/material.dart';

import '../core/constants/data_availability.dart';
import '../core/theme/app_tokens.dart';

/// Compact pill badge that surfaces an honest [DataAvailabilityState]
/// (LIVE, ESTIMATED, UNAVAILABLE, OFFLINE, DEMO) alongside an optional
/// explanatory tooltip or caption.
class DataAvailabilityBadge extends StatelessWidget {
  const DataAvailabilityBadge({
    super.key,
    required this.state,
    this.detail,
  });

  final DataAvailabilityState state;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final color = state.color;
    final badge = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(state.icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            state.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );

    if (detail == null || detail!.trim().isEmpty) {
      return badge;
    }

    return Tooltip(
      message: detail!.trim(),
      child: badge,
    );
  }
}
