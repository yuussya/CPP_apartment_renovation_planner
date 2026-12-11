import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_field.dart';
import 'package:apartment_renovation_planner/features/profile/data/preset_avatars.dart';

/// Діалог вибору фото профілю: готові зображення або власне
/// HTTPS-посилання з попереднім переглядом. Повертає вибраний URL.
Future<String?> showAvatarPicker(BuildContext context, {String? current}) {
  return showDialog<String>(
    context: context,
    builder: (_) => AvatarPickerDialog(current: current),
  );
}

class AvatarPickerDialog extends StatefulWidget {
  const AvatarPickerDialog({super.key, this.current});

  final String? current;

  @override
  State<AvatarPickerDialog> createState() => _AvatarPickerDialogState();
}

class _AvatarPickerDialogState extends State<AvatarPickerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  String? _selectedPreset;

  @override
  void initState() {
    super.initState();
    final current = widget.current;
    if (current != null && PresetAvatars.urls.contains(current)) {
      _selectedPreset = current;
    } else if (current != null) {
      _urlController.text = current;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String get _customUrl => _urlController.text.trim();
  bool get _customValid =>
      _customUrl.isNotEmpty && Validators.optionalHttpsUrl(_customUrl) == null;

  String? get _result => _customValid ? _customUrl : _selectedPreset;

  Widget _thumb(String url, {double size = 56}) {
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, __, ___) => Container(
        width: size,
        height: size,
        color: AppColors.track,
        child: const Icon(Icons.broken_image_outlined,
            size: 20, color: AppColors.textMuted),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'Choose profile photo',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final url in PresetAvatars.urls)
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() {
                        _selectedPreset = url;
                        _urlController.clear();
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: (_selectedPreset == url && !_customValid)
                                ? AppColors.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _thumb(url),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: AppTextField(
                  label: 'Or paste an HTTPS image link',
                  hint: 'https://example.com/photo.png',
                  prefixIcon: Icons.link_rounded,
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  validator: Validators.optionalHttpsUrl,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (_customValid) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _thumb(_customUrl, size: 48),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Preview',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: _result == null
              ? null
              : () {
                  if (_formKey.currentState?.validate() ?? false) {
                    Navigator.of(context).pop(_result);
                  }
                },
          child: const Text('Use photo'),
        ),
      ],
    );
  }
}
