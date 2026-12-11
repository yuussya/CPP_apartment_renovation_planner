import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/state/demo_seed_provider.dart';
import 'package:apartment_renovation_planner/state/session.dart';

import 'package:apartment_renovation_planner/core/config/app_config.dart';
import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/services/error_reporting_service.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_field.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_link.dart';
import 'package:apartment_renovation_planner/core/widgets/detail_row.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/responsive_row.dart';
import 'package:apartment_renovation_planner/core/widgets/secondary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/section_card.dart';
import 'package:apartment_renovation_planner/core/widgets/status_banner.dart';
import 'package:apartment_renovation_planner/core/widgets/status_chip.dart';
import 'package:apartment_renovation_planner/features/auth/data/app_user.dart';
import 'package:apartment_renovation_planner/features/auth/data/auth_exception.dart';
import 'package:apartment_renovation_planner/features/profile/widgets/avatar_picker_dialog.dart';
import 'package:apartment_renovation_planner/features/profile/widgets/profile_photo.dart';

/// Керування профілем (ФВ-2): ім'я, фото (HTTPS-посилання), зміна пароля,
/// зв'язування способів входу. Сповіщення та 2FA — заглушки.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  AppUser _user = const AppUser(uid: '');
  String? _photoUrl;
  bool _initialized = false;

  bool _emailNotifications = true;
  bool _pushNotifications = false;
  bool _taskDeadlines = true;

  bool _saving = false;
  bool _linking = false;
  String? _error;
  bool _needsRelogin = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadUser();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Заповнює форму поточними даними користувача з Firebase.
  void _loadUser() {
    final user = AppScope.of(context).auth.currentUser;
    if (user != null) _user = user;
    _nameController.text = _user.displayName ?? '';
    _emailController.text = _user.email ?? '';
    _photoUrl = _user.photoUrl;
  }

  void _clearPasswordFields() {
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
  }

  void _discard() {
    // Спершу скидаємо стан форми (він очищає контролери), потім заповнюємо.
    _formKey.currentState?.reset();
    setState(() {
      _loadUser();
      _clearPasswordFields();
      _error = null;
      _needsRelogin = false;
      _emailNotifications = true;
      _pushNotifications = false;
      _taskDeadlines = true;
    });
  }

  Future<void> _choosePhoto() async {
    final url = await showAvatarPicker(context, current: _photoUrl);
    if (url != null && mounted) setState(() => _photoUrl = url);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final services = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final newName = _nameController.text.trim();
    final nameChanged = newName != (_user.displayName ?? '');
    final photoChanged = (_photoUrl ?? '') != (_user.photoUrl ?? '');
    final passwordChanged = _newPasswordController.text.isNotEmpty;

    if (!nameChanged && !photoChanged && !passwordChanged) {
      messenger.showSnackBar(const SnackBar(content: Text('Nothing to save')));
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _needsRelogin = false;
    });
    try {
      if (nameChanged) await services.auth.updateDisplayName(newName);
      if (photoChanged) await services.auth.updatePhotoUrl(_photoUrl);
      if (passwordChanged) {
        await services.auth.changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );
      }
      await services.analytics.logEvent('profile_updated', {
        'name_changed': nameChanged ? 1 : 0,
        'photo_changed': photoChanged ? 1 : 0,
        'password_changed': passwordChanged ? 1 : 0,
      });
      if (!mounted) return;
      _formKey.currentState?.reset();
      setState(() {
        _loadUser();
        _clearPasswordFields();
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            passwordChanged ? 'Profile and password updated' : 'Profile updated',
          ),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _needsRelogin = e.requiresRecentLogin;
        _user = services.auth.currentUser ?? _user;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _linkGoogle() async {
    if (_linking) return;
    final services = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _linking = true;
      _error = null;
    });
    try {
      await services.auth.linkGoogle();
      await services.analytics.logEvent('account_linked', {'provider': 'google'});
      if (!mounted) return;
      setState(() => _user = services.auth.currentUser ?? _user);
      messenger.showSnackBar(const SnackBar(content: Text('Google account linked')));
    } on AuthException catch (e) {
      if (mounted && !e.cancelled) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _linking = false);
    }
  }

  Future<void> _resendVerification() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).auth.sendEmailVerification();
      messenger.showSnackBar(
        const SnackBar(content: Text('Verification email sent')),
      );
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _signOut() async {
    final services = AppScope.of(context);
    final navigator = Navigator.of(context);
    await services.auth.signOut();
    if (mounted) resetUserData(context);
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  Future<void> _sendTestError() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!ErrorReportingService.isEnabled) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Sentry is disabled. Run with --dart-define=SENTRY_DSN=...'),
        ),
      );
      return;
    }
    await ErrorReportingService.sendTestError();
    messenger.showSnackBar(
      const SnackBar(content: Text('Test error sent to Sentry')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      currentRoute: AppRoutes.profile,
      child: PageBody(
        maxWidth: 780,
        children: [
          const PageHeader(
            title: 'Account Settings',
            subtitle: 'Manage your profile and application preferences',
          ),
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionCard(
                  title: 'Profile Information',
                  subtitle: 'Update your personal details and how others see you.',
                  child: _buildProfileSection(),
                ),
                const SizedBox(height: 24),
                SectionCard(
                  title: 'Notifications',
                  subtitle: 'Configure how and when you receive alerts.',
                  child: _buildNotificationsSection(),
                ),
                const SizedBox(height: 24),
                SectionCard(
                  title: 'Security',
                  subtitle:
                      'Secure your account with a strong password and sign-in methods.',
                  child: _buildSecuritySection(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  StatusBanner(
                    message: _error!,
                    action: _needsRelogin
                        ? AppTextLink(label: 'Sign out now', onTap: _signOut)
                        : null,
                  ),
                ],
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SecondaryButton(
                      label: 'Discard Changes',
                      onPressed: _saving ? null : _discard,
                    ),
                    PrimaryButton(
                      label: _saving ? 'Saving…' : 'Save Settings',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _DemoDataSection(),
          const SizedBox(height: 24),
          const _EnvironmentSection(),
          const SizedBox(height: 24),
          SectionCard(
            title: 'Diagnostics',
            subtitle: 'Check error reporting (Sentry).',
            child: Align(
              alignment: Alignment.centerLeft,
              child: SecondaryButton(
                label: 'Send test error to Sentry',
                leading: const Icon(Icons.bug_report_outlined, size: 18),
                onPressed: _sendTestError,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ProfilePhoto(photoUrl: _photoUrl),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Profile Photo',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose a ready-made image or paste an HTTPS link.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 30),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: _saving ? null : _choosePhoto,
                        child: const Text('Change'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textMuted,
                          minimumSize: const Size(0, 30),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: _saving
                            ? null
                            : () => setState(() => _photoUrl = null),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        ResponsiveRow(
          breakpoint: 520,
          children: [
            AppTextField(
              label: 'Display Name',
              hint: 'Display Name',
              controller: _nameController,
              enabled: !_saving,
              validator: Validators.name,
            ),
            AppTextField(
              label: 'Email Address',
              controller: _emailController,
              readOnly: true,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            StatusChip(
              label: _user.emailVerified ? 'Email verified' : 'Email not verified',
              color: _user.emailVerified ? AppColors.success : AppColors.warning,
              background:
                  _user.emailVerified ? AppColors.successBg : AppColors.warningBg,
              showDot: true,
            ),
            const SizedBox(width: 12),
            if (!_user.emailVerified)
              AppTextLink(
                label: 'Send verification email',
                fontSize: 12,
                onTap: _resendVerification,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationsSection() {
    return Column(
      children: [
        _SwitchRow(
          title: 'Email Notifications',
          description: 'Receive weekly digests and project updates via email.',
          value: _emailNotifications,
          onChanged: (v) => setState(() => _emailNotifications = v),
        ),
        const Divider(height: 32, color: AppColors.border),
        _SwitchRow(
          title: 'Browser Push Notifications',
          description: 'Get real-time alerts on your desktop for task mentions.',
          value: _pushNotifications,
          onChanged: (v) => setState(() => _pushNotifications = v),
        ),
        const Divider(height: 32, color: AppColors.border),
        _SwitchRow(
          title: 'Task Deadlines',
          description: 'Reminders for upcoming tasks 24 hours before they are due.',
          value: _taskDeadlines,
          onChanged: (v) => setState(() => _taskDeadlines = v),
        ),
      ],
    );
  }

  Widget _buildSecuritySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_user.hasPassword) ...[
          AppTextField(
            label: 'Current Password',
            hint: 'Required only to change the password',
            isPassword: true,
            controller: _currentPasswordController,
            enabled: !_saving,
            autofillHints: const [AutofillHints.password],
            validator: (value) => _newPasswordController.text.isNotEmpty &&
                    (value == null || value.isEmpty)
                ? 'Enter your current password to change it'
                : null,
          ),
          const SizedBox(height: 20),
          ResponsiveRow(
            breakpoint: 520,
            children: [
              AppTextField(
                label: 'New Password',
                hint: 'New password',
                isPassword: true,
                controller: _newPasswordController,
                enabled: !_saving,
                autofillHints: const [AutofillHints.newPassword],
                validator: Validators.optionalNewPassword,
              ),
              AppTextField(
                label: 'Confirm New Password',
                hint: 'Confirm new password',
                isPassword: true,
                controller: _confirmPasswordController,
                enabled: !_saving,
                validator: (value) => _newPasswordController.text.isEmpty
                    ? null
                    : Validators.confirmPassword(
                        value, _newPasswordController.text),
              ),
            ],
          ),
        ] else
          const StatusBanner(
            type: BannerType.info,
            message: 'This account signs in with Google, so it has no password '
                'to change.',
          ),
        const SizedBox(height: 24),
        const Text(
          'Sign-in methods',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        _MethodRow(
          icon: Icons.mail_outline_rounded,
          title: 'Email & password',
          connected: _user.hasPassword,
        ),
        const SizedBox(height: 8),
        _MethodRow(
          icon: Icons.g_mobiledata_rounded,
          title: 'Google',
          connected: _user.hasGoogle,
          action: _user.hasGoogle
              ? null
              : AppTextLink(
                  label: _linking ? 'Linking…' : 'Link Google',
                  fontSize: 12,
                  onTap: _linkGoogle,
                ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFDEFC3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Two-factor authentication is disabled',
                      style: TextStyle(
                        color: Color(0xFF7C2D12),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Protect your account with an extra layer of security. '
                      "Once turned on, you'll need to enter a code from your phone to sign in.",
                      style: TextStyle(color: Color(0xFFB45309), fontSize: 12),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Enable 2FA (coming soon)',
                      style: TextStyle(
                        color: Color(0xFF7C2D12),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.icon,
    required this.title,
    required this.connected,
    this.action,
  });

  final IconData icon;
  final String title;
  final bool connected;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          if (connected)
            const StatusChip(
              label: 'Connected',
              color: AppColors.success,
              background: AppColors.successBg,
            )
          else if (action != null)
            action!,
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

/// Завантаження та видалення демонстраційних даних у Cloud Firestore.
class _DemoDataSection extends StatelessWidget {
  const _DemoDataSection();

  @override
  Widget build(BuildContext context) {
    final seed = context.watch<DemoSeedProvider>();
    final messenger = ScaffoldMessenger.of(context);

    Future<void> run(Future<bool> Function() action, String done) async {
      if (await action()) {
        messenger.showSnackBar(SnackBar(content: Text(done)));
      }
    }

    return SectionCard(
      title: 'Demo data',
      subtitle:
          'Fill the app with sample projects, rooms, tasks and expenses stored in Cloud Firestore.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              PrimaryButton(
                label: seed.isBusy ? 'Working…' : 'Load demo data',
                isLoading: seed.isBusy,
                onPressed: () => run(seed.load, 'Demo data loaded'),
              ),
              SecondaryButton(
                label: 'Remove demo data',
                leading: const Icon(Icons.delete_outline_rounded, size: 18),
                onPressed: seed.isBusy
                    ? null
                    : () => run(seed.clear, 'Demo data removed'),
              ),
            ],
          ),
          if (seed.error != null) ...[
            const SizedBox(height: 12),
            StatusBanner(message: seed.error!),
          ],
        ],
      ),
    );
  }
}

/// Параметри активного середовища (dev або prod).
class _EnvironmentSection extends StatelessWidget {
  const _EnvironmentSection();

  @override
  Widget build(BuildContext context) {
    final config = AppConfig.current;
    return SectionCard(
      title: 'Environment',
      subtitle: 'Configuration this build was started with.',
      child: Column(
        children: [
          DetailRow(label: 'Environment', value: config.environment.label),
          DetailRow(label: 'App name', value: config.appName),
          DetailRow(
            label: 'Logging',
            value: config.enableLogging ? 'Enabled' : 'Disabled',
          ),
          DetailRow(
            label: 'Env banner',
            value: config.showEnvBanner ? 'Visible' : 'Hidden',
          ),
        ],
      ),
    );
  }
}
