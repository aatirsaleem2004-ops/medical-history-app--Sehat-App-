import 'package:flutter/material.dart';

import '../../core/app_error.dart';
import '../../models/lab_report.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Validated create/edit dialog for a [LabReport], including a dynamic
/// metrics editor. Returns the saved report, or null when cancelled.
Future<LabReport?> showLabReportForm(
  BuildContext context, {
  required AppState app,
  LabReport? existing,
  LabCategory? initialCategory,
}) {
  return showDialog<LabReport>(
    context: context,
    builder: (_) => _LabReportFormDialog(
      app: app,
      existing: existing,
      initialCategory: initialCategory,
    ),
  );
}

class _MetricRow {
  final TextEditingController label = TextEditingController();
  final TextEditingController value = TextEditingController();
  final TextEditingController unit = TextEditingController();
  final TextEditingController ref = TextEditingController();
  bool normal = true;

  _MetricRow();

  _MetricRow.from(LabMetric m) {
    label.text = m.label;
    value.text = m.value;
    unit.text = m.unit;
    ref.text = m.ref;
    normal = m.normal;
  }

  void dispose() {
    label.dispose();
    value.dispose();
    unit.dispose();
    ref.dispose();
  }

  LabMetric toMetric() => LabMetric(
        label: label.text.trim(),
        value: value.text.trim(),
        unit: unit.text.trim(),
        ref: ref.text.trim(),
        normal: normal,
      );
}

class _LabReportFormDialog extends StatefulWidget {
  final AppState app;
  final LabReport? existing;
  final LabCategory? initialCategory;

  const _LabReportFormDialog({
    required this.app,
    this.existing,
    this.initialCategory,
  });

  @override
  State<_LabReportFormDialog> createState() => _LabReportFormDialogState();
}

class _LabReportFormDialogState extends State<_LabReportFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;

  late final TextEditingController _title;
  late final TextEditingController _lab;
  late final TextEditingController _impression;
  late final TextEditingController _radiologist;
  late DateTime _date;
  late LabCategory _category;
  final List<_MetricRow> _metrics = [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _lab = TextEditingController(text: e?.lab ?? '');
    _impression = TextEditingController(text: e?.impression ?? '');
    _radiologist = TextEditingController(text: e?.radiologist ?? '');
    _date = e?.date ?? DateTime.now();
    _category = e?.category ?? widget.initialCategory ?? LabCategory.general;
    if (e != null) {
      for (final m in e.metrics) {
        _metrics.add(_MetricRow.from(m));
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _lab.dispose();
    _impression.dispose();
    _radiologist.dispose();
    for (final m in _metrics) {
      m.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final metrics = _metrics
          .where((r) => r.label.text.trim().isNotEmpty)
          .map((r) => r.toMetric())
          .toList();
      final existing = widget.existing;
      final report = existing != null
          ? existing.copyWith(
              title: _title.text.trim(),
              lab: _lab.text.trim(),
              date: _date,
              category: _category,
              metrics: metrics,
              impression: _impression.text.trim(),
              radiologist: _radiologist.text.trim(),
              updatedAt: DateTime.now(),
            )
          : LabReport(
              title: _title.text.trim(),
              lab: _lab.text.trim(),
              date: _date,
              category: _category,
              metrics: metrics,
              impression: _impression.text.trim(),
              radiologist: _radiologist.text.trim(),
            );
      await widget.app.labReports.save(report);
      if (!mounted) return;
      showSnack(
        context,
        existing == null ? 'Report added.' : 'Report updated.',
      );
      setState(() {
        _saving = false;
        _dirty = false;
      });
      Navigator.of(context).pop(report);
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
          Navigator.of(context).pop();
        }
      },
      child: Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEdit ? 'Edit report' : 'Add lab report',
                    style: AppText.titleMd,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Report title *',
                      hintText: 'Complete Blood Count (CBC)',
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        requiredValidator(v, 'the report title'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _lab,
                          onChanged: (_) => _markDirty(),
                          decoration: const InputDecoration(
                            labelText: 'Lab / facility',
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DatePickerField(
                          label: 'Report date',
                          value: _date,
                          onChanged: (d) {
                            setState(() => _date = d);
                            _markDirty();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppDropdownField<LabCategory>(
                    label: 'Category',
                    value: _category,
                    items: LabCategory.values,
                    labelOf: (c) => c.label,
                    onChanged: (c) {
                      if (c != null) {
                        setState(() => _category = c);
                        _markDirty();
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Metrics', style: AppText.titleSm),
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _metrics.add(_MetricRow()));
                          _markDirty();
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add metric'),
                      ),
                    ],
                  ),
                  if (_metrics.isEmpty)
                    Text(
                      'No metrics yet — add rows like Glucose / 92 / mg/dL.',
                      style: AppText.bodySm
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  for (var i = 0; i < _metrics.length; i++)
                    _metricEditor(i, _metrics[i]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _impression,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Impression',
                      hintText: 'Diagnostic impression, if any',
                    ),
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _radiologist,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: 'Radiologist / reviewer',
                    ),
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 20),
                  FormActions(
                    saving: _saving,
                    onCancel: () => Navigator.of(context).pop(),
                    onSave: _save,
                    saveLabel: isEdit ? 'Save changes' : 'Add report',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metricEditor(int index, _MetricRow row) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.veryLightBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: row.label,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: 'Label',
                    hintText: 'Glucose',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: row.value,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: 'Value',
                    hintText: '92',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                ),
              ),
              IconButton(
                tooltip: 'Remove metric',
                icon: const Icon(
                  Icons.remove_circle_outline,
                  color: AppColors.blood,
                ),
                onPressed: () {
                  setState(() {
                    _metrics.removeAt(index).dispose();
                  });
                  _markDirty();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: row.unit,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: 'Unit',
                    hintText: 'mg/dL',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: row.ref,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: 'Reference',
                    hintText: '70 - 99',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: row.normal,
                    onChanged: (v) {
                      setState(() => row.normal = v ?? true);
                      _markDirty();
                    },
                  ),
                  const Text('Normal', style: AppText.bodySm),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
