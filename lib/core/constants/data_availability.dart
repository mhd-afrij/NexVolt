import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Honest data-availability states surfaced across NexVolt UI surfaces
/// so users can distinguish live telemetry from estimates, offline caches,
/// unavailable feeds, and demo placeholders.
enum DataAvailabilityState {
  live,
  estimated,
  unavailable,
  offline,
  demo,
}

extension DataAvailabilityStateX on DataAvailabilityState {
  String get label {
    switch (this) {
      case DataAvailabilityState.live:
        return 'LIVE';
      case DataAvailabilityState.estimated:
        return 'ESTIMATED';
      case DataAvailabilityState.unavailable:
        return 'UNAVAILABLE';
      case DataAvailabilityState.offline:
        return 'OFFLINE';
      case DataAvailabilityState.demo:
        return 'DEMO';
    }
  }

  Color get color {
    switch (this) {
      case DataAvailabilityState.live:
        return AppColors.primary;
      case DataAvailabilityState.estimated:
        return AppColors.warning;
      case DataAvailabilityState.unavailable:
        return AppColors.textSecondary;
      case DataAvailabilityState.offline:
        return AppColors.error;
      case DataAvailabilityState.demo:
        return AppColors.accent;
    }
  }

  IconData get icon {
    switch (this) {
      case DataAvailabilityState.live:
        return Icons.sensors_rounded;
      case DataAvailabilityState.estimated:
        return Icons.analytics_outlined;
      case DataAvailabilityState.unavailable:
        return Icons.help_outline_rounded;
      case DataAvailabilityState.offline:
        return Icons.cloud_off_rounded;
      case DataAvailabilityState.demo:
        return Icons.science_outlined;
    }
  }
}
