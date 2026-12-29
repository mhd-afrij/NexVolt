import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/local_auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _arcProgress;
  late final Animation<double> _boltReveal;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<Offset> _wordmarkSlide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _arcProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
    );

    _boltReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.22, 0.78, curve: Curves.easeOutQuart),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.42, 0.92, curve: Curves.easeOut),
    );

    _wordmarkSlide =
        Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.42, 0.92, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();

    final isSignedIn = LocalAuthService.isSignedIn;

    Future.delayed(Duration(seconds: isSignedIn ? 1 : 4), () {
      if (!mounted) return;

      if (isSignedIn) {
        context.go('/auth-check');
        return;
      }

      context.go('/welcome');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.value < 1.0) {
      _controller.value = 1.0;
    }

    return Scaffold(
      backgroundColor: AppColors.voidBase,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 136,
                    height: 136,
                    child: CustomPaint(
                      painter: _ConduitGaugePainter(
                        arcProgress: _arcProgress.value,
                        boltProgress: _boltReveal.value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SlideTransition(
                    position: _wordmarkSlide,
                    child: FadeTransition(
                      opacity: _wordmarkOpacity,
                      child: Column(
                        children: [
                          const Text(
                            'NexVolt',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Power your journey',
                            style: TextStyle(
                              fontFamily: 'Public Sans',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: 148,
                            height: 2,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: _arcProgress.value,
                                backgroundColor: AppColors.surfaceContainerHigh,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ConduitGaugePainter extends CustomPainter {
  const _ConduitGaugePainter({
    required this.arcProgress,
    required this.boltProgress,
  });

  final double arcProgress;
  final double boltProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;

    // Outer precision track
    final trackPaint = Paint()
      ..color = AppColors.outlineVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius, trackPaint);

    // 24 radial instrument ticks
    final tickPaint = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    const tickCount = 24;
    for (var i = 0; i < tickCount; i++) {
      final angle = (2 * math.pi * i) / tickCount - math.pi / 2;
      final isMajor = i % 6 == 0;
      final inner = radius - (isMajor ? 9 : 5);
      final outer = radius - 2;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        tickPaint,
      );
    }

    // Swept voltage arc
    if (arcProgress > 0) {
      final arcRect = Rect.fromCircle(center: center, radius: radius);
      final sweep = 2 * math.pi * arcProgress;

      final glowPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.18 * arcProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, glowPaint);

      final arcPaint = Paint()
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 1.5 * math.pi,
          colors: [AppColors.secondary, AppColors.primary],
        ).createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, arcPaint);
    }

    // Inner core plate
    final corePaint = Paint()
      ..color = AppColors.surfaceContainerLow
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.66, corePaint);

    // Crisp geometric vector bolt
    if (boltProgress > 0) {
      final s = radius * 0.42 * (0.85 + 0.15 * boltProgress);
      final boltPath = Path()
        ..moveTo(center.dx + s * 0.14, center.dy - s * 1.0)
        ..lineTo(center.dx - s * 0.56, center.dy + s * 0.08)
        ..lineTo(center.dx - s * 0.04, center.dy + s * 0.08)
        ..lineTo(center.dx - s * 0.18, center.dy + s * 1.0)
        ..lineTo(center.dx + s * 0.56, center.dy - s * 0.10)
        ..lineTo(center.dx + s * 0.04, center.dy - s * 0.10)
        ..close();

      final boltPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: boltProgress)
        ..style = PaintingStyle.fill;
      canvas.drawPath(boltPath, boltPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConduitGaugePainter oldDelegate) {
    return oldDelegate.arcProgress != arcProgress ||
        oldDelegate.boltProgress != boltProgress;
  }
}
