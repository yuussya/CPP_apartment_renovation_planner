import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_field.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_link.dart';
import 'package:apartment_renovation_planner/core/widgets/auth_scaffold.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/status_banner.dart';
import 'package:apartment_renovation_planner/features/auth/data/auth_exception.dart';

/// Екран реєстрації (ФВ-1): форма з валідацією полів та Firebase Auth.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Ключ створюється один раз у State, а не у build().
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _agree = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_agree) {
      setState(() => _error = 'Please accept the Terms of Service to continue.');
      return;
    }

    final services = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await services.auth.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _nameController.text,
      );
      await services.analytics.logSignUp('password');
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Account created. Verification email sent to '
            '${_emailController.text.trim()}.',
          ),
        ),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Create account',
      subtitle: 'Start planning your renovation today.',
      footer: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          const Text(
            'Already have an account?',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          AppTextLink(
            label: 'Sign in',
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
            AppTextField(
              label: 'Full name',
              hint: 'John Doe',
              prefixIcon: Icons.person_outline_rounded,
              controller: _nameController,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              enabled: !_loading,
              validator: Validators.name,
            ),
            const SizedBox(height: 20),
            AppTextField(
              label: 'Email address',
              hint: 'name@example.com',
              prefixIcon: Icons.mail_outline_rounded,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              enabled: !_loading,
              validator: Validators.email,
            ),
            const SizedBox(height: 20),
            AppTextField(
              label: 'Password',
              hint: 'At least 8 characters, letters and digits',
              prefixIcon: Icons.lock_rounded,
              isPassword: true,
              controller: _passwordController,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !_loading,
              validator: Validators.newPassword,
            ),
            const SizedBox(height: 20),
            AppTextField(
              label: 'Confirm password',
              hint: 'Repeat your password',
              prefixIcon: Icons.lock_outline_rounded,
              isPassword: true,
              controller: _confirmController,
              textInputAction: TextInputAction.done,
              enabled: !_loading,
              validator: (value) =>
                  Validators.confirmPassword(value, _passwordController.text),
              onSubmitted: (_) => _register(),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _agree,
                    onChanged: _loading
                        ? null
                        : (v) => setState(() => _agree = v ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Text(
                      'I agree to the Terms of Service and Privacy Policy',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              StatusBanner(message: _error!),
            ],
            const SizedBox(height: 24),
            PrimaryButton(
              label: _loading ? 'Creating account…' : 'Create account',
              trailingIcon: Icons.arrow_forward_rounded,
              expand: true,
              isLoading: _loading,
              onPressed: _register,
            ),
          ],
        ),
      ),
    );
  }
}
