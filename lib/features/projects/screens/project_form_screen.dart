import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/id_generator.dart';
import 'package:apartment_renovation_planner/core/utils/image_picker_helper.dart';
import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/core/widgets/app_dropdown_field.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_field.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/responsive_row.dart';
import 'package:apartment_renovation_planner/core/widgets/secondary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/section_card.dart';
import 'package:apartment_renovation_planner/core/widgets/status_banner.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';
import 'package:apartment_renovation_planner/features/projects/widgets/project_widgets.dart';
import 'package:apartment_renovation_planner/state/editor_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';

/// Створення (`projectId == null`) або редагування проєкту.
/// Керується [ProjectEditorProvider]: збереження даних у Firestore та
/// завантаження обкладинки у Firebase Storage.
class ProjectFormScreen extends StatelessWidget {
  const ProjectFormScreen({super.key, this.projectId});

  final String? projectId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ProjectEditorProvider(
        context.read<ProjectsProvider>(),
        context.read<StorageRepository>(),
        () => AppScope.of(context).auth.currentUser?.uid,
      ),
      child: _ProjectFormView(projectId: projectId),
    );
  }
}

class _ProjectFormView extends StatefulWidget {
  const _ProjectFormView({required this.projectId});

  final String? projectId;

  @override
  State<_ProjectFormView> createState() => _ProjectFormViewState();
}

class _ProjectFormViewState extends State<_ProjectFormView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _budgetController = TextEditingController();
  ProjectStatus _status = ProjectStatus.planned;
  Project? _original;
  PickedImage? _newCover;
  bool _removeCover = false;
  String? _pickError;

  bool get _isEdit => widget.projectId != null;

  @override
  void initState() {
    super.initState();
    final project = context.read<ProjectsProvider>().byId(widget.projectId);
    _original = project;
    if (project != null) {
      _titleController.text = project.title;
      _descriptionController.text = project.description;
      _budgetController.text = project.budget.toString();
      _status = project.status;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    try {
      final image = await pickImageFromGallery();
      if (image == null || !mounted) return;
      setState(() {
        _newCover = image;
        _removeCover = false;
        _pickError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _pickError = 'Could not open the gallery.');
      }
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final editor = context.read<ProjectEditorProvider>();
    if (editor.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final project = Project(
      id: widget.projectId ?? IdGenerator.next('project'),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      budget: Validators.parseNumber(_budgetController.text)!,
      status: _status,
      coverUrl: _original?.coverUrl,
      coverPath: _original?.coverPath,
    );

    final ok = await editor.saveProject(
      project,
      isNew: !_isEdit,
      previous: _original,
      cover: _newCover,
      removeCover: _removeCover,
    );
    if (!ok) return;
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Project updated' : 'Project created')),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Підписка на стан редактора: кнопки та помилка оновлюються автоматично.
    final editor = context.watch<ProjectEditorProvider>();
    final saving = editor.isSaving;
    final missing = _isEdit && _original == null;
    final hasCover = !_removeCover &&
        (_newCover != null || (_original?.coverUrl ?? '').isNotEmpty);

    return AppShell(
      currentRoute: AppRoutes.projects,
      child: PageBody(
        maxWidth: 720,
        children: [
          PageHeader(
            title: _isEdit ? 'Edit Project' : 'New Project',
            subtitle: _isEdit
                ? 'Update the project details'
                : 'Add a renovation project',
          ),
          const SizedBox(height: 24),
          if (missing)
            const StatusBanner(message: 'This project no longer exists.')
          else
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: 'Project details',
                    subtitle: 'Title, status and planned budget.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Title',
                          hint: 'e.g. Kitchen Remodel',
                          controller: _titleController,
                          enabled: !saving,
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              Validators.title(v, 'Enter a project title'),
                        ),
                        const SizedBox(height: 20),
                        ResponsiveRow(
                          breakpoint: 520,
                          children: [
                            AppTextField(
                              label: 'Budget (\$)',
                              hint: '12000',
                              controller: _budgetController,
                              enabled: !saving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: Validators.nonNegativeNumber,
                            ),
                            AppDropdownField<ProjectStatus>(
                              label: 'Status',
                              value: _status,
                              items: [
                                for (final s in ProjectStatus.values)
                                  DropdownMenuItem(
                                    value: s,
                                    child: Text(s.label),
                                  ),
                              ],
                              onChanged: saving
                                  ? null
                                  : (v) => setState(() => _status = v ?? _status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'Description (optional)',
                          hint: 'Scope of work, ideas, constraints…',
                          controller: _descriptionController,
                          enabled: !saving,
                          maxLines: 3,
                          validator: (v) => Validators.optionalText(v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionCard(
                    title: 'Cover image',
                    subtitle: 'Stored in Firebase Cloud Storage (max 5 MB).',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: _newCover != null
                              ? Image.memory(
                                  _newCover!.bytes,
                                  height: 180,
                                  fit: BoxFit.cover,
                                )
                              : ProjectCover(
                                  url: _removeCover ? null : _original?.coverUrl,
                                  height: 180,
                                ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SecondaryButton(
                              label: hasCover ? 'Change image' : 'Choose image',
                              leading: const Icon(Icons.image_outlined, size: 18),
                              onPressed: saving ? null : _pickCover,
                            ),
                            if (hasCover)
                              SecondaryButton(
                                label: 'Remove',
                                onPressed: saving
                                    ? null
                                    : () => setState(() {
                                          _newCover = null;
                                          _removeCover = true;
                                        }),
                              ),
                          ],
                        ),
                        if (_pickError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _pickError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (editor.error != null) ...[
                    const SizedBox(height: 16),
                    StatusBanner(message: editor.error!),
                  ],
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SecondaryButton(
                        label: 'Cancel',
                        onPressed:
                            saving ? null : () => Navigator.of(context).pop(),
                      ),
                      PrimaryButton(
                        label: saving
                            ? editor.message
                            : (_isEdit ? 'Save changes' : 'Create project'),
                        isLoading: saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
