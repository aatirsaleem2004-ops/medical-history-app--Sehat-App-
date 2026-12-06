import 'package:flutter/material.dart';

import '../../core/app_error.dart';
import '../../models/medical_record.dart';
import '../../state/app_state.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Validated create/edit dialog for a timeline [MedicalRecord].
/// Returns true when the record was saved to Google Drive.
Future<bool> showRecordForm(
  BuildContext context, {
  required AppState app,
  MedicalRecord? existing,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _RecordFormDialog(app: app, existing: existing),
  );
  return result ?? false;
}

class _RecordFormDialog extends StatefulWidget {
  final AppState app;
  final MedicalRecord? existing;

  const _RecordFormDialog({required this.app, this.existing});

  @override
  State<_RecordFormDialog> createState() => _RecordFormDialogState();
}

class _RecordFormDialogState extends State<_RecordFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _doctor;
  late final TextEditingController _tags;
  late DateTime _date;
  late RecordCategory _category;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _doctor = TextEditingController(text: e?.doctor ?? '');
    _tags = TextEditingController(text: e?.tags.join(', ') ?? '');
    _date = e?.date ?? DateTime.now();
    _category = e?.category ?? RecordCategory.visit;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _doctor.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final tags = _tags.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      final existing = widget.existing;
      final record = existing != null
          ? existing.copyWith(
              title: _title.text.trim(),
              date: _date,
              category: _category,
              description: _description.text.trim(),
              doctor: _doctor.text.trim(),
              tags: tags,
              updatedAt: DateTime.now(),
            )
          : MedicalRecord(
              title: _title.text.trim(),
              date: _date,
              category: _category,
              description: _description.text.trim(),
              doctor: _doctor.text.trim(),
              tags: tags,
            );
      await widget.app.records.save(record);
      if (!mounted) return;
      showSnack(
        context,
        existing == null ? 'Record added.' : 'Record updated.',
      );
      setState(() {
        _saving = false;
        _dirty = false;
      });
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, userMessageOf(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _saving || !_dirty) return;
        final discard = await showDiscardDialog(context);
        if (discard && context.mounted) {
          setState(() => _dirty = false);
          Navigator.of(context).pop(false);
        }
      },
      child: Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEdit ? 'Edit record' : 'Record event',
                    style: AppText.titleMd,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(labelText: 'Title *'),
                    textInputAction: TextInputAction.next,
                    validator: (v) => requiredValidator(v, 'a title'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DatePickerField(
                          label: 'Date',
                          value: _date,
                          onChanged: (d) {
                            setState(() => _date = d);
                            _markDirty();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppDropdownField<RecordCategory>(
                          label: 'Category',
                          value: _category,
                          items: RecordCategory.values,
                          labelOf: (c) => c.label,
                          onChanged: (c) {
                            if (c != null) {
                              setState(() => _category = c);
                              _markDirty();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    onChanged: (_) => _markDirty(),
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _doctor,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Doctor / provider',
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tags,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Tags (comma separated)',
                      hintText: 'Cardiology, Routine checkup',
                    ),
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 20),
                  FormActions(
                    saving: _saving,
                    onCancel: () => Navigator.of(context).pop(false),
                    onSave: _save,
                    saveLabel: isEdit ? 'Save changes' : 'Add record',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
