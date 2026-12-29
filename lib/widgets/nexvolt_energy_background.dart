import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Reusable, battery-conscious futuristic EV energy background.
///
/// Renders concentric counter-rotating technical rings, an orbital emerald
/// conduit arc, occasional electric light pulses, breathing radial glow, and
/// sparse floating energy particles in the upper-right hero zone.
/// Wrapped in a [RepaintBoundary] so foreground UI never repaints on ticks.
class NexVoltEnergyBackground extends StatefulWidget {
  const NexVoltEnergyBackground({
    super.key,
    this.entranceProgress = 1.0,
  });

  /// Optional 0..1 reveal multiplier when coordinated with a screen entrance.
  final double entranceProgress;

  @override
  State<NexVoltEnergyBackground> createState() =>
      _NexVoltEnergyBackgroundState();
}

class _NexVoltEnergyBackgroundState extends State<NexVoltEnergyBackground>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _pulseController;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    // Primary orbital cycle (16s) for smooth, unhurried instrument rotation.
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
    // Secondary cycle (7s) for breathing glow, particle drift, and periodic orbit pulse.
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations == _reducedMotion &&
        (_orbitController.isAnimating || disableAnimations)) {
      return;
    }
    _reducedMotion = disableAnimations;
    if (_reducedMotion) {
      _orbitController.stop();
      _pulseController.stop();
    } else {
      if (!_orbitController.isAnimating) _orbitController.repeat();
      if (!_pulseController.isAnimating) _pulseController.repeat();
    }
  }

  @override
  void dispose() {
    _orbitController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ColoredBox(
        color: AppColors.background,
        child: AnimatedBuilder(
          animation: Listenable.merge([_orbitController, _pulseController]),
          builder: (context, _) {
            return CustomPaint(
              painter: _NexVoltEnergyPainter(
                entrance: widget.entranceProgress,
                orbitPhase: _reducedMotion ? 0.12 : _orbitController.value,
                pulsePhase: _reducedMotion ? 0.35 : _pulseController.value,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _EnergyParticleSeed {
  const _EnergyParticleSeed({
    required this.xFactor,
    required this.yFactor,
    required this.radius,
    required this.speed,
    required this.phaseOffset,
    required this.maxAlpha,
  });

  final double xFactor;
  final double yFactor;
  final double radius;
  final double speed;
  final double phaseOffset;
  final double maxAlpha;
}

class _NexVoltEnergyPainter extends CustomPainter {
  _NexVoltEnergyPainter({
    required this.entrance,
    required this.orbitPhase,
    required this.pulsePhase,
  });

  final double entrance;
  final double orbitPhase;
  final double pulsePhase;

  // Pre-computed sparse particle seeds (upper-right hero region) to avoid
  // runtime allocations and keep visual clutter low.
  static const List<_EnergyParticleSeed> _particles = [
    _EnergyParticleSeed(
      xFactor: 0.62,
      yFactor: 0.14,
      radius: 1.4,
      speed: 1.0,
      phaseOffset: 0.08,
      maxAlpha: 0.42,
    ),
    _EnergyParticleSeed(
      xFactor: 0.84,
      yFactor: 0.19,
      radius: 1.8,
      speed: 0.8,
      phaseOffset: 0.34,
      maxAlpha: 0.36,
    ),
    _EnergyParticleSeed(
      xFactor: 0.71,
      yFactor: 0.31,
      radius: 1.2,
      speed: 1.15,
      phaseOffset: 0.59,
      maxAlpha: 0.38,
    ),
    _EnergyParticleSeed(
      xFactor: 0.91,
      yFactor: 0.36,
      radius: 1.6,
      speed: 0.9,
      phaseOffset: 0.77,
      maxAlpha: 0.32,
    ),
    _EnergyParticleSeed(
      xFactor: 0.54,
      yFactor: 0.25,
      radius: 1.3,
      speed: 1.05,
      phaseOffset: 0.91,
      maxAlpha: 0.28,
    ),
    _EnergyParticleSeed(
      xFactor: 0.79,
      yFactor: 0.42,
      radius: 1.5,
      speed: 0.85,
      phaseOffset: 0.46,
      maxAlpha: 0.34,
    ),
  ];

  // Reusable Paint instances to minimize GC pressure during continuous frames.
  final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _tickPaint = Paint()..strokeCap = StrokeCap.round;
  final Paint _arcPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _glowPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
  final Paint _dotPaint = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (entrance <= 0 || size.isEmpty) return;

    // Responsive upper-right focal point across portrait/tablet viewports.
    final isWide = size.width > 600;
    final center = Offset(
      size.width * (isWide ? 0.76 : 0.78),
      size.height * (isWide ? 0.30 : 0.24),
    );
    final baseDim = math.min(size.width, size.height);
    final outerRadius = (baseDim * (isWide ? 0.38 : 0.44)).clamp(120.0, 290.0);

    final orbitAngle = orbitPhase * math.pi * 2;
    final breath = 0.5 + 0.5 * math.sin(pulsePhase * math.pi * 2);

    // 1. Soft breathing emerald radial glow
    _dotPaint
      ..maskFilter = null
      ..shader = RadialGradient(
        colors: [
          AppColors.primary.withValues(alpha: (0.10 + 0.06 * breath) * entrance),
          AppColors.surface.withValues(alpha: 0.08 * entrance),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius * 1.48));
    canvas.drawCircle(center, outerRadius * 1.48, _dotPaint);
    _dotPaint.shader = null;

    // 2. Concentric precision hairline rings
    _ringPaint
      ..strokeWidth = 1.0
      ..color = AppColors.white.withValues(alpha: 0.07 * entrance);
    canvas.drawCircle(center, outerRadius, _ringPaint);
    canvas.drawCircle(center, outerRadius * 0.72, _ringPaint);
    canvas.drawCircle(center, outerRadius * 0.42, _ringPaint);

    // 3. Slowly rotating outer dashed technical ring (clockwise)
    _drawSegmentedRing(
      canvas: canvas,
      center: center,
      radius: outerRadius * 1.12,
      segments: 12,
      fillRatio: 0.35,
      angleOffset: orbitAngle * 0.5,
      strokeWidth: 1.0,
      color: AppColors.white.withValues(alpha: 0.08 * entrance),
    );

    // 4. Slowly rotating inner segmented telemetry ring (counter-clockwise)
    _drawSegmentedRing(
      canvas: canvas,
      center: center,
      radius: outerRadius * 0.57,
      segments: 6,
      fillRatio: 0.44,
      angleOffset: -orbitAngle * 0.75,
      strokeWidth: 1.2,
      color: AppColors.accent.withValues(alpha: 0.20 * entrance),
    );

    // 5. Active emerald orbit arc + head coordinates
    final orbitRadius = outerRadius * 0.86;
    final startAngle = -math.pi * 0.78 + orbitAngle;
    final sweepAngle = math.pi * 1.16 * entrance;
    final headAngle = startAngle + sweepAngle;

    // 6. Faint technical circular ticks with proximity illumination
    const tickCount = 36;
    for (var i = 0; i < tickCount; i++) {
      final angle = (i / tickCount) * math.pi * 2;
      final isMajor = i % 6 == 0;
      final innerR = outerRadius - (isMajor ? 10.0 : 5.0);

      final rawDiff = (angle - headAngle) % (math.pi * 2);
      final dist = rawDiff > math.pi ? (math.pi * 2) - rawDiff : rawDiff;
      final proximity = math.max(0.0, 1.0 - (dist / 0.52));

      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final p1 = Offset(center.dx + cosA * innerR, center.dy + sinA * innerR);
      final p2 = Offset(
        center.dx + cosA * outerRadius,
        center.dy + sinA * outerRadius,
      );

      final baseAlpha = isMajor ? 0.38 : 0.11;
      final alpha = ((baseAlpha + 0.52 * proximity) * entrance).clamp(0.0, 1.0);
      _tickPaint
        ..strokeWidth = (isMajor ? 1.4 : 1.0) + 0.7 * proximity
        ..color = Color.lerp(
          isMajor ? AppColors.accent : AppColors.white,
          AppColors.mint,
          proximity,
        )!
            .withValues(alpha: alpha);
      canvas.drawLine(p1, p2, _tickPaint);
    }

    // 7. Neon-green orbit arc + subtle electric light pulse along the orbit
    final orbitRect = Rect.fromCircle(center: center, radius: orbitRadius);
    _glowPaint
      ..strokeWidth = 6.5
      ..color = AppColors.primary.withValues(alpha: 0.28 * entrance);
    canvas.drawArc(orbitRect, startAngle, sweepAngle, false, _glowPaint);

    _arcPaint
      ..strokeWidth = 2.3
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 1.18,
        transform: GradientRotation(startAngle),
        colors: const [
          Color(0x0000E676),
          AppColors.accent,
          AppColors.primary,
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(orbitRect);
    canvas.drawArc(orbitRect, startAngle, sweepAngle, false, _arcPaint);
    _arcPaint.shader = null;

    // Occasional subtle electric light pulse travelling along the orbit arc
    // Fires smoothly during the 0.15..0.55 window of each 7s pulse cycle.
    if (pulsePhase >= 0.15 && pulsePhase <= 0.55) {
      final t = (pulsePhase - 0.15) / 0.40;
      final pulseEnvelope = math.sin(t * math.pi); // smooth 0 -> 1 -> 0
      final pulseStart = startAngle + sweepAngle * (t * 0.78);
      final pulseSweep = sweepAngle * 0.20;
      _glowPaint
        ..strokeWidth = 5.0
        ..color = AppColors.mint.withValues(alpha: 0.42 * pulseEnvelope * entrance);
      canvas.drawArc(orbitRect, pulseStart, pulseSweep, false, _glowPaint);

      _arcPaint
        ..strokeWidth = 2.6
        ..color = AppColors.mint.withValues(alpha: 0.85 * pulseEnvelope * entrance);
      canvas.drawArc(orbitRect, pulseStart, pulseSweep, false, _arcPaint);
    }

    // Active terminal node at orbit head
    final headOffset = Offset(
      center.dx + math.cos(headAngle) * orbitRadius,
      center.dy + math.sin(headAngle) * orbitRadius,
    );
    _dotPaint
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..color = AppColors.primary.withValues(alpha: 0.24 * entrance);
    canvas.drawCircle(headOffset, 7.0 + 2.0 * breath, _dotPaint);

    _dotPaint
      ..maskFilter = null
      ..color = AppColors.mint.withValues(alpha: entrance);
    canvas.drawCircle(headOffset, 3.8, _dotPaint);

    // 8. Tiny floating green energy particles in the upper-right energy field
    for (final p in _particles) {
      final drift = (pulsePhase * p.speed + p.phaseOffset) % 1.0;
      final fade = math.sin(drift * math.pi); // smooth appear & fade out
      final px = size.width * p.xFactor + math.sin(drift * math.pi * 2) * 5.0;
      final py = size.height * p.yFactor - drift * 22.0;

      _dotPaint
        ..maskFilter = null
        ..color = AppColors.mint.withValues(
          alpha: (p.maxAlpha * fade * entrance).clamp(0.0, 1.0),
        );
      canvas.drawCircle(Offset(px, py), p.radius, _dotPaint);
    }

    // 9. Subtle horizon rule separating upper energy field from lower UI copy
    final horizonY = size.height * (isWide ? 0.56 : 0.54);
    _tickPaint
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          AppColors.white.withValues(alpha: (0.06 + 0.04 * breath) * entrance),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, horizonY, size.width, 1));
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      _tickPaint,
    );
    _tickPaint.shader = null;
  }

  void _drawSegmentedRing({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required int segments,
    required double fillRatio,
    required double angleOffset,
    required double strokeWidth,
    required Color color,
  }) {
    final step = (math.pi * 2) / segments;
    final sweep = step * fillRatio;
    final rect = Rect.fromCircle(center: center, radius: radius);
    _ringPaint
      ..strokeWidth = strokeWidth
      ..color = color;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, angleOffset + i * step, sweep, false, _ringPaint);
    }
  }

  @override
  bool shouldRepaint(_NexVoltEnergyPainter oldDelegate) =>
      oldDelegate.entrance != entrance ||
      oldDelegate.orbitPhase != orbitPhase ||
      oldDelegate.pulsePhase != pulsePhase;
}
