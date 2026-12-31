import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firestore_service.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_settings_controller.dart';
import '../../core/theme/app_tokens.dart';
import '../../widgets/nexvolt_ui.dart';
import '../../widgets/shad_feedback.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.repository});

  final AppRepository repository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _homeCityController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _homeCityController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_saving) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final homeCity = _homeCityController.text.trim();

    if (name.isEmpty) {
      ShadToast.show(
        context,
        title: 'Please enter your name',
        variant: ShadVariant.warning,
      );
      return;
    }

    if (email.isNotEmpty && (!email.contains('@') || !email.contains('.'))) {
      ShadToast.show(
        context,
        title: 'Please enter a valid email address',
        variant: ShadVariant.warning,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.repository.updateProfile(
        name: name,
        email: email,
        homeCity: homeCity,
      );
      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Profile updated',
        variant: ShadVariant.success,
      );
    } catch (_) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: 'Failed to update profile',
        variant: ShadVariant.destructive,
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await LocalAuthService.signOut();
    widget.repository.clearUserCache();
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = AppSettingsScope.maybeOf(context);
    final activeThemeMode = settings?.themeMode ?? ThemeMode.light;
    final activeLang = settings?.locale.languageCode ?? 'en';

    return StreamBuilder<Map<String, dynamic>>(
      stream: widget.repository.watchProfile(),
      builder: (context, snapshot) {
        final profile = snapshot.data ?? const <String, dynamic>{};
        if (!_initialized && profile.isNotEmpty) {
          final firstName = (profile['firstName'] as String?)?.trim() ?? '';
          final lastName = (profile['lastName'] as String?)?.trim() ?? '';
          final combinedName = [
            firstName,
            lastName,
          ].where((v) => v.isNotEmpty).join(' ').trim();

          _nameController.text =
              (profile['name'] as String?)?.trim().isNotEmpty == true
              ? (profile['name'] as String).trim()
              : combinedName;
          _emailController.text = profile['email'] as String? ?? '';
          _homeCityController.text = profile['homeCity'] as String? ?? '';
          _initialized = true;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            Text('Profile & Settings', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Details', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextField(
                    controller: _homeCityController,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(labelText: 'Home City'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _saveProfile,
                      child: Text(_saving ? 'Saving...' : 'Save Profile'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('Light'),
                        selected: activeThemeMode == ThemeMode.light,
                        onSelected: (_) =>
                            settings?.setThemeMode(ThemeMode.light),
                      ),
                      ChoiceChip(
                        label: const Text('Dark'),
                        selected: activeThemeMode == ThemeMode.dark,
                        onSelected: (_) =>
                            settings?.setThemeMode(ThemeMode.dark),
                      ),
                      ChoiceChip(
                        label: const Text('System'),
                        selected: activeThemeMode == ThemeMode.system,
                        onSelected: (_) =>
                            settings?.setThemeMode(ThemeMode.system),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Language', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('English'),
                        selected: activeLang == 'en',
                        onSelected: (_) =>
                            settings?.setLocale(const Locale('en')),
                      ),
                      ChoiceChip(
                        label: const Text('සිංහල'),
                        selected: activeLang == 'si',
                        onSelected: (_) =>
                            settings?.setLocale(const Locale('si')),
                      ),
                      ChoiceChip(
                        label: const Text('தமிழ்'),
                        selected: activeLang == 'ta',
                        onSelected: (_) =>
                            settings?.setLocale(const Locale('ta')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity & Shortcuts',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _ProfileMenuTile(
                    icon: Icons.favorite_outline_rounded,
                    label: 'Favorites & Activity',
                    onTap: () => context.push('/favorites'),
                  ),
                  _ProfileMenuTile(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                    onTap: () => context.push('/notifications'),
                  ),
                  _ProfileMenuTile(
                    icon: Icons.receipt_long_outlined,
                    label: 'Booking History',
                    onTap: () => context.push('/booking-history'),
                  ),
                  _ProfileMenuTile(
                    icon: Icons.bolt_rounded,
                    label: 'Charging Overview',
                    onTap: () => context.push('/charging'),
                  ),
                  const Divider(height: AppSpacing.lg),
                  _ProfileMenuTile(
                    icon: Icons.logout_rounded,
                    label: LocalAuthService.isSignedIn ? 'Sign Out' : 'Sign In',
                    isDestructive: LocalAuthService.isSignedIn,
                    onTap: () => _signOut(context),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDestructive
        ? NexvoltColors.error
        : theme.colorScheme.onSurface;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: 12,
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: theme.textTheme.bodyLarge?.copyWith(color: color),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
