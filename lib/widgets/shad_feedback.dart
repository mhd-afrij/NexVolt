import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/theme/text_styles.dart';
import 'glass_components.dart';

/// Semantic variants for NexVolt's shadcn-inspired feedback components.
enum ShadVariant {
  defaultNeutral,
  success,
  warning,
  destructive,
  info,
}

class _ShadPalette {
  const _ShadPalette({
    required this.accent,
    required this.background,
    required this.border,
    required this.icon,
  });

  final Color accent;
  final Color background;
  final Color border;
  final IconData icon;

  factory _ShadPalette.of(ShadVariant variant) {
    switch (variant) {
      case ShadVariant.success:
        return _ShadPalette(
          accent: AppColors.primary,
          background: AppColors.surface,
          border: AppColors.primary.withValues(alpha: 0.45),
          icon: Icons.check_circle_rounded,
        );
      case ShadVariant.warning:
        return _ShadPalette(
          accent: AppColors.warning,
          background: AppColors.surface,
          border: AppColors.warning.withValues(alpha: 0.45),
          icon: Icons.warning_amber_rounded,
        );
      case ShadVariant.destructive:
        return _ShadPalette(
          accent: AppColors.error,
          background: AppColors.surface,
          border: AppColors.error.withValues(alpha: 0.5),
          icon: Icons.error_outline_rounded,
        );
      case ShadVariant.info:
        return _ShadPalette(
          accent: AppColors.mint,
          background: AppColors.surface,
          border: AppColors.accent.withValues(alpha: 0.4),
          icon: Icons.info_outline_rounded,
        );
      case ShadVariant.defaultNeutral:
        return const _ShadPalette(
          accent: AppColors.secondaryText,
          background: AppColors.surface,
          border: AppColors.border,
          icon: Icons.notifications_none_rounded,
        );
    }
  }
}

/// Floating shadcn-style toast rendered via [ScaffoldMessenger].
class ShadToast {
  ShadToast._();

  static void show(
    BuildContext context, {
    required String title,
    String? description,
    ShadVariant variant = ShadVariant.defaultNeutral,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    showWithMessenger(
      messenger,
      title: title,
      description: description,
      variant: variant,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showWithMessenger(
    ScaffoldMessengerState messenger, {
    required String title,
    String? description,
    ShadVariant variant = ShadVariant.defaultNeutral,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final palette = _ShadPalette.of(variant);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          duration: duration,
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          padding: EdgeInsets.zero,
          content: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            decoration: BoxDecoration(
              color: palette.background.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: palette.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(palette.icon, size: 16, color: palette.accent),
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.body(
                          color: AppColors.white,
                          size: 13.5,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (description != null && description.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            description,
                            style: AppTextStyles.caption(
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: () {
                      messenger.hideCurrentSnackBar();
                      onAction();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: palette.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      actionLabel,
                      style: AppTextStyles.caption(color: palette.accent)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                IconButton(
                  onPressed: () => messenger.hideCurrentSnackBar(),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.mutedText,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  tooltip: 'Dismiss',
                ),
              ],
            ),
          ),
        ),
      );
  }
}

/// Inline shadcn-style alert callout banner.
class ShadAlert extends StatelessWidget {
  const ShadAlert({
    super.key,
    required this.title,
    this.description,
    this.variant = ShadVariant.info,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? description;
  final ShadVariant variant;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = _ShadPalette.of(variant);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon ?? palette.icon,
              size: 18,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTextStyles.body(
                    color: AppColors.white,
                    size: 13.5,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                if (description != null && description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description!,
                    style: AppTextStyles.caption(
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: AppSpacing.sm),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: palette.accent,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                actionLabel!,
                style: AppTextStyles.caption(color: palette.accent)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shadcn-inspired modal alert/confirmation dialog in Black Glass styling.
class ShadAlertDialog {
  ShadAlertDialog._();

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    String? description,
    Widget? content,
    String cancelLabel = 'Cancel',
    String? confirmLabel,
    bool destructive = false,
    VoidCallback? onConfirm,
    bool showCancel = true,
  }) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(
            color: destructive
                ? AppColors.error.withValues(alpha: 0.4)
                : AppColors.border,
          ),
        ),
        titlePadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xs,
        ),
        contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        title: Text(
          title,
          style: AppTextStyles.h3(color: AppColors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (description != null && description.trim().isNotEmpty)
              Text(
                description,
                style: AppTextStyles.body(
                  color: AppColors.secondaryText,
                  size: 13.5,
                ),
              ),
            if (content != null) ...[
              if (description != null && description.trim().isNotEmpty)
                const SizedBox(height: AppSpacing.md),
              content,
            ],
          ],
        ),
        actions: [
          if (showCancel)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.secondaryText,
              ),
              child: Text(cancelLabel),
            ),
          if (confirmLabel != null)
            destructive
                ? FilledButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true as T?);
                      onConfirm?.call();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: Text(confirmLabel),
                  )
                : PrimaryGlowButton(
                    label: confirmLabel,
                    fullWidth: false,
                    height: 42,
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true as T?);
                      onConfirm?.call();
                    },
                  ),
        ],
      ),
    );
  }
}

/// Compact shadcn-style verified / status badge pairing icon and label.
class ShadVerifiedBadge extends StatelessWidget {
  const ShadVerifiedBadge({
    super.key,
    this.label = 'Verified',
    this.variant = ShadVariant.success,
    this.icon,
  });

  final String label;
  final ShadVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = _ShadPalette.of(variant);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon ?? Icons.verified_rounded,
            size: 13,
            color: palette.accent,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption(color: palette.accent).copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
