import 'dart:async';

import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_field.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_link.dart';
import 'package:apartment_renovation_planner/core/widgets/auth_scaffold.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/secondary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/status_banner.dart';
import 'package:apartment_renovation_planner/features/auth/data/auth_exception.dart';

/// Відновлення пароля (ФВ-1): Firebase надсилає лист із посиланням,
/// за яким користувач встановлює новий пароль на сторінці Firebase.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const int _cooldownSeconds = 30;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  Timer? _timer;
  bool _sent = false;
  bool _loading = false;
  int _cooldown = 0;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (_loading || _cooldown > 0) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final services = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await services.auth.sendPasswordResetEmail(email: _emailController.text);
      await services.analytics.logEvent('password_reset_requested');
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Блокує повторне надсилання листа на 30 секунд.
  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _cooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _cooldown = 0);
        return;
      }
      setState(() => _cooldown--);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: _sent ? 'Check your email' : 'Forgot password?',
      subtitle: _sent
          ? 'Follow the link in the email to set a new password.'
          : "No worries, we'll send you reset instructions.",
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.arrow_back_rounded,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          AppTextLink(
            label: 'Back to sign in',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_sent) ...[
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.successBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_read_outlined,
                    color: AppColors.success,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              StatusBanner(
                type: BannerType.success,
                message: 'If an account exists for '
                    '${_emailController.text.trim()}, a reset link has been sent. '
                    'Check your spam folder too.',
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                StatusBanner(message: _error!),
              ],
              const SizedBox(height: 20),
              SecondaryButton(
                label: _cooldown > 0
                    ? 'Resend email in ${_cooldown}s'
                    : (_loading ? 'Sending…' : 'Resend email'),
                expand: true,
                onPressed: (_cooldown > 0 || _loading) ? null : _send,
              ),
            ] else ...[
              AppTextField(
                label: 'Email address',
                hint: 'name@example.com',
                prefixIcon: Icons.mail_outline_rounded,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                enabled: !_loading,
                validator: Validators.email,
                onSubmitted: (_) => _send(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                StatusBanner(message: _error!),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _loading ? 'Sending…' : 'Send reset link',
                trailingIcon: Icons.send_rounded,
                expand: true,
                isLoading: _loading,
                onPressed: _send,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
