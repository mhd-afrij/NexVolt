import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/local_auth_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/text_styles.dart';
import '../../widgets/glass_components.dart';
import '../../widgets/shad_feedback.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final TextEditingController _phoneController = TextEditingController();

  String selectedCode = '+94';
  bool isValid = false;
  bool isLoading = false;

  final List<Map<String, String>> countries = const [
    {'name': 'Sri Lanka', 'code': '+94'},
    {'name': 'India', 'code': '+91'},
    {'name': 'USA', 'code': '+1'},
  ];

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void validateNumber(String value) {
    setState(() {
      isValid = value.length == 9 && RegExp(r'^[0-9]+$').hasMatch(value);
    });
  }

  Future<void> sendOTP() async {
    if (!mounted) return;
    setState(() => isLoading = true);

    var number = _phoneController.text.trim();
    if (number.startsWith('0')) {
      number = number.substring(1);
    }

    final phoneNumber = selectedCode + number;
    int? resendToken;
    try {
      final verificationId = await LocalAuthService.requestOtp(
        phoneNumber: phoneNumber,
        onResendToken: (token) => resendToken = token,
      );
      if (!mounted) return;
      setState(() => isLoading = false);
      if (verificationId.isEmpty && LocalAuthService.isSignedIn) {
        context.go('/auth-check');
        return;
      }
      context.push(
        '/otp/verify',
        extra: {
          'verificationId': verificationId,
          'phoneNumber': phoneNumber,
          'resendToken': resendToken,
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ShadToast.show(
        context,
        title: 'Failed to send OTP: $e',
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
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/login');
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Phone Verification',
                    style: AppTextStyles.h1(color: onSurface),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Enter your mobile number to receive a 6-digit verification code.',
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
                        DropdownButtonFormField<String>(
                          initialValue: selectedCode,
                          dropdownColor: Theme.of(context).cardColor,
                          decoration: const InputDecoration(
                            labelText: 'Country Code',
                          ),
                          items: countries
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: c['code'],
                                  child: Text('${c['name']} (${c['code']})'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => selectedCode = val);
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        GlassTextField(
                          controller: _phoneController,
                          hintText: '771234567',
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          maxLength: 9,
                          onChanged: validateNumber,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PrimaryGlowButton(
                          label: 'Send OTP',
                          isLoading: isLoading,
                          onPressed: isValid ? sendOTP : null,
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
