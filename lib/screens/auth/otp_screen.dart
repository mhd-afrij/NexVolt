import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/glass_components.dart';
import '../../widgets/shad_feedback.dart';
import '../vehicles/vehicle_details_add.dart';

class OtpScreen extends StatefulWidget {
  final String verificationId;
  final String phoneNumber;
  final int? resendToken;

  const OtpScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
    this.resendToken,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  bool isLoading = false;
  bool isResending = false;
  late String _verificationId;
  int? _resendToken;

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
    _resendToken = widget.resendToken;
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> verifyOTP() async {
    final code = _otpController.text.trim();
    if (code.length < 6) {
      ShadToast.show(
        context,
        title: 'Please enter the 6-digit OTP.',
        variant: ShadVariant.warning,
      );
      return;
    }

    if (!mounted) return;
    setState(() => isLoading = true);

    try {
      await LocalAuthService.verifyOtp(
        verificationId: _verificationId,
        smsCode: code,
        phoneNumber: widget.phoneNumber,
      );

      if (!mounted) return;
      setState(() => isLoading = false);

      final userId =
          LocalAuthService.currentUserId ??
          'user-${DateTime.now().millisecondsSinceEpoch}';

      ShadToast.show(
        context,
        title: 'Phone number verified successfully!',
        variant: ShadVariant.success,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VehicleDetailsAddScreen(userId: userId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ShadToast.show(
        context,
        title: 'Failed to verify OTP: $e',
        variant: ShadVariant.destructive,
      );
    }
  }

  Future<void> resendOTP() async {
    if (isResending || isLoading) return;
    setState(() => isResending = true);
    try {
      final nextId = await LocalAuthService.requestOtp(
        phoneNumber: widget.phoneNumber,
        forceResendingToken: _resendToken,
        onResendToken: (token) => _resendToken = token,
      );
      if (!mounted) return;
      setState(() {
        if (nextId.isNotEmpty) _verificationId = nextId;
        isResending = false;
      });
      ShadToast.show(
        context,
        title: 'A new OTP has been sent.',
        variant: ShadVariant.info,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isResending = false);
      ShadToast.show(
        context,
        title: 'Failed to resend OTP: $e',
        variant: ShadVariant.destructive,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final onSurfaceVariant = Theme.of(context).colorScheme.onSurfaceVariant;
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
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Enter Verification Code',
                    style: AppTextStyles.h1(color: onSurface),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Code sent to ${widget.phoneNumber}',
                    style: AppTextStyles.body(
                      color: onSurfaceVariant,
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
                          controller: _otpController,
                          hintText: '6-digit OTP',
                          prefixIcon: Icons.password_rounded,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.background,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            onPressed: isLoading ? null : verifyOTP,
                            child: isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: AppColors.background,
                                    ),
                                  )
                                : Text(
                                    'Verify OTP',
                                    style: AppTextStyles.button(
                                      color: AppColors.background,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: isResending ? null : resendOTP,
                          child: Text(
                            isResending ? 'Sending...' : 'Resend OTP',
                            style: AppTextStyles.button(
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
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
