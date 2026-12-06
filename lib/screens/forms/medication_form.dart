import 'package:flutter/material.dart';

import '../../core/app_error.dart';
import '../../models/medication.dart';
import '../../state/app_state.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Validated create/edit dialog for a [Medication].
/// Returns true when the medication was saved to Google Drive.
Future<bool> showMedicationForm(
  BuildContext context, {
  required AppState app,
  Medication? existing,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _MedicationFormDialog(app: app, existing: existing),
  );
  return result ?? false;
}

class _MedicationFormDialog extends StatefulWidget {
  final AppState app;
  final Medication? existing;

  const _MedicationFormDialog({required this.app, this.existing});

  @override
  State<_MedicationFormDialog> createState() => _MedicationFormDialogState();
}

class _MedicationFormDialogState extends State<_MedicationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;

  late final TextEditingController _name;
  late final TextEditingController _strength;
  late final TextEditingController _schedule;
  late final TextEditingController _instruction;
  late final TextEditingController _category;
  late final TextEditingController _prescriber;
  late final TextEditingController _pharmacy;
  late final TextEditingController _pharmacyPhone;
  late final TextEditingController _refillInfo;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _strength = TextEditingController(text: e?.strength ?? '');
    _schedule = TextEditingController(text: e?.schedule ?? '');
    _instruction = TextEditingController(text: e?.instruction ?? '');
    _category = TextEditingController(text: e?.category ?? '');
    _prescriber = TextEditingController(text: e?.prescriber ?? '');
    _pharmacy = TextEditingController(text: e?.pharmacy ?? '');
    _pharmacyPhone = TextEditingController(text: e?.pharmacyPhone ?? '');
    _refillInfo = TextEditingController(text: e?.refillInfo ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _strength.dispose();
    _schedule.dispose();
    _instruction.dispose();
    _category.dispose();
    _prescriber.dispose();
    _pharmacy.dispose();
    _pharmacyPhone.dispose();
    _refillInfo.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final existing = widget.existing;
      final med = existing != null
          ? existing.copyWith(
              name: _name.text.trim(),
              strength: _strength.text.trim(),
              schedule: _schedule.text.trim(),
              instruction: _instruction.text.trim(),
              category: _category.text.trim(),
              prescriber: _prescriber.text.trim(),
              pharmacy: _pharmacy.text.trim(),
              pharmacyPhone: _pharmacyPhone.text.trim(),
              refillInfo: _refillInfo.text.trim(),
              updatedAt: DateTime.now(),
            )
          : Medication(
              name: _name.text.trim(),
              strength: _strength.text.trim(),
              schedule: _schedule.text.trim(),
              instruction: _instruction.text.trim(),
              category: _category.text.trim(),
              prescriber: _prescriber.text.trim(),
              pharmacy: _pharmacy.text.trim(),
              pharmacyPhone: _pharmacyPhone.text.trim(),
              refillInfo: _refillInfo.text.trim(),
            );
      await widget.app.medications.save(med);
      if (!mounted) return;
      showSnack(
        context,
        existing == null ? 'Medication added.' : 'Medication updated.',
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
                    isEdit ? 'Edit medication' : 'Add medication',
                    style: AppText.titleMd,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    onChanged: (_) => _markDirty(),
                    decoration:
                        const InputDecoration(labelText: 'Medication name *'),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        requiredValidator(v, 'the medication name'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _strength,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Strength *',
                            hintText: '20 mg',
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              requiredValidator(v, 'the strength'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _schedule,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Schedule *',
                            hintText: 'Morning 8:00 AM',
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              requiredValidator(v, 'the schedule'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _instruction,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Instructions',
                      hintText: '1 tablet with breakfast',
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _category,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            hintText: 'Heart Health',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _prescriber,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Prescriber',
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
                          controller: _pharmacy,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Pharmacy',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _pharmacyPhone,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Pharmacy phone',
                          ),
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: phoneValidator,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _refillInfo,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Refill info',
                      hintText: 'Rx #92847193 • Refills: 2 left',
                    ),
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 20),
                  FormActions(
                    saving: _saving,
                    onCancel: () => Navigator.of(context).pop(false),
                    onSave: _save,
                    saveLabel: isEdit ? 'Save changes' : 'Add medication',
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
