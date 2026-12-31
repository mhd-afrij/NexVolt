import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';

class ChargingCompleteScreen extends StatelessWidget {
  const ChargingCompleteScreen({
    super.key,
    this.stationName,
    this.chargerId,
    this.energyKwh,
    this.costLkr,
    this.durationMinutes,
    this.finalPercent,
  });

  final String? stationName;
  final String? chargerId;
  final double? energyKwh;
  final int? costLkr;
  final int? durationMinutes;
  final int? finalPercent;

  double _finite(double value, [double fallback = 0.0]) =>
      value.isFinite ? value : fallback;

  Map<String, dynamic> _routeExtras(BuildContext context) {
    try {
      final extra = GoRouterState.of(context).extra;
      if (extra is Map<String, dynamic>) return extra;
    } catch (_) {}
    return const <String, dynamic>{};
  }

  @override
  Widget build(BuildContext context) {
    final data = _routeExtras(context);

    final resolvedStation = stationName ??
        (data['stationName'] as String?) ??
        'NexVolt Fast Charger';
    final resolvedChargerId =
        chargerId ?? (data['chargerId'] as String?);
    final resolvedEnergy = _finite(
      energyKwh ?? (data['energyKwh'] as num?)?.toDouble() ?? 0.0,
    ).clamp(0.0, 999.0);
    final resolvedCost =
        (costLkr ?? (data['costLkr'] as num?)?.toInt() ?? 0).clamp(0, 999999);
    final resolvedDuration =
        (durationMinutes ?? (data['durationMinutes'] as num?)?.toInt() ?? 0)
            .clamp(0, 9999);
    final resolvedFinalPercent =
        (finalPercent ?? (data['finalPercent'] as num?)?.toInt());
    final hasSessionData =
        energyKwh != null || data.containsKey('energyKwh');

    return Scaffold(
      appBar: AppBar(title: const Text('Charging Complete')),
      body: ResponsiveContentContainer(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: GlassCard(
              glow: true,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.14),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 38,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Session Finished Successfully',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    resolvedChargerId != null && resolvedChargerId.isNotEmpty
                        ? '$resolvedStation · $resolvedChargerId'
                        : resolvedStation,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DataAvailabilityBadge(
                    state: hasSessionData
                        ? DataAvailabilityState.estimated
                        : DataAvailabilityState.demo,
                    detail: hasSessionData
                        ? 'Session recorded from simulated charger telemetry'
                        : 'No active session payload — showing baseline receipt',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SummaryRow(
                    label: 'Energy Delivered',
                    value: '${resolvedEnergy.toStringAsFixed(2)} kWh',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SummaryRow(
                    label: 'Total Cost',
                    value: 'LKR $resolvedCost',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SummaryRow(
                    label: 'Duration',
                    value: '$resolvedDuration min',
                  ),
                  if (resolvedFinalPercent != null) ...[
                    const Divider(height: AppSpacing.lg),
                    _SummaryRow(
                      label: 'Final Battery',
                      value: '${resolvedFinalPercent.clamp(0, 100)}%',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryGlowButton(
                    label: 'Back to Home',
                    onPressed: () => context.go('/home'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SecondaryGlassButton(
                    label: 'View Booking History',
                    onPressed: () => context.push('/booking-history'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
