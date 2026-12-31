import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/theme/text_styles.dart';

/// Black-glass "Continue with Google" button matching NexVolt's auth UI.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Continue with Google',
  });

  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark
        ? AppColors.white
        : Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          backgroundColor: isDark
              ? AppColors.surface.withValues(alpha: 0.8)
              : Colors.white.withValues(alpha: 0.82),
          side: BorderSide(
            color: isDark ? AppColors.border : Theme.of(context).dividerColor,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CustomPaint(painter: _GoogleMarkPainter()),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button(color: fg),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.18
      ..strokeCap = StrokeCap.butt;

    // Red top-left arc
    stroke.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, stroke);

    // Yellow left arc
    stroke.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.4, 1.35, false, stroke);

    // Green bottom arc
    stroke.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.72, false, stroke);

    // Blue right arc + crossbar
    stroke.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.1, 0.85, false, stroke);
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius * 1.02, center.dy),
      stroke..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
