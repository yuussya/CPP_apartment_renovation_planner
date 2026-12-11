import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/image_picker_helper.dart';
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
import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';
import 'package:apartment_renovation_planner/features/expenses/widgets/receipt_preview.dart';
import 'package:apartment_renovation_planner/state/editor_provider.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';

/// Створення (`expenseId == null`) або редагування витрати.
class ExpenseFormScreen extends StatelessWidget {
  const ExpenseFormScreen({super.key, this.expenseId});

  final String? expenseId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ExpenseEditorProvider(
        context.read<ExpensesProvider>(),
        context.read<StorageRepository>(),
        () => AppScope.of(context).auth.currentUser?.uid,
      ),
      child: _ExpenseFormView(expenseId: expenseId),
    );
  }
}

class _ExpenseFormView extends StatefulWidget {
  const _ExpenseFormView({required this.expenseId});

  final String? expenseId;

  @override
  State<_ExpenseFormView> createState() => _ExpenseFormViewState();
}

class _ExpenseFormViewState extends State<_ExpenseFormView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();
  final _notesController = TextEditingController();
  Expense? _original;
  ExpenseCategory _category = ExpenseCategory.materials;
  String? _projectId;
  DateTime? _date;
  PickedImage? _newReceipt;
  bool _removeReceipt = false;
  String? _pickError;

  bool get _isEdit => widget.expenseId != null;

  @override
  void initState() {
    super.initState();
    final expense = context.read<ExpensesProvider>().byId(widget.expenseId);
    _original = expense;
    if (expense != null) {
      _titleController.text = expense.title;
      _amountController.text = expense.amount.toString();
      _notesController.text = expense.notes;
      _category = expense.category;
      _projectId = expense.projectId;
      _setDate(expense.date);
    } else {
      _setDate(DateTime.now());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProjectsProvider>().load();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setDate(DateTime date) {
    _date = DateTime(date.year, date.month, date.day);
    _dateController.text = Formatters.date(date);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null && mounted) setState(() => _setDate(picked));
  }

  Future<void> _pickReceipt() async {
    try {
      final image = await pickImageFromGallery();
      if (image == null || !mounted) return;
      setState(() {
        _newReceipt = image;
        _removeReceipt = false;
        _pickError = null;
      });
    } catch (_) {
      if (mounted) setState(() => _pickError = 'Could not open the gallery.');
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final editor = context.read<ExpenseEditorProvider>();
    if (editor.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final expense = Expense(
      id: widget.expenseId ?? IdGenerator.next('expense'),
      title: _titleController.text.trim(),
      category: _category,
      amount: Validators.parseNumber(_amountController.text)!,
      date: _date!,
      projectId: _projectId,
      notes: _notesController.text.trim(),
      receiptUrl: _original?.receiptUrl,
      receiptPath: _original?.receiptPath,
    );
    final saved = await editor.saveExpense(
      expense,
      isNew: !_isEdit,
      previous: _original,
      receipt: _newReceipt,
      removeReceipt: _removeReceipt,
    );
    if (saved) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Expense updated' : 'Expense added')),
      );
    }
  }

  Future<void> _delete() async {
    final editor = context.read<ExpenseEditorProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirmDelete(
      context,
      title: 'Delete expense?',
      message: '“${_original?.title ?? 'This expense'}” will be removed from the budget.',
    );
    if (!confirmed) return;
    if (_original != null && await editor.deleteExpense(_original!)) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Expense deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<ExpenseEditorProvider>();
    final saving = editor.isSaving;
    final projects = context.watch<ProjectsProvider>().items;
    final missing = _isEdit && _original == null;
    final hasReceipt = !_removeReceipt &&
        (_newReceipt != null || (_original?.receiptUrl ?? '').isNotEmpty);
    final projectValue = projects.any((p) => p.id == _projectId) ? _projectId : null;

    return AppShell(
      currentRoute: AppRoutes.spendings,
      child: PageBody(
        maxWidth: 720,
        children: [
          PageHeader(
            title: _isEdit ? 'Edit Expense' : 'New Expense',
            subtitle: _isEdit
                ? 'Update the expense details'
                : 'Record a renovation expense',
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
            const StatusBanner(message: 'This expense no longer exists.')
          else
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: 'Expense details',
                    subtitle: 'What was bought or paid for, and how much.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Title',
                          hint: 'e.g. Kitchen cabinets',
                          controller: _titleController,
                          enabled: !saving,
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              Validators.title(v, 'Enter an expense title'),
                        ),
                        const SizedBox(height: 20),
                        ResponsiveRow(
                          breakpoint: 520,
                          children: [
                            AppTextField(
                              label: 'Amount (\$)',
                              hint: '1200',
                              controller: _amountController,
                              enabled: !saving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: Validators.positiveNumber,
                            ),
                            AppTextField(
                              label: 'Date',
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
                                  _date == null ? 'Select a date' : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        ResponsiveRow(
                          breakpoint: 520,
                          children: [
                            AppDropdownField<ExpenseCategory>(
                              label: 'Category',
                              value: _category,
                              items: [
                                for (final c in ExpenseCategory.values)
                                  DropdownMenuItem(value: c, child: Text(c.label)),
                              ],
                              onChanged: saving
                                  ? null
                                  : (v) =>
                                      setState(() => _category = v ?? _category),
                            ),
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
                          ],
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'Notes (optional)',
                          hint: 'Supplier, invoice number…',
                          controller: _notesController,
                          enabled: !saving,
                          maxLines: 3,
                          validator: (v) => Validators.optionalText(v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionCard(
                    title: 'Receipt photo',
                    subtitle: 'Stored in Firebase Cloud Storage (max 5 MB).',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: _newReceipt != null
                              ? Image.memory(
                                  _newReceipt!.bytes,
                                  height: 180,
                                  fit: BoxFit.cover,
                                )
                              : ReceiptPreview(
                                  url: _removeReceipt
                                      ? null
                                      : _original?.receiptUrl,
                                ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SecondaryButton(
                              label: hasReceipt ? 'Change photo' : 'Attach photo',
                              leading:
                                  const Icon(Icons.image_outlined, size: 18),
                              onPressed: saving ? null : _pickReceipt,
                            ),
                            if (hasReceipt)
                              SecondaryButton(
                                label: 'Remove',
                                onPressed: saving
                                    ? null
                                    : () => setState(() {
                                          _newReceipt = null;
                                          _removeReceipt = true;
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
                            : (_isEdit ? 'Save changes' : 'Add expense'),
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
