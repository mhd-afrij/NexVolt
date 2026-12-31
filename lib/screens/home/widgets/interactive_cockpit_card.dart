import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_tokens.dart';

class InteractiveCockpitCard extends StatefulWidget {
  const InteractiveCockpitCard({
    super.key,
    required this.child,
    this.onTap,
    this.semanticsLabel,
    this.padding = const EdgeInsets.all(AppSpacing.md + 2),
    this.radius = AppRadius.lg,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  State<InteractiveCockpitCard> createState() => _InteractiveCockpitCardState();
}

class _InteractiveCockpitCardState extends State<InteractiveCockpitCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(widget.radius);

    Widget surface = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: isLight
                ? Colors.white.withValues(alpha: 0.72)
                : AppColors.surface.withValues(alpha: 0.78),
            borderRadius: borderRadius,
            border: Border.all(
              color: isLight
                  ? Colors.white.withValues(alpha: 0.90)
                  : (widget.borderColor ?? AppColors.border),
            ),
            boxShadow: isLight
                ? AppShadows.cardLight
                : (widget.boxShadow ??
                      [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: widget.onTap == null
                ? Padding(padding: widget.padding, child: widget.child)
                : InkWell(
                    onTap: widget.onTap,
                    onHighlightChanged: (active) {
                      if (_pressed != active) {
                        setState(() => _pressed = active);
                      }
                    },
                    borderRadius: borderRadius,
                    splashColor: theme.colorScheme.primary.withValues(
                      alpha: 0.10,
                    ),
                    highlightColor: theme.colorScheme.primary.withValues(
                      alpha: 0.05,
                    ),
                    child: Padding(padding: widget.padding, child: widget.child),
                  ),
          ),
        ),
      ),
    );

    if (widget.onTap != null && !disableAnimations) {
      surface = AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: surface,
      );
    }

    if (widget.semanticsLabel != null) {
      return Semantics(
        button: widget.onTap != null,
        label: widget.semanticsLabel,
        child: surface,
      );
    }

    return surface;
  }
}
