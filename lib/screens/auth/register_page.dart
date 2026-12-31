import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/glass_components.dart';
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/shad_feedback.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.repository});

  final AppRepository? repository;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPassController = TextEditingController();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  bool get _isBusy => _isLoading || _isGoogleLoading;

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_isBusy) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await LocalAuthService.register(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final fullName =
          '${firstNameController.text.trim()} ${lastNameController.text.trim()}'
              .trim();
      if (fullName.isNotEmpty) {
        await LocalAuthService.updateDisplayName(fullName);
      }

      final repository = widget.repository ?? AppRepository(useRemoteDb: true);
      try {
        await repository.updateProfile(
          name: fullName,
          email: emailController.text.trim(),
          homeCity: '',
        );
      } finally {
        if (widget.repository == null) {
          await repository.dispose();
        }
      }

      if (!mounted) return;

      context.go('/auth-check');
    } catch (e) {
      if (!mounted) return;
      String message = 'Registration failed. Try again.';
      if (e is FirebaseAuthException) {
        message = _registerErrorMessage(e);
      } else if (e is PlatformException && e.message?.trim().isNotEmpty == true) {
        message = e.message!.trim();
      }
      ShadToast.show(
        context,
        title: message,
        variant: ShadVariant.destructive,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _registerErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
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
        return error.message ?? 'Registration failed (${error.code}).';
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isBusy) return;
    setState(() => _isGoogleLoading = true);
    try {
      await LocalAuthService.signInWithGoogle();
      if (!mounted) return;
      context.go('/auth-check');
    } catch (e) {
      if (!mounted) return;
      String message = 'Google sign-in failed. Try again.';
      if (e is FirebaseAuthException) {
        message = _registerErrorMessage(e);
      } else if (e is GoogleSignInException) {
        message = e.code == GoogleSignInExceptionCode.canceled
            ? 'Google sign-in was cancelled.'
            : (e.description?.trim().isNotEmpty == true
                ? e.description!
                : 'Google sign-in failed (${e.code.name}).');
      }
      ShadToast.show(
        context,
        title: message,
        variant: ShadVariant.destructive,
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlowIconButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go('/language'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Create Account',
                      style: AppTextStyles.display(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Register your driver profile to start charging.',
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
                          Row(
                            children: [
                              Expanded(
                                child: GlassTextField(
                                  controller: firstNameController,
                                  hintText: 'First Name',
                                  prefixIcon: Icons.person_outline,
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                      ? 'Required'
                                      : null,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: GlassTextField(
                                  controller: lastNameController,
                                  hintText: 'Last Name',
                                  prefixIcon: Icons.person_outline,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          GlassTextField(
                            controller: emailController,
                            hintText: 'Email Address',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              final trimmed = v?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Please enter your email';
                              }
                              if (!_emailRegex.hasMatch(trimmed)) {
                                return 'Enter a valid email address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          GlassTextField(
                            controller: passwordController,
                            hintText: 'Password',
                            prefixIcon: Icons.lock_outline,
                            obscureText: _obscurePass,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePass
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.secondaryText,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePass = !_obscurePass),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Please enter a password';
                              }
                              if (v.length < 6) {
                                return 'Minimum 6 characters required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          GlassTextField(
                            controller: confirmPassController,
                            hintText: 'Confirm Password',
                            prefixIcon: Icons.lock_outline,
                            obscureText: _obscureConfirm,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.secondaryText,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                            validator: (v) {
                              if (v != passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          PrimaryGlowButton(
                            label: 'Create Account',
                            isLoading: _isLoading,
                            onPressed: _isBusy ? null : _handleRegister,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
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
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          GoogleSignInButton(
                            isLoading: _isGoogleLoading,
                            onPressed: _isBusy ? null : _handleGoogleSignIn,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: AppTextStyles.body(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            size: 14,
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: Text(
                            'Login',
                            style: AppTextStyles.button(
                              color: AppColors.primary,
                            ),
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
      ),
    );
  }
}
