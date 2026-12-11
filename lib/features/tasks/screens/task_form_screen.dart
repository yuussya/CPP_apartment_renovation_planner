import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/utils/formatters.dart';
import 'package:apartment_renovation_planner/core/utils/id_generator.dart';
import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/core/widgets/app_dropdown_field.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_field.dart';
import 'package:apartment_renovation_planner/core/widgets/confirm_dialog.dart';
import 'package:apartment_renovation_planner/core/widgets/danger_button.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/responsive_row.dart';
import 'package:apartment_renovation_planner/core/widgets/secondary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/section_card.dart';
import 'package:apartment_renovation_planner/core/widgets/status_banner.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';
import 'package:apartment_renovation_planner/state/editor_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

/// Створення (`taskId == null`) або редагування завдання.
/// Збереження й видалення виконує [EntityEditorProvider] (Cloud Firestore).
class TaskFormScreen extends StatelessWidget {
  const TaskFormScreen({super.key, this.taskId});

  final String? taskId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          EntityEditorProvider<RenovationTask>(context.read<TasksProvider>()),
      child: _TaskFormView(taskId: taskId),
    );
  }
}

class _TaskFormView extends StatefulWidget {
  const _TaskFormView({required this.taskId});

  final String? taskId;

  @override
  State<_TaskFormView> createState() => _TaskFormViewState();
}

class _TaskFormViewState extends State<_TaskFormView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _notesController = TextEditingController();
  RenovationTask? _original;
  String? _projectId;
  String? _roomId;
  TaskStatus _status = TaskStatus.todo;
  TaskPriority _priority = TaskPriority.medium;
  DateTime? _dueDate;

  bool get _isEdit => widget.taskId != null;

  @override
  void initState() {
    super.initState();
    final task = context.read<TasksProvider>().byId(widget.taskId);
    _original = task;
    if (task != null) {
      _titleController.text = task.title;
      _notesController.text = task.notes;
      _projectId = task.projectId;
      _roomId = task.roomId;
      _status = task.status;
      _priority = task.priority;
      _setDate(task.dueDate);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProjectsProvider>().load();
      context.read<RoomsProvider>().load();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setDate(DateTime date) {
    _dueDate = DateTime(date.year, date.month, date.day);
    _dateController.text = Formatters.date(date);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _setDate(picked));
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final editor = context.read<EntityEditorProvider<RenovationTask>>();
    if (editor.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final task = RenovationTask(
      id: widget.taskId ?? IdGenerator.next('task'),
      title: _titleController.text.trim(),
      projectId: _projectId,
      roomId: _roomId,
      status: _status,
      priority: _priority,
      dueDate: _dueDate!,
      notes: _notesController.text.trim(),
    );
    if (await editor.save(task, isNew: !_isEdit)) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Task updated' : 'Task created')),
      );
    }
  }

  Future<void> _delete() async {
    final editor = context.read<EntityEditorProvider<RenovationTask>>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirmDelete(
      context,
      title: 'Delete task?',
      message: '“${_original?.title ?? 'This task'}” will be removed permanently.',
    );
    if (!confirmed) return;
    if (await editor.delete(widget.taskId!)) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Task deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EntityEditorProvider<RenovationTask>>();
    final saving = editor.isSaving;
    final projects = context.watch<ProjectsProvider>().items;
    final rooms = context.watch<RoomsProvider>().items;
    final missing = _isEdit && _original == null;
    // Якщо проєкт видалено, не передаємо у список неіснуюче значення.
    final projectValue = projects.any((p) => p.id == _projectId) ? _projectId : null;
    final roomValue = rooms.any((r) => r.id == _roomId) ? _roomId : null;

    return AppShell(
      currentRoute: AppRoutes.tasks,
      child: PageBody(
        maxWidth: 720,
        children: [
          PageHeader(
            title: _isEdit ? 'Edit Task' : 'New Task',
            subtitle: _isEdit
                ? 'Update the task details'
                : 'Plan a new renovation task',
            actions: [
              if (_isEdit && !missing)
                DangerButton(
                  label: 'Delete',
                  onPressed: saving ? null : _delete,
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (missing)
            const StatusBanner(message: 'This task no longer exists.')
          else
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: 'Task details',
                    subtitle: 'What needs to be done, where and by when.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Title',
                          hint: 'e.g. Install bathroom tiles',
                          controller: _titleController,
                          enabled: !saving,
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              Validators.title(v, 'Enter a task title'),
                        ),
                        const SizedBox(height: 20),
                        AppDropdownField<String?>(
                          label: 'Project',
                          value: projectValue,
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('No project'),
                            ),
                            for (final project in projects)
                              DropdownMenuItem<String?>(
                                value: project.id,
                                child: Text(project.title),
                              ),
                          ],
                          onChanged: saving
                              ? null
                              : (v) => setState(() => _projectId = v),
                        ),
                        const SizedBox(height: 20),
                        AppDropdownField<String?>(
                          label: 'Room',
                          value: roomValue,
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('No room'),
                            ),
                            for (final room in rooms)
                              DropdownMenuItem<String?>(
                                value: room.id,
                                child: Text(room.name),
                              ),
                          ],
                          onChanged: saving
                              ? null
                              : (v) => setState(() => _roomId = v),
                        ),
                        const SizedBox(height: 20),
                        ResponsiveRow(
                          breakpoint: 520,
                          children: [
                            AppDropdownField<TaskStatus>(
                              label: 'Status',
                              value: _status,
                              items: [
                                for (final s in TaskStatus.values)
                                  DropdownMenuItem(value: s, child: Text(s.label)),
                              ],
                              onChanged: saving
                                  ? null
                                  : (v) => setState(() => _status = v ?? _status),
                            ),
                            AppDropdownField<TaskPriority>(
                              label: 'Priority',
                              value: _priority,
                              items: [
                                for (final p in TaskPriority.values)
                                  DropdownMenuItem(value: p, child: Text(p.label)),
                              ],
                              onChanged: saving
                                  ? null
                                  : (v) =>
                                      setState(() => _priority = v ?? _priority),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'Due date',
                          hint: 'Select a date',
                          controller: _dateController,
                          readOnly: true,
                          enabled: !saving,
                          onTap: _pickDate,
                          suffixIcon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                          ),
                          validator: (_) =>
                              _dueDate == null ? 'Select a due date' : null,
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'Notes (optional)',
                          hint: 'Details, contacts, materials…',
                          controller: _notesController,
                          enabled: !saving,
                          maxLines: 3,
                          validator: (v) => Validators.optionalText(v),
                        ),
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
                            : (_isEdit ? 'Save changes' : 'Create task'),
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
