import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_settings_controller.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/glass_components.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String _selected = 'English';

  static const _languages = <({String label, String native, String code})>[
    (label: 'English', native: 'English', code: 'en'),
    (label: 'Sinhala', native: 'සිංහල', code: 'si'),
    (label: 'Tamil', native: 'தமிழ்', code: 'ta'),
  ];

  void _selectLanguage(({String label, String native, String code}) lang) {
    setState(() => _selected = lang.label);
    AppSettingsScope.maybeOf(context)?.setLocale(Locale(lang.code));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final onSurfaceVariant = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlowIconButton(
                icon: Icons.arrow_back_rounded,
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/welcome'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Select Language',
                style: AppTextStyles.h1(color: onSurface),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose your preferred language for NexVolt.',
                style: AppTextStyles.body(
                  color: onSurfaceVariant,
                  size: 14,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              ..._languages.map((lang) {
                final selected = _selected == lang.label;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: GlassCard(
                    enableBlur: true,
                    onTap: () => _selectLanguage(lang),
                    glow: selected,
                    borderColor: selected
                        ? AppColors.primary
                        : (isDark
                              ? AppColors.border
                              : Theme.of(context).dividerColor),
                    backgroundColor: selected
                        ? (isDark
                              ? AppColors.elevated
                              : AppColors.primary.withValues(alpha: 0.10))
                        : null,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.label,
                                style: AppTextStyles.h3(color: onSurface),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                lang.native,
                                style: AppTextStyles.caption(
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: selected
                              ? AppColors.primary
                              : AppColors.mutedText,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const Spacer(),
              PrimaryGlowButton(
                label: 'Continue',
                onPressed: () => context.push('/signup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
