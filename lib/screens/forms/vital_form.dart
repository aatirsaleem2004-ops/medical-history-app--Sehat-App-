import 'package:flutter/material.dart';

import '../../core/app_error.dart';
import '../../models/vital.dart';
import '../../state/app_state.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Validated create/edit dialog for a [Vital] reading.
/// Returns true when the reading was saved to Google Drive.
Future<bool> showVitalForm(
  BuildContext context, {
  required AppState app,
  Vital? existing,
  VitalType? initialType,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _VitalFormDialog(
      app: app,
      existing: existing,
      initialType: initialType,
    ),
  );
  return result ?? false;
}

class _VitalFormDialog extends StatefulWidget {
  final AppState app;
  final Vital? existing;
  final VitalType? initialType;

  const _VitalFormDialog({
    required this.app,
    this.existing,
    this.initialType,
  });

  @override
  State<_VitalFormDialog> createState() => _VitalFormDialogState();
}

class _VitalFormDialogState extends State<_VitalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;

  late VitalType _type;
  late final TextEditingController _value;
  late final TextEditingController _unit;
  late final TextEditingController _status;
  late final TextEditingController _note;
  late DateTime _measuredAt;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType ?? VitalType.heartRate;
    _value = TextEditingController(text: e?.value ?? '');
    _unit = TextEditingController(text: e?.unit ?? _type.defaultUnit);
    _status = TextEditingController(text: e?.status ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _measuredAt = e?.measuredAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _value.dispose();
    _unit.dispose();
    _status.dispose();
    _note.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  TextInputType _keyboardFor(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure:
        return TextInputType.text; // e.g. 120/80
      case VitalType.temperature:
      case VitalType.weight:
      case VitalType.glucose:
        return const TextInputType.numberWithOptions(decimal: true);
      case VitalType.heartRate:
      case VitalType.spo2:
        return TextInputType.number;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final existing = widget.existing;
      final vital = existing != null
          ? existing.copyWith(
              type: _type,
              value: _value.text.trim(),
              unit: _unit.text.trim(),
              status: _status.text.trim(),
              measuredAt: _measuredAt,
              note: _note.text.trim(),
              updatedAt: DateTime.now(),
            )
          : Vital(
              type: _type,
              value: _value.text.trim(),
              unit: _unit.text.trim(),
              status: _status.text.trim(),
              measuredAt: _measuredAt,
              note: _note.text.trim(),
            );
      await widget.app.vitals.save(vital);
      if (!mounted) return;
      showSnack(
        context,
        existing == null ? 'Reading saved.' : 'Reading updated.',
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
                    isEdit ? 'Edit reading' : 'Add vital reading',
                    style: AppText.titleMd,
                  ),
                  const SizedBox(height: 16),
                  AppDropdownField<VitalType>(
                    label: 'Vital type',
                    value: _type,
                    items: VitalType.values,
                    labelOf: (t) => t.label,
                    onChanged: (t) {
                      if (t == null) return;
                      setState(() {
                        _type = t;
                        if (_unit.text.trim().isEmpty) {
                          _unit.text = t.defaultUnit;
                        }
                      });
                      _markDirty();
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _value,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Value *',
                            hintText: '72',
                          ),
                          keyboardType: _keyboardFor(_type),
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              requiredValidator(v, 'a value'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _unit,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Unit',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _status,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            hintText: 'Resting',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DateTimePickerField(
                          label: 'Measured at',
                          value: _measuredAt,
                          onChanged: (d) {
                            setState(() => _measuredAt = d);
                            _markDirty();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(labelText: 'Note'),
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 20),
                  FormActions(
                    saving: _saving,
                    onCancel: () => Navigator.of(context).pop(false),
                    onSave: _save,
                    saveLabel: isEdit ? 'Save changes' : 'Save reading',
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
