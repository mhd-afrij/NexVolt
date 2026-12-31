import 'package:flutter/material.dart';

import '../core/theme/app_tokens.dart';
import 'nexvolt_ui.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.title,
    this.subtitle,
    this.statusLabel,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? statusLabel;
  final VoidCallback? onTap;

  Color _statusColor(String label) {
    switch (label.trim().toLowerCase()) {
      case 'reserved':
      case 'upcoming':
        return NexvoltColors.info;
      case 'completed':
      case 'paid':
      case 'confirmed':
        return NexvoltColors.success;
      case 'cancelled':
      case 'failed':
        return NexvoltColors.error;
      default:
        return NexvoltColors.success;
    }
  }

  String _formatStatus(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm + 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.45,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                Icons.ev_station_rounded,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
            if (statusLabel != null && statusLabel!.isNotEmpty)
              StatusBadge(
                label: _formatStatus(statusLabel!),
                color: _statusColor(statusLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
