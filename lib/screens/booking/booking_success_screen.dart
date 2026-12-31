import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../widgets/nexvolt_ui.dart';

class BookingSuccessScreen extends StatelessWidget {
  const BookingSuccessScreen({super.key, this.bookingExtra});

  final Map<String, dynamic>? bookingExtra;

  String _formatDateTime(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stationName = bookingExtra?['stationName'] as String?;
    final scheduledAt = bookingExtra?['scheduledAt'] as DateTime?;
    final amountLkr = (bookingExtra?['amountLkr'] as num?)?.toDouble();
    final chargerType = bookingExtra?['chargerType'] as String?;
    final paymentMethodLabel = bookingExtra?['paymentMethodLabel'] as String?;

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Confirmed')),
      body: ResponsiveContentContainer(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  size: 72,
                  color: NexvoltColors.success,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Your charging slot is reserved.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'You can start charging by scanning the QR code at the station.',
                  textAlign: TextAlign.center,
                ),
                if (stationName != null ||
                    scheduledAt != null ||
                    amountLkr != null ||
                    paymentMethodLabel != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (stationName != null)
                          _ReceiptRow(label: 'Station', value: stationName),
                        if (scheduledAt != null)
                          _ReceiptRow(
                            label: 'Scheduled',
                            value: _formatDateTime(scheduledAt),
                          ),
                        if (chargerType != null)
                          _ReceiptRow(label: 'Connector', value: chargerType),
                        if (paymentMethodLabel != null)
                          _ReceiptRow(
                            label: 'Payment',
                            value: paymentMethodLabel,
                          ),
                        if (amountLkr != null)
                          _ReceiptRow(
                            label: 'Amount',
                            value: 'LKR ${amountLkr.toStringAsFixed(0)}',
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.push('/scan'),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan QR to Start'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.push('/booking-history'),
                    child: const Text('View Booking History'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => context.go('/home'),
                    child: const Text('Back to Home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
