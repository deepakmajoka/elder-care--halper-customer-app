import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/primary_button.dart';
import '../customer/customer_home_screen.dart';
import 'profile_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String _normalizePhone(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s()-]'), '').trim();
    if (cleaned.startsWith('+')) return cleaned;
    if (cleaned.length == 10) return '+91$cleaned';
    return cleaned;
  }

  Future<void> _handleSendOtp(AuthProvider auth) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = _normalizePhone(_phoneController.text);
    await auth.sendOtp(phone: phone);
  }

  Future<void> _handleVerifyOtp(AuthProvider auth) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = auth.pendingPhone.isNotEmpty
        ? auth.pendingPhone
        : _normalizePhone(_phoneController.text);

    final ok = await auth.verifyOtp(
      phone: phone,
      otp: _otpController.text,
    );

    if (!ok || !mounted) return;
    final user = auth.user;
    if (user == null) return;

    final Widget destination = (auth.isNewUser || !user.isProfileComplete)
        ? const ProfileSetupScreen()
        : const CustomerHomeScreen();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destination),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.tealSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.volunteer_activism_rounded,
                        color: AppTheme.tealAccent,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CareBuddy',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(color: AppTheme.navyPrimary),
                          ),
                          const Text(
                            'Care & Shopping Companion',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Text(
                  auth.isOtpSent ? 'Enter Verification Code' : 'Welcome! Sign in',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  auth.isOtpSent
                      ? 'We sent a 6-digit OTP to ${auth.pendingPhone}.'
                      : 'Enter your mobile number to book a trusted companion for yourself or your parents.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                if (auth.errorMessage != null) ...[
                  ErrorBanner(
                    message: auth.errorMessage!,
                    onDismiss: auth.clearError,
                  ),
                  const SizedBox(height: 18),
                ],
                if (!auth.isOtpSent) ...[
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(fontSize: 18, letterSpacing: 0.5),
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number',
                      hintText: '9876543210 or +919876543210',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      final cleaned =
                          (value ?? '').replaceAll(RegExp(r'[\s()-]'), '').trim();
                      if (cleaned.isEmpty) {
                        return 'Please enter your mobile number.';
                      }
                      if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(cleaned)) {
                        return 'Enter a valid 10 to 15 digit mobile number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Send OTP',
                    icon: Icons.sms_outlined,
                    isLoading: auth.isLoading,
                    onPressed: () => _handleSendOtp(auth),
                  ),
                ] else ...[
                  if (auth.devOtpHint != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.tealSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.tealAccent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppTheme.tealAccent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Development OTP: ${auth.devOtpHint}',
                              style: const TextStyle(
                                color: AppTheme.navyPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _otpController.text = auth.devOtpHint!;
                            },
                            child: const Text('Auto-fill'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 6,
                    ),
                    decoration: const InputDecoration(
                      labelText: '6-Digit OTP',
                      hintText: '123456',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                      counterText: '',
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.length < 4) {
                        return 'Please enter the OTP sent to your phone.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Verify & Continue',
                    icon: Icons.verified_user_outlined,
                    isLoading: auth.isLoading,
                    backgroundColor: AppTheme.tealAccent,
                    onPressed: () => _handleVerifyOtp(auth),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: auth.isLoading
                            ? null
                            : () {
                                _otpController.clear();
                                auth.resetOtpStep();
                              },
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Change Number'),
                      ),
                      TextButton(
                        onPressed: auth.isLoading
                            ? null
                            : () => auth.sendOtp(phone: auth.pendingPhone),
                        child: const Text('Resend OTP'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
