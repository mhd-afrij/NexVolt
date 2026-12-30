import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';

class ChargingCompleteScreen extends StatelessWidget {
  const ChargingCompleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                  const SizedBox(height: AppSpacing.sm),
                  const DataAvailabilityBadge(
                    state: DataAvailabilityState.demo,
                    detail:
                        'Sample receipt values — OCPP & payment gateway not connected',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _SummaryRow(
                    label: 'Energy Delivered',
                    value: '14.2 kWh',
                  ),
                  const Divider(height: AppSpacing.lg),
                  const _SummaryRow(label: 'Total Cost', value: 'LKR 966'),
                  const Divider(height: AppSpacing.lg),
                  const _SummaryRow(label: 'Duration', value: '42 minutes'),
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
