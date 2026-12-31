import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/glass_components.dart';
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/shad_feedback.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final s = AppStrings.of(context);

    if (emailController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty) {
      ShadToast.show(
        context,
        title: s.loginErrorEmpty,
        variant: ShadVariant.warning,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await LocalAuthService.signIn(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      if (!mounted) return;
      context.go('/auth-check');
    } catch (e) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: _loginErrorMessage(e, s),
        variant: ShadVariant.destructive,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final s = AppStrings.of(context);
    setState(() => _isGoogleLoading = true);
    try {
      await LocalAuthService.signInWithGoogle();
      if (!mounted) return;
      context.go('/auth-check');
    } catch (e) {
      if (!mounted) return;
      ShadToast.show(
        context,
        title: _loginErrorMessage(e, s),
        variant: ShadVariant.destructive,
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  String _loginErrorMessage(Object error, AppStrings s) {
    debugPrint('Login/Google sign-in error: $error');
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'network-request-failed':
          return 'Network error. Check your internet connection.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
        case 'web-context-cancelled':
        case 'canceled':
          return 'Google sign-in was cancelled.';
        case 'operation-not-allowed':
          return 'Google sign-in is not enabled for this Firebase project.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with a different sign-in method.';
        default:
          final msg = error.message?.trim();
          if (msg != null && msg.isNotEmpty) return msg;
          return 'Sign-in failed (${error.code}).';
      }
    }
    if (error is GoogleSignInException) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return 'Google sign-in was cancelled.';
      }
      return error.description?.trim().isNotEmpty == true
          ? error.description!
          : 'Google sign-in failed (${error.code.name}).';
    }
    if (error is PlatformException) {
      final msg = error.message?.trim();
      if (msg != null && msg.isNotEmpty) return msg;
      return 'Sign-in failed (${error.code}).';
    }
    return s.errorUnexpected;
  }

  void _showForgotPassword() {
    final s = AppStrings.of(context);
    final resetCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(
          s.loginResetTitle,
          style: AppTextStyles.h3(color: AppColors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your email to receive a password reset link.',
              style: AppTextStyles.body(
                color: AppColors.secondaryText,
                size: 13.5,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            GlassTextField(
              controller: resetCtrl,
              hintText: s.loginResetHint,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.email_outlined,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.loginResetCancel),
          ),
          PrimaryGlowButton(
            label: s.loginResetSend,
            fullWidth: false,
            height: 42,
            onPressed: () async {
              if (resetCtrl.text.trim().isNotEmpty) {
                try {
                  await LocalAuthService.sendPasswordResetEmail(
                    email: resetCtrl.text.trim(),
                  );

                  if (!mounted || !dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();

                  if (!mounted) return;
                  ShadToast.show(
                    context,
                    title: s.loginResetSuccess,
                    variant: ShadVariant.success,
                  );
                } catch (e) {
                  if (!mounted) return;
                  ShadToast.show(
                    context,
                    title: _loginErrorMessage(e, s),
                    variant: ShadVariant.destructive,
                  );
                }
              }
            },
          ),
        ],
      ),
    ).whenComplete(resetCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlowIconButton(
                    icon: Icons.arrow_back_rounded,
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/welcome'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        'NexVolt',
                        style: AppTextStyles.h3(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    s.loginTitle,
                    style: AppTextStyles.display(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Sign in to manage your EV, bookings, and charging sessions.',
                    style: AppTextStyles.body(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 14,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  GlassCard(
                    enableBlur: true,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      children: [
                        GlassTextField(
                          controller: emailController,
                          hintText: s.loginEmail,
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        GlassTextField(
                          controller: passwordController,
                          hintText: s.loginPassword,
                          prefixIcon: Icons.lock_outline,
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.secondaryText,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showForgotPassword,
                            child: Text(
                              s.loginForgotPassword,
                              style: AppTextStyles.caption(
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        PrimaryGlowButton(
                          label: s.loginButton,
                          isLoading: _isLoading,
                          onPressed: _handleLogin,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.border)),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                              ),
                              child: Text(
                                'or',
                                style: AppTextStyles.caption(
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        GoogleSignInButton(
                          isLoading: _isGoogleLoading,
                          onPressed: _handleGoogleSignIn,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        s.loginNewUser,
                        style: AppTextStyles.body(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 14,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/signup'),
                        child: Text(
                          s.loginRegisterLink,
                          style: AppTextStyles.button(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
