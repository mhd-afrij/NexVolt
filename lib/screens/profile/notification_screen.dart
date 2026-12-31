import 'package:flutter/material.dart';

import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/app_notification_model.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key, required this.repository});

  final AppRepository repository;

  IconData _iconForType(String type) {
    switch (type) {
      case 'session':
        return Icons.bolt_rounded;
      case 'payment':
        return Icons.payments_outlined;
      case 'promo':
        return Icons.local_offer_outlined;
      case 'system':
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _colorForType(String type, ColorScheme scheme) {
    switch (type) {
      case 'session':
        return NexvoltColors.success;
      case 'payment':
        return NexvoltColors.info;
      case 'promo':
        return NexvoltColors.warning;
      case 'system':
      default:
        return scheme.primary;
    }
  }

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return local.toString().substring(0, 16);
  }

  Future<void> _markRead(
    BuildContext context,
    AppNotificationModel item,
  ) async {
    if (item.isRead) return;
    try {
      await repository.markNotificationRead(item.notificationId);
    } catch (_) {
      if (!context.mounted) return;
      ShadToast.show(
        context,
        title: 'Could not mark notification as read',
        variant: ShadVariant.destructive,
      );
    }
  }

  Future<void> _markAllRead(
    BuildContext context,
    List<AppNotificationModel> unread,
  ) async {
    try {
      for (final item in unread) {
        await repository.markNotificationRead(item.notificationId);
      }
      if (!context.mounted) return;
      ShadToast.show(
        context,
        title: 'All notifications marked as read',
        variant: ShadVariant.success,
      );
    } catch (_) {
      if (!context.mounted) return;
      ShadToast.show(
        context,
        title: 'Failed to update notifications',
        variant: ShadVariant.destructive,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<List<AppNotificationModel>>(
      stream: repository.watchNotifications(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <AppNotificationModel>[];
        final unread = items
            .where((n) => !n.isRead)
            .toList(growable: false);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              if (unread.isNotEmpty)
                TextButton(
                  onPressed: () => _markAllRead(context, unread),
                  child: const Text('Mark all read'),
                ),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: EmptyStateView(
                      icon: Icons.error_outline_rounded,
                      title: 'Unable to load notifications',
                      subtitle: 'Check your connection and try again.',
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: EmptyStateView(
                      icon: Icons.notifications_none_rounded,
                      title: 'No notifications yet',
                      subtitle:
                          'Charging updates, booking alerts, and offers will appear here.',
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final accent = _colorForType(item.type, scheme);
                  return AppCard(
                    borderColor: item.isRead
                        ? null
                        : NexvoltColors.primary.withValues(alpha: 0.45),
                    onTap: () => _markRead(context, item),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Icon(
                            _iconForType(item.type),
                            color: accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: item.isRead
                                                ? FontWeight.w500
                                                : FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  if (!item.isRead) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: NexvoltColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (item.message.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  item.message,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                _formatTimestamp(item.createdAt),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
