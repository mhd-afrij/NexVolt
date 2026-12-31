import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/nexvolt_energy_background.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _arcProgress;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _contentSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _arcProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
    );
    _contentOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.75, curve: Curves.easeOut),
    );
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.85, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else if (!_controller.isAnimating && _controller.value == 0.0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.background : const Color(0xFFECEFEE);
    final headlineColor = isDark ? AppColors.white : const Color(0xFF0A120D);
    final bodyColor =
        isDark ? AppColors.secondaryText : const Color(0xFF47544C);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Studio EV render on left/center + ambient energy background
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.55 : 0.88,
              child: Image.asset(
                'assets/vehicles/ev_sedan.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(-0.25, -0.2),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          if (isDark)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _arcProgress,
                builder: (context, _) {
                  return NexVoltEnergyBackground(
                    entranceProgress: _arcProgress.value,
                  );
                },
              ),
            ),

          // Vertical split frosted-glass right panel with vertical brand mark
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: MediaQuery.sizeOf(context).width * 0.44,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              AppColors.surface.withValues(alpha: 0.45),
                              AppColors.background.withValues(alpha: 0.72),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.38),
                              const Color(0xFFE7ECE9).withValues(alpha: 0.65),
                            ],
                    ),
                    border: Border(
                      left: BorderSide(
                        color: Colors.white.withValues(
                          alpha: isDark ? 0.14 : 0.65,
                        ),
                        width: 1,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 32, right: 16),
                        child: RotatedBox(
                          quarterTurns: 1,
                          child: Text(
                            'NEXVOLT',
                            style: AppTextStyles.display(
                              color: (isDark ? AppColors.white : Colors.white)
                                  .withValues(alpha: isDark ? 0.20 : 0.72),
                            ).copyWith(
                              fontSize: 44,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Bottom frosted scrim for legible foreground copy & CTAs
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: MediaQuery.sizeOf(context).height * 0.56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    bgColor.withValues(alpha: 0.0),
                    bgColor.withValues(alpha: 0.86),
                    bgColor,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - AppSpacing.xl,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Minimal glass brand pill
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: (isDark
                                          ? AppColors.surface
                                          : Colors.white)
                                      .withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                      alpha: isDark ? 0.16 : 0.75,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.bolt_rounded,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'NexVolt',
                                      style: AppTextStyles.h3(
                                        color: headlineColor,
                                      ).copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          FadeTransition(
                            opacity: _contentOpacity,
                            child: SlideTransition(
                              position: _contentSlide,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Welcome to Your\nJourney',
                                    style: AppTextStyles.display(
                                      color: headlineColor,
                                    ).copyWith(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w700,
                                      height: 1.08,
                                      letterSpacing: -0.9,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 340,
                                    ),
                                    child: Text(
                                      'Start exploring smarter charging and EV route planning made for your daily journey.',
                                      style: AppTextStyles.body(
                                        color: bodyColor,
                                        size: 14.5,
                                      ).copyWith(height: 1.45),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xl),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 54,
                                    child: FilledButton(
                                      onPressed: () =>
                                          context.push('/language'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: isDark
                                            ? AppColors.primary
                                            : Colors.white,
                                        foregroundColor: AppColors.background,
                                        elevation: isDark ? 0 : 2,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.pill,
                                          ),
                                        ),
                                        textStyle: AppTextStyles.button(
                                          color: AppColors.background,
                                        ).copyWith(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      child: const Text('Get started'),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: TextButton(
                                      onPressed: () => context.push('/login'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: headlineColor,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.pill,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Already have an account? ',
                                            style: TextStyle(
                                              color: bodyColor,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          Text(
                                            'Sign in',
                                            style: TextStyle(
                                              color: headlineColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
