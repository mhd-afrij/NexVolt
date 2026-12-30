import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';

class ChargingProgressScreen extends StatefulWidget {
  const ChargingProgressScreen({super.key});

  @override
  State<ChargingProgressScreen> createState() => _ChargingProgressScreenState();
}

class _ChargingProgressScreenState extends State<ChargingProgressScreen> {
  double _progress = 0.56;

  void _boost() {
    setState(() {
      _progress = (_progress + 0.1).clamp(0.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final percentage = (_progress * 100).round();
    final energyKwh = (percentage * 0.155).toStringAsFixed(1);
    final estCost = (percentage * 12).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Charging Session')),
      body: ResponsiveContentContainer(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            GlassCard(
              glow: true,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Battery: $percentage%',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const DataAvailabilityBadge(
                        state: DataAvailabilityState.demo,
                        detail:
                            'Simulated telemetry — OCPP charger backend not connected',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Simulated telemetry — OCPP charger backend not connected',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ChargingProgressRing(
                    progress: _progress,
                    centerLabel: '$percentage%',
                    subtitle: 'DC Fast Charge',
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricBox(
                          label: 'Energy',
                          value: '$energyKwh kWh',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _MetricBox(
                          label: 'Est. Cost',
                          value: 'LKR $estCost',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryGlowButton(
              label: 'Refresh Progress',
              icon: Icons.bolt_rounded,
              onPressed: _boost,
            ),
            const SizedBox(height: AppSpacing.md),
            SecondaryGlassButton(
              label: 'Stop Charging',
              icon: Icons.stop_circle_outlined,
              onPressed: () => context.push('/charging-complete'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.elevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
