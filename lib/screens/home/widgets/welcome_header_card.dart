import 'package:flutter/material.dart';

import '../../../core/services/firestore_service.dart';
import '../../../core/services/local_auth_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../widgets/nexvolt_ui.dart';
import 'interactive_cockpit_card.dart';

class WelcomeHeaderCard extends StatelessWidget {
  const WelcomeHeaderCard({
    super.key,
    required this.repository,
    required this.onTapProfile,
  });

  final AppRepository repository;
  final VoidCallback onTapProfile;

  String _resolveWelcomeName(Map<String, dynamic> profile) {
    final first = (profile['firstName'] as String?)?.trim();
    final last = (profile['lastName'] as String?)?.trim();
    final combined = [first, last]
        .whereType<String>()
        .where((v) => v.isNotEmpty && v.toLowerCase() != 'null')
        .join(' ')
        .trim();
    if (combined.isNotEmpty) return combined;

    final direct = (profile['name'] as String?)?.trim();
    if (direct != null && direct.isNotEmpty && direct.toLowerCase() != 'null') {
      return direct;
    }

    final displayName = (profile['displayName'] as String?)?.trim();
    if (displayName != null &&
        displayName.isNotEmpty &&
        displayName.toLowerCase() != 'null') {
      return displayName;
    }

    final authUser = LocalAuthService.currentUser;
    final authName = authUser?.displayName?.trim();
    if (authName != null &&
        authName.isNotEmpty &&
        authName.toLowerCase() != 'null') {
      return authName;
    }

    final email = (profile['email'] as String?)?.trim() ?? authUser?.email?.trim();
    if (email != null && email.contains('@')) {
      final localPart = email.split('@').first.trim();
      if (localPart.isNotEmpty && localPart.toLowerCase() != 'null') {
        return localPart;
      }
    }

    final phone = (profile['phone'] as String?)?.trim();
    if (phone != null && phone.isNotEmpty && phone.toLowerCase() != 'null') {
      return phone;
    }

    return 'Driver';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<Map<String, dynamic>>(
      stream: repository.watchProfile(),
      builder: (context, snapshot) {
        final profile = snapshot.data ?? const <String, dynamic>{};
        final name = _resolveWelcomeName(profile);
        return InteractiveCockpitCard(
          semanticsLabel: 'Profile for $name. Tap to open Profile',
          onTap: onTapProfile,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: 0.12),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              GlowIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                onPressed: () {
                  GlassBottomSheet.show(
                    context: context,
                    builder: (sheetCtx) => Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notifications',
                            style: Theme.of(sheetCtx).textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const EmptyState(
                            icon: Icons.notifications_off_outlined,
                            title: 'All caught up',
                            subtitle:
                                'Charging alerts and booking updates will appear here.',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
