import 'package:flutter/material.dart';

import '../../core/app_error.dart';
import '../../models/appointment.dart';
import '../../state/app_state.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Validated create/edit dialog for an [Appointment].
/// Returns true when the appointment was saved to Google Drive.
Future<bool> showAppointmentForm(
  BuildContext context, {
  required AppState app,
  Appointment? existing,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _AppointmentFormDialog(app: app, existing: existing),
  );
  return result ?? false;
}

class _AppointmentFormDialog extends StatefulWidget {
  final AppState app;
  final Appointment? existing;

  const _AppointmentFormDialog({required this.app, this.existing});

  @override
  State<_AppointmentFormDialog> createState() => _AppointmentFormDialogState();
}

class _AppointmentFormDialogState extends State<_AppointmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;

  late final TextEditingController _doctor;
  late final TextEditingController _type;
  late final TextEditingController _location;
  late final TextEditingController _notes;
  late DateTime _dateTime;
  late AppointmentStatus _status;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _doctor = TextEditingController(text: e?.doctor ?? '');
    _type = TextEditingController(text: e?.type ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _dateTime = e?.dateTime ??
        DateTime.now().add(const Duration(days: 1)).copyWith(
              hour: 10,
              minute: 30,
              second: 0,
              millisecond: 0,
            );
    _status = e?.status ?? AppointmentStatus.upcoming;
  }

  @override
  void dispose() {
    _doctor.dispose();
    _type.dispose();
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
      final appointment = existing != null
          ? existing.copyWith(
              doctor: _doctor.text.trim(),
              type: _type.text.trim(),
              dateTime: _dateTime,
              location: _location.text.trim(),
              notes: _notes.text.trim(),
              status: _status,
              updatedAt: DateTime.now(),
            )
          : Appointment(
              doctor: _doctor.text.trim(),
              type: _type.text.trim(),
              dateTime: _dateTime,
              location: _location.text.trim(),
              notes: _notes.text.trim(),
              status: AppointmentStatus.upcoming,
            );
      await widget.app.appointments.save(appointment);
      if (!mounted) return;
      showSnack(
        context,
        existing == null ? 'Appointment added.' : 'Appointment updated.',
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
                    isEdit ? 'Edit appointment' : 'Add appointment',
                    style: AppText.titleMd,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _doctor,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Doctor *',
                      hintText: 'Dr. Emily Chen',
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        requiredValidator(v, "the doctor's name"),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _type,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Visit type',
                      hintText: 'Cardiology Follow-up',
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  DateTimePickerField(
                    label: 'Date & time',
                    value: _dateTime,
                    onChanged: (d) {
                      setState(() => _dateTime = d);
                      _markDirty();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _location,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      hintText: 'St. Jude Medical Clinic, Suite 402',
                    ),
                    textInputAction: TextInputAction.next,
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
                  if (isEdit) ...[
                    const SizedBox(height: 12),
                    AppDropdownField<AppointmentStatus>(
                      label: 'Status',
                      value: _status,
                      items: AppointmentStatus.values,
                      labelOf: (s) => s.label,
                      onChanged: (s) {
                        if (s != null) {
                          setState(() => _status = s);
                          _markDirty();
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  FormActions(
                    saving: _saving,
                    onCancel: () => Navigator.of(context).pop(false),
                    onSave: _save,
                    saveLabel: isEdit ? 'Save changes' : 'Add appointment',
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
