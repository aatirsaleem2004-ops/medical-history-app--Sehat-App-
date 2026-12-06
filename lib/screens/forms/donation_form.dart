import 'package:flutter/material.dart';

import '../../core/app_error.dart';
import '../../models/blood_donation.dart';
import '../../state/app_state.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Validated create/edit dialog for a [BloodDonation].
/// Returns true when the donation was saved to Google Drive.
Future<bool> showDonationForm(
  BuildContext context, {
  required AppState app,
  BloodDonation? existing,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _DonationFormDialog(app: app, existing: existing),
  );
  return result ?? false;
}

class _DonationFormDialog extends StatefulWidget {
  final AppState app;
  final BloodDonation? existing;

  const _DonationFormDialog({required this.app, this.existing});

  @override
  State<_DonationFormDialog> createState() => _DonationFormDialogState();
}

class _DonationFormDialogState extends State<_DonationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;

  late final TextEditingController _location;
  late final TextEditingController _notes;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _location = TextEditingController(text: e?.location ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _location.dispose();
    _notes.dispose();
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
      final donation = existing != null
          ? existing.copyWith(
              date: _date,
              location: _location.text.trim(),
              notes: _notes.text.trim(),
              updatedAt: DateTime.now(),
            )
          : BloodDonation(
              date: _date,
              location: _location.text.trim(),
              notes: _notes.text.trim(),
            );
      await widget.app.donations.save(donation);
      if (!mounted) return;
      showSnack(
        context,
        existing == null ? 'Donation added.' : 'Donation updated.',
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
                    isEdit ? 'Edit donation' : 'Log blood donation',
                    style: AppText.titleMd,
                  ),
                  const SizedBox(height: 16),
                  DatePickerField(
                    label: 'Donation date',
                    value: _date,
                    lastDate: DateTime.now(),
                    onChanged: (d) {
                      setState(() => _date = d);
                      _markDirty();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _location,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Location *',
                      hintText: 'City Blood Bank',
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        requiredValidator(v, 'the donation location'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    onChanged: (_) => _markDirty(),
                    decoration:
                        const InputDecoration(labelText: 'Notes'),
                    maxLines: 2,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 20),
                  FormActions(
                    saving: _saving,
                    onCancel: () => Navigator.of(context).pop(false),
                    onSave: _save,
                    saveLabel: isEdit ? 'Save changes' : 'Log donation',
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
