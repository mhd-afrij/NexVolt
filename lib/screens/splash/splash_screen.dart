import 'dart:async';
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
  static const int _totalMs = 1500;

  late final AnimationController _controller;
  Timer? _navigationTimer;

  late final Animation<double> _outerRingOpacity;
  late final Animation<double> _arcProgress;
  late final Animation<double> _coreOpacity;
  late final Animation<double> _boltTrace;
  late final Animation<double> _boltScale;
  late final Animation<double> _boltFillOpacity;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _wordmarkOffsetY;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _progressFill;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );

    // 0–300ms: outer ring fades in.
    _outerRingOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 300 / _totalMs, curve: Curves.easeOut),
    );

    // 200–1000ms: voltage arc sweeps 360° clockwise, ease-out cubic.
    _arcProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        200 / _totalMs,
        1000 / _totalMs,
        curve: Curves.easeOutCubic,
      ),
    );

    // 500–800ms: inner core plate fades in.
    _coreOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        500 / _totalMs,
        800 / _totalMs,
        curve: Curves.easeOut,
      ),
    );

    // 650–1100ms: bolt outline draws itself in (ease-out quart) + 90% -> 100% overshoot (ease-out back).
    _boltTrace = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        650 / _totalMs,
        1100 / _totalMs,
        curve: Curves.easeOutQuart,
      ),
    );
    _boltScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          650 / _totalMs,
          1100 / _totalMs,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    // 1050–1250ms: bolt fills with solid primary emerald.
    _boltFillOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        1050 / _totalMs,
        1250 / _totalMs,
        curve: Curves.easeOut,
      ),
    );

    // 1000–1300ms: wordmark fades in while rising 12px into place.
    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        1000 / _totalMs,
        1300 / _totalMs,
        curve: Curves.easeOutCubic,
      ),
    );
    _wordmarkOffsetY = Tween<double>(begin: 12.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          1000 / _totalMs,
          1300 / _totalMs,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    // 1150–1400ms: tagline fades in.
    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        1150 / _totalMs,
        1400 / _totalMs,
        curve: Curves.easeOut,
      ),
    );

    // 1050–1450ms: progress bar fills 0% to 100%, ease-out cubic.
    _progressFill = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        1050 / _totalMs,
        1450 / _totalMs,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();
    _resolveAndNavigate();
  }

  Future<void> _resolveAndNavigate() async {
    final stopwatch = Stopwatch()..start();
    final bool isSignedIn = await LocalAuthService.restoreSession();
    final bool hasVehicle =
        isSignedIn ? await LocalAuthService.hasVehicle() : false;

    final targetMs = isSignedIn ? 1800 : 4000;
    final remainingMs = (targetMs - stopwatch.elapsedMilliseconds).clamp(
      0,
      targetMs,
    );
    _navigationTimer = Timer(
      Duration(milliseconds: remainingMs),
      () {
        if (!mounted) return;
        if (isSignedIn) {
          context.go(hasVehicle ? '/home' : '/vehicle-setup');
        } else {
          context.go('/welcome');
        }
      },
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final elapsedMs = _controller.value * _totalMs;

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 136,
                    height: 136,
                    child: CustomPaint(
                      painter: _ConduitGaugePainter(
                        elapsedMs: elapsedMs,
                        outerRingOpacity: _outerRingOpacity.value,
                        arcProgress: _arcProgress.value,
                        coreOpacity: _coreOpacity.value,
                        boltTrace: _boltTrace.value,
                        boltScale: _boltScale.value,
                        boltFillOpacity: _boltFillOpacity.value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Transform.translate(
                    offset: Offset(0, _wordmarkOffsetY.value),
                    child: Opacity(
                      opacity: _wordmarkOpacity.value.clamp(0.0, 1.0),
                      child: const Text(
                        'NexVolt',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Opacity(
                    opacity: _taglineOpacity.value.clamp(0.0, 1.0),
                    child: const Text(
                      'Power your journey',
                      style: TextStyle(
                        fontFamily: 'Public Sans',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: 148,
                    height: 2,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: Stack(
                        children: [
                          Container(color: AppColors.elevated),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: _progressFill.value.clamp(0.0, 1.0),
                            child: Container(color: AppColors.primary),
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
    required this.elapsedMs,
    required this.outerRingOpacity,
    required this.arcProgress,
    required this.coreOpacity,
    required this.boltTrace,
    required this.boltScale,
    required this.boltFillOpacity,
  });

  final double elapsedMs;
  final double outerRingOpacity;
  final double arcProgress;
  final double coreOpacity;
  final double boltTrace;
  final double boltScale;
  final double boltFillOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;

    // 1. Thin outer ring (1.5px), fades in 0–300ms.
    if (outerRingOpacity > 0) {
      final trackPaint = Paint()
        ..color = AppColors.elevated.withValues(
          alpha: outerRingOpacity.clamp(0.0, 1.0),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(center, radius, trackPaint);
    }

    // 2. 24 radial ticks: 150–626ms, each starting 12ms apart, fading over 200ms.
    const tickCount = 24;
    for (var i = 0; i < tickCount; i++) {
      final startMs = 150.0 + i * 12.0;
      final tickAlpha = ((elapsedMs - startMs) / 200.0).clamp(0.0, 1.0);
      if (tickAlpha <= 0) continue;

      final angle = (2 * math.pi * i) / tickCount - math.pi / 2;
      final isMajor = i % 6 == 0;
      final inner = radius - (isMajor ? 9 : 5);
      final outer = radius - 2;

      final tickPaint = Paint()
        ..color = (isMajor ? AppColors.secondaryText : AppColors.mutedText)
            .withValues(alpha: tickAlpha)
        ..strokeWidth = isMajor ? 1.4 : 1.1
        ..strokeCap = StrokeCap.round;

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

    // 3. Swept voltage arc (200–1000ms) with soft blurred glow underneath.
    if (arcProgress > 0) {
      final arcRect = Rect.fromCircle(center: center, radius: radius);
      final sweep = 2 * math.pi * arcProgress.clamp(0.0, 1.0);

      final glowPaint = Paint()
        ..color = AppColors.primary.withValues(
          alpha: 0.22 * arcProgress.clamp(0.0, 1.0),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, glowPaint);

      final arcPaint = Paint()
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 1.5 * math.pi,
          colors: [AppColors.accent, AppColors.primary],
        ).createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, arcPaint);
    }

    // 4. Inner core plate at 66% of ring radius (500–800ms).
    if (coreOpacity > 0) {
      final corePaint = Paint()
        ..color = AppColors.surface.withValues(
          alpha: coreOpacity.clamp(0.0, 1.0),
        )
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius * 0.66, corePaint);
    }

    // 5. Geometric angular lightning bolt: trace 650–1100ms, pop 90%->100%, fill 1050–1250ms.
    if (boltTrace > 0 || boltFillOpacity > 0) {
      final s = radius * 0.42 * boltScale;
      final boltPath = Path()
        ..moveTo(center.dx + s * 0.14, center.dy - s * 1.0)
        ..lineTo(center.dx - s * 0.56, center.dy + s * 0.08)
        ..lineTo(center.dx - s * 0.04, center.dy + s * 0.08)
        ..lineTo(center.dx - s * 0.18, center.dy + s * 1.0)
        ..lineTo(center.dx + s * 0.56, center.dy - s * 0.10)
        ..lineTo(center.dx + s * 0.04, center.dy - s * 0.10)
        ..close();

      if (boltTrace > 0 && boltFillOpacity < 1.0) {
        final tracePaint = Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.miter;
        for (final metric in boltPath.computeMetrics()) {
          final partial = metric.extractPath(
            0,
            metric.length * boltTrace.clamp(0.0, 1.0),
          );
          canvas.drawPath(partial, tracePaint);
        }
      }

      if (boltFillOpacity > 0) {
        final fillPaint = Paint()
          ..color = AppColors.primary.withValues(
            alpha: boltFillOpacity.clamp(0.0, 1.0),
          )
          ..style = PaintingStyle.fill;
        canvas.drawPath(boltPath, fillPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConduitGaugePainter oldDelegate) {
    return oldDelegate.elapsedMs != elapsedMs ||
        oldDelegate.outerRingOpacity != outerRingOpacity ||
        oldDelegate.arcProgress != arcProgress ||
        oldDelegate.coreOpacity != coreOpacity ||
        oldDelegate.boltTrace != boltTrace ||
        oldDelegate.boltScale != boltScale ||
        oldDelegate.boltFillOpacity != boltFillOpacity;
  }
}
