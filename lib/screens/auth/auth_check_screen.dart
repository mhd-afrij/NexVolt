import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';

class AuthCheckScreen extends StatefulWidget {
  const AuthCheckScreen({super.key});

  @override
  State<AuthCheckScreen> createState() => _AuthCheckScreenState();
}

class _AuthCheckScreenState extends State<AuthCheckScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_checkUser);
  }

  Future<void> _checkUser() async {
    final userId = LocalAuthService.currentUserId;
    if (!mounted) return;

    if (userId == null) {
      context.go('/login');
      return;
    }

    final hasVehicle = await LocalAuthService.hasVehicle();
    if (!mounted) return;

    if (hasVehicle) {
      context.go('/home');
    } else {
      context.go('/vehicle-setup');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.4),
                ),
                boxShadow: AppShadows.emeraldGlow,
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: AppColors.primary,
                size: 32,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'NexVolt',
              style: AppTextStyles.h2(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
