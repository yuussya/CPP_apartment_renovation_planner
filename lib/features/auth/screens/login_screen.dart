import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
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
import 'package:apartment_renovation_planner/features/auth/data/auth_repository.dart';

/// Екран входу (ФВ-1): email/пароль через Firebase Auth та вхід через Google.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await _run('password', (auth) => auth.signIn(
          email: _emailController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        ));
  }

  Future<void> _signInWithGoogle() => _run('google', (auth) => auth.signInWithGoogle());

  /// Спільний сценарій входу: блокування повторних натискань,
  /// обробка помилок, аналітика та перехід на головний екран.
  Future<void> _run(
    String method,
    Future<void> Function(AuthRepository auth) action,
  ) async {
    if (_loading) return;
    final services = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await action(services.auth);
      await services.analytics.logLogin(method);
      final user = services.auth.currentUser;
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
      messenger.showSnackBar(
        SnackBar(content: Text('Signed in as ${user?.email ?? 'user'}')),
      );
    } on AuthException catch (e) {
      if (mounted && !e.cancelled) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Apartment Planner',
      subtitle: 'Welcome back! Please enter your details.',
      footer: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          const Text(
            "Don't have an account?",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          AppTextLink(
            label: 'Create account',
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.register),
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
              hint: '••••••••',
              prefixIcon: Icons.lock_rounded,
              isPassword: true,
              controller: _passwordController,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              enabled: !_loading,
              validator: Validators.loginPassword,
              onSubmitted: (_) => _signIn(),
              labelTrailing: AppTextLink(
                label: 'Forgot password?',
                fontSize: 12,
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.forgotPassword),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _rememberMe,
                    onChanged: _loading
                        ? null
                        : (v) => setState(() => _rememberMe = v ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Remember me',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              StatusBanner(message: _error!),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: _loading ? 'Signing in…' : 'Sign In',
              trailingIcon: Icons.arrow_forward_rounded,
              expand: true,
              isLoading: _loading,
              onPressed: _signIn,
            ),
            const SizedBox(height: 24),
            const _OrDivider(),
            const SizedBox(height: 20),
            SecondaryButton(
              label: 'Continue with Google',
              expand: true,
              leading: const Text(
                'G',
                style: TextStyle(
                  color: Color(0xFFEA4335),
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              onPressed: _loading ? null : _signInWithGoogle,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'OR CONTINUE WITH',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}
