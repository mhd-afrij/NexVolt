import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/data_availability.dart';
import '../../core/services/firestore_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/data_availability_badge.dart';
import '../../widgets/nexvolt_ui.dart';

class ChargingProgressScreen extends StatefulWidget {
  const ChargingProgressScreen({super.key, this.repository});

  final AppRepository? repository;

  @override
  State<ChargingProgressScreen> createState() => _ChargingProgressScreenState();
}

class _ChargingProgressScreenState extends State<ChargingProgressScreen>
    with SingleTickerProviderStateMixin {
  static const double _initialProgress = 0.56;
  static const double _tariffLkrPerKwh = 68.0;
  static const double _maxSessionKwh = 25.0;

  double _progress = _initialProgress;
  int _elapsedSeconds = 0;
  bool _isCompleting = false;
  bool _sessionSaved = false;

  Timer? _tickTimer;
  late final AnimationController _pulseController;
  StreamSubscription<dynamic>? _sessionSubscription;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _tickTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || _isCompleting) return;
      setState(() {
        _elapsedSeconds += 2;
        _progress = (_progress + 0.01).clamp(0.0, 1.0);
      });
      if (_progress >= 1.0) {
        _completeCharging();
      }
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _sessionSubscription?.cancel();
    _sessionSubscription = null;
    _pulseController.dispose();
    super.dispose();
  }

  double _finite(double value, [double fallback = 0.0]) =>
      value.isFinite ? value : fallback;

  Map<String, dynamic>? _routeExtras(BuildContext context) {
    try {
      final extra = GoRouterState.of(context).extra;
      return extra is Map<String, dynamic> ? extra : null;
    } catch (_) {
      return null;
    }
  }

  void _boost() {
    if (_isCompleting) return;
    setState(() {
      _progress = (_progress + 0.1).clamp(0.0, 1.0);
    });
    if (_progress >= 1.0) {
      _completeCharging();
    }
  }

  Future<void> _completeCharging() async {
    if (_isCompleting) return;
    _isCompleting = true;
    _tickTimer?.cancel();

    final extras = _routeExtras(context);
    final stationName =
        (extras?['stationName'] as String?)?.trim().isNotEmpty == true
            ? (extras!['stationName'] as String).trim()
            : 'NexVolt Fast Charger';
    final chargerId = (extras?['chargerId'] as String?)?.trim();

    final safeProgress = _finite(_progress, _initialProgress).clamp(0.0, 1.0);
    final deltaProgress = (safeProgress - _initialProgress).clamp(0.05, 1.0);
    final energyKwh = double.parse(
      (_finite(deltaProgress * _maxSessionKwh, 1.0)).toStringAsFixed(2),
    );
    final costLkr = (energyKwh * _tariffLkrPerKwh).round();
    final durationMinutes = (_elapsedSeconds / 60).ceil().clamp(1, 999);
    final finalPercent = (safeProgress * 100).round().clamp(0, 100);

    if (!_sessionSaved && widget.repository != null) {
      _sessionSaved = true;
      try {
        await widget.repository!.addChargingActivity(
          stationName: stationName,
          energyKwh: energyKwh,
        );
      } catch (_) {
        // Offline / local fallback already handled by repository.
      }
    }

    if (!mounted) return;
    context.push(
      '/charging-complete',
      extra: <String, dynamic>{
        'stationName': stationName,
        if (chargerId != null && chargerId.isNotEmpty) 'chargerId': chargerId,
        'energyKwh': energyKwh,
        'costLkr': costLkr,
        'durationMinutes': durationMinutes,
        'finalPercent': finalPercent,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final extras = _routeExtras(context);
    final stationName =
        (extras?['stationName'] as String?)?.trim().isNotEmpty == true
            ? (extras!['stationName'] as String).trim()
            : 'NexVolt Fast Charger';

    final safeProgress = _finite(_progress, _initialProgress).clamp(0.0, 1.0);
    final percentage = (safeProgress * 100).round();
    final energyKwhValue = _finite(
      (safeProgress - _initialProgress).clamp(0.05, 1.0) * _maxSessionKwh,
      1.0,
    );
    final energyKwh = energyKwhValue.toStringAsFixed(1);
    final estCost = (energyKwhValue * _tariffLkrPerKwh).round();
    final remainingKm = ((100 - percentage) * 1.8).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(stationName),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: DataAvailabilityBadge(
                state: DataAvailabilityState.demo,
                detail:
                    'Simulated telemetry — OCPP charger backend not connected',
              ),
            ),
          ),
        ],
      ),
      body: ResponsiveContentContainer(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Hero EV + glowing circular charging ring
            GlassCard(
              enableBlur: true,
              glow: true,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 110,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Image.asset(
                        'assets/vehicles/ev_sedan.jpg',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.electric_car_rounded,
                          size: 54,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FadeTransition(
                    opacity: Tween<double>(begin: 0.9, end: 1.0)
                        .animate(_pulseController),
                    child: ChargingProgressRing(
                      progress: safeProgress,
                      size: 168,
                      strokeWidth: 11,
                      centerLabel: '$percentage%',
                      subtitle: 'Charging',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Simulated telemetry — OCPP charger backend not connected',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // 2-column Bento row: Battery energy (emerald gradient) + Remaining metrics
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.primary.withValues(alpha: 0.22),
                                AppColors.primary.withValues(alpha: 0.72),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Battery energy',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? AppColors.white
                                          : const Color(0xFF0A120D),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                '$percentage%',
                                style: Theme.of(context).textTheme.displaySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? AppColors.white
                                          : const Color(0xFF0A120D),
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'DC Fast Charge',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? AppColors.mint
                                          : const Color(0xFF0D3822),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: GlassCard(
                      enableBlur: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Remaining & Cost',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _MetricBox(
                            label: 'Energy Delivered',
                            value: '$energyKwh kWh',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _MetricBox(
                            label: 'Est. Cost · +$remainingKm km',
                            value: 'LKR $estCost',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Bottom Charging Port glass card
            GlassCard(
              enableBlur: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Charging port',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Type 2 / CCS',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'AC & DC high-speed port',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    width: 84,
                    height: 60,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Image.asset(
                      'assets/connectors/connector_ccs.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.ev_station_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryGlowButton(
              label: 'Refresh Progress',
              icon: Icons.bolt_rounded,
              onPressed: _isCompleting ? null : _boost,
            ),
            const SizedBox(height: AppSpacing.md),
            SecondaryGlassButton(
              label: 'Stop Charging',
              icon: Icons.stop_circle_outlined,
              onPressed: _isCompleting ? null : _completeCharging,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
