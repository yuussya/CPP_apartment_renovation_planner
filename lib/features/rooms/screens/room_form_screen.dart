import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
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
import 'package:apartment_renovation_planner/data/models/room.dart';
import 'package:apartment_renovation_planner/state/editor_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';

/// Створення (`roomId == null`) або редагування кімнати.
/// Збереження й видалення виконує [EntityEditorProvider] (Cloud Firestore).
class RoomFormScreen extends StatelessWidget {
  const RoomFormScreen({super.key, this.roomId});

  final String? roomId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          EntityEditorProvider<Room>(context.read<RoomsProvider>()),
      child: _RoomFormView(roomId: roomId),
    );
  }
}

class _RoomFormView extends StatefulWidget {
  const _RoomFormView({required this.roomId});

  final String? roomId;

  @override
  State<_RoomFormView> createState() => _RoomFormViewState();
}

class _RoomFormViewState extends State<_RoomFormView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  final _notesController = TextEditingController();
  Room? _original;
  RoomType _type = RoomType.other;
  String? _projectId;

  bool get _isEdit => widget.roomId != null;

  @override
  void initState() {
    super.initState();
    final room = context.read<RoomsProvider>().byId(widget.roomId);
    _original = room;
    if (room != null) {
      _nameController.text = room.name;
      _areaController.text = room.areaM2.toString();
      _notesController.text = room.notes;
      _type = room.type;
      _projectId = room.projectId;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProjectsProvider>().load();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final editor = context.read<EntityEditorProvider<Room>>();
    if (editor.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final room = Room(
      id: widget.roomId ?? IdGenerator.next('room'),
      name: _nameController.text.trim(),
      type: _type,
      areaM2: Validators.parseNumber(_areaController.text)!,
      projectId: _projectId,
      notes: _notesController.text.trim(),
    );
    if (await editor.save(room, isNew: !_isEdit)) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Room updated' : 'Room created')),
      );
    }
  }

  Future<void> _delete() async {
    final editor = context.read<EntityEditorProvider<Room>>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirmDelete(
      context,
      title: 'Delete room?',
      message: '“${_original?.name ?? 'This room'}” will be removed permanently.',
    );
    if (!confirmed) return;
    if (await editor.delete(widget.roomId!)) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Room deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EntityEditorProvider<Room>>();
    final saving = editor.isSaving;
    final projects = context.watch<ProjectsProvider>().items;
    final missing = _isEdit && _original == null;
    final projectValue = projects.any((p) => p.id == _projectId) ? _projectId : null;

    return AppShell(
      currentRoute: AppRoutes.rooms,
      child: PageBody(
        maxWidth: 720,
        children: [
          PageHeader(
            title: _isEdit ? 'Edit Room' : 'New Room',
            subtitle: _isEdit ? 'Update the room details' : 'Add a room to renovate',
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
            const StatusBanner(message: 'This room no longer exists.')
          else
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: 'Room details',
                    subtitle: 'Name, type, area and the project it belongs to.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Name',
                          hint: 'e.g. Master Bathroom',
                          controller: _nameController,
                          enabled: !saving,
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              Validators.title(v, 'Enter a room name'),
                        ),
                        const SizedBox(height: 20),
                        ResponsiveRow(
                          breakpoint: 520,
                          children: [
                            AppDropdownField<RoomType>(
                              label: 'Type',
                              value: _type,
                              items: [
                                for (final t in RoomType.values)
                                  DropdownMenuItem(value: t, child: Text(t.label)),
                              ],
                              onChanged: saving
                                  ? null
                                  : (v) => setState(() => _type = v ?? _type),
                            ),
                            AppTextField(
                              label: 'Area (m²)',
                              hint: '12.5',
                              controller: _areaController,
                              enabled: !saving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: Validators.nonNegativeNumber,
                            ),
                          ],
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
                        AppTextField(
                          label: 'Notes (optional)',
                          hint: 'Measurements, constraints, ideas…',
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
                            : (_isEdit ? 'Save changes' : 'Create room'),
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
