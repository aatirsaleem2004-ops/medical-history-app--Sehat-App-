import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_error.dart';
import '../core/file_download.dart';
import '../main.dart';
import '../models/attachment.dart';
import '../models/lab_report.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_header.dart';
import '../widgets/attachment_row.dart';
import '../widgets/chips.dart';
import '../widgets/painters.dart';
import '../widgets/state_views.dart';
import 'forms/lab_report_form.dart';
import 'profile_settings_screen.dart';

/// Lab reports & diagnostics: searchable, filterable clinical records with
/// biomarker metrics, document upload/download, and metric trends.
class LabReportsScreen extends StatefulWidget {
  const LabReportsScreen({super.key});

  @override
  State<LabReportsScreen> createState() => _LabReportsScreenState();
}

enum _LabFilter { all, blood, imaging }

class _LabReportsScreenState extends State<LabReportsScreen> {
  late AppState _app;
  Future<List<LabReport>>? _future;
  final _searchController = TextEditingController();
  String _query = '';
  _LabFilter _filter = _LabFilter.all;
  String _avatarInitial = '?';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.isReady && _future == null) {
      _future = _load();
    }
  }

  Future<List<LabReport>> _load() async {
    final reports = await _app.labReports.listNewestFirst();
    final profile = await _app.profiles.load();
    final name = profile?.name.trim() ?? '';
    if (mounted && name.isNotEmpty) {
      setState(() => _avatarInitial = name[0].toUpperCase());
    }
    return reports;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() => _future = _load());
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()),
    );
  }

  List<LabReport> _filtered(List<LabReport> reports) {
    final q = _query.trim().toLowerCase();
    return reports.where((r) {
      switch (_filter) {
        case _LabFilter.all:
          break;
        case _LabFilter.blood:
          if (r.category != LabCategory.blood) return false;
        case _LabFilter.imaging:
          if (r.category != LabCategory.imaging) return false;
      }
      if (q.isEmpty) return true;
      return r.title.toLowerCase().contains(q) ||
          r.lab.toLowerCase().contains(q) ||
          r.metrics.any((m) => m.label.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AppHeader(
            subtitle: 'Lab Reports',
            connected: _app.isReady,
            avatarLabel: _avatarInitial,
            onProfileTap: _openProfile,
          ),
        ),
        Expanded(
          child: !_app.isReady
              ? ConnectDriveView(app: _app, feature: 'lab reports')
              : FutureBuilder<List<LabReport>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const LoadingView(
                        message: 'Loading your lab reports…',
                      );
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        message: userMessageOf(snapshot.error!),
                        onRetry: _refresh,
                      );
                    }
                    final all = snapshot.data!;
                    final reports = _filtered(all);
                    return RefreshIndicator(
                      onRefresh: () async => _refresh(),
                      color: AppColors.primary,
                      child: ListView(
                        padding:
                            const EdgeInsets.fromLTRB(16, 16, 16, 110),
                        children: [
                          SearchField(
                            hint: 'Search lab tests, biomarkers…',
                            controller: _searchController,
                            onChanged: (v) =>
                                setState(() => _query = v),
                          ),
                          const SizedBox(height: 14),
                          _filterChips(all),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Clinical Records',
                                style: AppText.titleMd
                                    .copyWith(fontSize: 17),
                              ),
                              Text(
                                '${reports.length} report${reports.length == 1 ? '' : 's'}',
                                style: AppText.bodySm,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (reports.isEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 24),
                              child: EmptyView(
                                icon: Icons.science_outlined,
                                title: _query.isNotEmpty ||
                                        _filter != _LabFilter.all
                                    ? 'No matching reports'
                                    : 'No lab reports yet',
                                subtitle: _query.isNotEmpty ||
                                        _filter != _LabFilter.all
                                    ? 'Try a different search or filter.'
                                    : 'Upload a report or add one manually to get started.',
                                actionLabel: _query.isNotEmpty ||
                                        _filter != _LabFilter.all
                                    ? null
                                    : 'Add report',
                                onAction: _addReport,
                              ),
                            )
                          else
                            for (final r in reports)
                              _ReportCard(
                                key: ValueKey(r.id),
                                app: _app,
                                report: r,
                                allReports: all,
                                onChanged: _refresh,
                              ),
                          const SizedBox(height: 6),
                          ElevatedButton.icon(
                            onPressed: () => _uploadReportFile(all),
                            icon: const Icon(
                              Icons.cloud_upload_outlined,
                              size: 20,
                            ),
                            label: const Text('Scan or Upload New Report'),
                            style: ElevatedButton.styleFrom(
                              minimumSize:
                                  const Size(double.infinity, 54),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChips(List<LabReport> all) {
    final bloodCount =
        all.where((r) => r.category == LabCategory.blood).length;
    final imagingCount =
        all.where((r) => r.category == LabCategory.imaging).length;
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip(
            'All Reports',
            count: all.length,
            active: _filter == _LabFilter.all,
            onTap: () => setState(() => _filter = _LabFilter.all),
          ),
          const SizedBox(width: 8),
          _chip(
            'Blood Work',
            count: bloodCount,
            icon: Icons.bloodtype_outlined,
            iconColor: AppColors.blood,
            active: _filter == _LabFilter.blood,
            onTap: () => setState(() => _filter = _LabFilter.blood),
          ),
          const SizedBox(width: 8),
          _chip(
            'Imaging',
            count: imagingCount,
            icon: Icons.image_outlined,
            iconColor: AppColors.deepBlue,
            active: _filter == _LabFilter.imaging,
            onTap: () => setState(() => _filter = _LabFilter.imaging),
          ),
        ],
      ),
    );
  }

  Widget _chip(
    String label, {
    required int count,
    required bool active,
    required VoidCallback onTap,
    IconData? icon,
    Color? iconColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.deepBlue : AppColors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? AppColors.deepBlue : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: active ? Colors.white : iconColor,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppText.labelLg.copyWith(
                fontSize: 13,
                color: active ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.25)
                    : AppColors.neutralBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: AppText.labelSm.copyWith(
                  color:
                      active ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addReport() async {
    final saved = await showLabReportForm(context, app: _app);
    if (saved != null) _refresh();
  }

  /// Upload flow: pick a file, then attach it to an existing report or a
  /// brand-new one created on the spot.
  Future<void> _uploadReportFile(List<LabReport> all) async {
    PickedUpload? picked;
    try {
      picked = await pickUploadFile();
    } catch (e) {
      if (mounted) showSnack(context, userMessageOf(e), isError: true);
      return;
    }
    if (picked == null || !mounted) return;
    final upload = picked;

    final choice = await _uploadTargetSheet(all);
    if (choice == null || !mounted) return; // dismissed

    if (choice.isNew) {
      // Create the report first so the attachment has a real owner.
      final report = await showLabReportForm(context, app: _app);
      if (report == null || !mounted) return;
      final ok = await runWithProgress(
        context,
        dialogTitle: 'Uploading ${upload.fileName}…',
        successMessage: 'Report and document saved.',
        action: () async {
          final attachment = await uploadPickedFile(
            app: _app,
            picked: upload,
            ownerRecordId: report.id,
            ownerKind: 'labReport',
          );
          await _app.labReports.save(
            report.copyWith(
              attachmentIds: [...report.attachmentIds, attachment.id],
              updatedAt: DateTime.now(),
            ),
          );
        },
      );
      if (ok) _refresh();
    } else {
      final report = choice.report!;
      final ok = await runWithProgress(
        context,
        dialogTitle: 'Uploading ${upload.fileName}…',
        successMessage: 'Document uploaded.',
        action: () async {
          final attachment = await uploadPickedFile(
            app: _app,
            picked: upload,
            ownerRecordId: report.id,
            ownerKind: 'labReport',
          );
          await _app.labReports.save(
            report.copyWith(
              attachmentIds: [...report.attachmentIds, attachment.id],
              updatedAt: DateTime.now(),
            ),
          );
        },
      );
      if (ok) _refresh();
    }
  }

  /// Returns null when dismissed; otherwise the chosen target.
  Future<_UploadChoice?> _uploadTargetSheet(List<LabReport> all) {
    return showModalBottomSheet<_UploadChoice>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Attach document to…', style: AppText.titleMd),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.add_circle_outline,
                        color: AppColors.deepBlue,
                      ),
                      title: const Text('Create new report'),
                      onTap: () => Navigator.of(context).pop(
                        const _UploadChoice(isNew: true),
                      ),
                    ),
                    if (all.isNotEmpty) const Divider(),
                    for (final r in all.take(20))
                      ListTile(
                        leading: const Icon(
                          Icons.description_outlined,
                          color: AppColors.textSecondary,
                        ),
                        title: Text(
                          r.title,
                          style: AppText.labelLg.copyWith(fontSize: 13.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          DateFormat('MMM d, yyyy').format(r.date),
                          style: AppText.bodySm,
                        ),
                        onTap: () => Navigator.of(context)
                            .pop(_UploadChoice(report: r)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadChoice {
  final bool isNew;
  final LabReport? report;

  const _UploadChoice({this.isNew = false, this.report});
}

/// A single lab report card with metrics, attachments, and actions.
class _ReportCard extends StatefulWidget {
  final AppState app;
  final LabReport report;
  final List<LabReport> allReports;
  final VoidCallback onChanged;

  const _ReportCard({
    super.key,
    required this.app,
    required this.report,
    required this.allReports,
    required this.onChanged,
  });

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  late Future<List<Attachment>> _attachments;

  @override
  void initState() {
    super.initState();
    _attachments = widget.app.attachments.forRecord(widget.report.id);
  }

  void _reloadAttachments() {
    setState(() {
      _attachments = widget.app.attachments.forRecord(widget.report.id);
    });
  }

  (String, ChipTone) _statusOf(LabReport r) {
    if (r.metrics.isEmpty) return ('No metrics', ChipTone.neutral);
    final abnormal = r.metrics.where((m) => !m.normal).toList();
    if (abnormal.isEmpty) return ('All normal', ChipTone.success);
    return (
      '${abnormal.length} outside range',
      ChipTone.warning,
    );
  }

  Future<void> _edit() async {
    final saved = await showLabReportForm(
      context,
      app: widget.app,
      existing: widget.report,
    );
    if (saved != null) widget.onChanged();
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete report?',
      message: '“${widget.report.title}” will be removed from Google Drive. '
          'Attached documents stay in Drive unless you delete them '
          'individually.',
    );
    if (!confirmed || !mounted) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Deleting…',
      successMessage: 'Report deleted.',
      action: () => widget.app.labReports.delete(widget.report.id),
    );
    if (ok) widget.onChanged();
  }

  Future<void> _deleteAttachment(Attachment a) async {
    await widget.app.attachments.deleteWithFile(a.id);
    final ids =
        widget.report.attachmentIds.where((id) => id != a.id).toList();
    await widget.app.labReports.save(
      widget.report.copyWith(attachmentIds: ids, updatedAt: DateTime.now()),
    );
    _reloadAttachments();
    widget.onChanged();
  }

  Future<void> _trends() async {
    final title = widget.report.title.trim().toLowerCase();
    final series = widget.allReports
        .where((r) => r.title.trim().toLowerCase() == title)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _TrendsDialog(
        reportTitle: widget.report.title,
        series: series,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final status = _statusOf(r);
    final isBlood = r.category == LabCategory.blood;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(
                    icon: isBlood
                        ? Icons.bloodtype_outlined
                        : r.category == LabCategory.imaging
                            ? Icons.image_outlined
                            : Icons.science_outlined,
                    bg: isBlood
                        ? AppColors.bloodSoft
                        : AppColors.softBlue,
                    fg: isBlood
                        ? AppColors.blood
                        : AppColors.deepBlue,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          style: AppText.titleSm.copyWith(fontSize: 16),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${r.lab.isEmpty ? 'Lab report' : r.lab}  •  '
                          '${DateFormat('MMM d, yyyy').format(r.date)}',
                          style: AppText.bodySm,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: status.$1.toUpperCase(),
                    tone: status.$2,
                  ),
                ],
              ),
              if (r.metrics.isNotEmpty) ...[
                const SizedBox(height: 14),
                _metricsGrid(r),
              ],
              if (r.impression.isNotEmpty) ...[
                const SizedBox(height: 12),
                if (r.category == LabCategory.imaging)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const XrayThumbnail(),
                      const SizedBox(width: 12),
                      Expanded(child: _impressionBody(r)),
                    ],
                  )
                else
                  _impressionBody(r),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Documents',
                    style: AppText.labelMd.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _uploadToThis(r),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.upload_file_outlined,
                          size: 16,
                          color: AppColors.deepBlue,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Upload',
                          style: AppText.labelLg.copyWith(
                            color: AppColors.deepBlue,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<Attachment>>(
                future: _attachments,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Text(
                      'Could not load documents.',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.error,
                      ),
                    );
                  }
                  return AttachmentList(
                    app: widget.app,
                    attachments: snapshot.data!,
                    onDelete: _deleteAttachment,
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _actionButton(
                      Icons.visibility_outlined,
                      'View',
                      AppColors.softBlue,
                      AppColors.deepBlue,
                      _viewFirstDocument,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _actionButton(
                      Icons.show_chart,
                      'Trends',
                      AppColors.infoBg,
                      AppColors.info,
                      _trends,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _actionButton(
                      Icons.edit_outlined,
                      'Edit',
                      AppColors.neutralBg,
                      AppColors.textPrimary,
                      _edit,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _actionButton(
                      Icons.delete_outline,
                      'Delete',
                      AppColors.bloodSoft,
                      AppColors.blood,
                      _delete,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _impressionBody(LabReport r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'IMPRESSION',
          style: AppText.eyebrow.copyWith(fontSize: 9.5),
        ),
        const SizedBox(height: 4),
        Text(
          r.impression,
          style: AppText.bodyMd.copyWith(height: 1.45),
        ),
        if (r.radiologist.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            r.radiologist,
            style: AppText.labelMd.copyWith(
              color: AppColors.deepBlue,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _metricsGrid(LabReport r) {
    final count = r.metrics.length;
    final columns = count >= 3 ? 3 : 2;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: columns == 3 ? 0.92 : 1.35,
      ),
      itemCount: count,
      itemBuilder: (context, i) => _metricWell(r.metrics[i]),
    );
  }

  Widget _metricWell(LabMetric m) {
    final well = m.normal ? AppColors.softBlue : AppColors.bloodSoft;
    final valueColor = m.normal ? AppColors.textPrimary : AppColors.blood;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: well,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  m.label.toUpperCase(),
                  style: AppText.labelSm.copyWith(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (m.normal)
                const Icon(
                  Icons.check_circle_outline,
                  size: 14,
                  color: AppColors.success,
                )
              else
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: AppColors.warning,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  m.value,
                  style: AppText.metric(20).copyWith(color: valueColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 3),
              Text(m.unit, style: AppText.unit.copyWith(fontSize: 11)),
            ],
          ),
          if (m.ref.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              m.ref,
              style: AppText.bodySm.copyWith(
                fontSize: 9.5,
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionButton(
    IconData icon,
    String label,
    Color bg,
    Color fg,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: AppText.labelMd.copyWith(color: fg, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadToThis(LabReport r) async {
    PickedUpload? picked;
    try {
      picked = await pickUploadFile();
    } catch (e) {
      if (mounted) showSnack(context, userMessageOf(e), isError: true);
      return;
    }
    if (picked == null || !mounted) return;
    final upload = picked;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Uploading ${upload.fileName}…',
      successMessage: 'Document uploaded.',
      action: () async {
        final attachment = await uploadPickedFile(
          app: widget.app,
          picked: upload,
          ownerRecordId: r.id,
          ownerKind: 'labReport',
        );
        await widget.app.labReports.save(
          r.copyWith(
            attachmentIds: [...r.attachmentIds, attachment.id],
            updatedAt: DateTime.now(),
          ),
        );
      },
    );
    if (ok) {
      _reloadAttachments();
      widget.onChanged();
    }
  }

  /// Downloads the newest attachment and opens it (or reports that there
  /// is nothing to view yet).
  Future<void> _viewFirstDocument() async {
    final attachments =
        await widget.app.attachments.forRecord(widget.report.id);
    if (!mounted) return;
    if (attachments.isEmpty) {
      showSnack(
        context,
        'No documents uploaded for this report yet — use Upload first.',
      );
      return;
    }
    final a = attachments.first;
    await runWithProgress(
      context,
      dialogTitle: 'Downloading ${a.fileName}…',
      successMessage: '${a.fileName} ready',
      action: () async {
        final exists = await widget.app.drive.fileExists(a.driveFileId);
        if (!exists) {
          throw const NotFoundException('The document file');
        }
        final bytes =
            await widget.app.drive.downloadBytes(a.driveFileId);
        await saveAndOpenFile(
          fileName: a.fileName,
          bytes: bytes,
          mimeType: a.mimeType,
        );
      },
    );
  }
}

/// Metric history across reports sharing the same title.
class _TrendsDialog extends StatelessWidget {
  final String reportTitle;
  final List<LabReport> series;

  const _TrendsDialog({
    required this.reportTitle,
    required this.series,
  });

  @override
  Widget build(BuildContext context) {
    final labels = <String>[];
    for (final r in series) {
      for (final m in r.metrics) {
        if (!labels.contains(m.label)) labels.add(m.label);
      }
    }
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(maxWidth: 600, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Trends', style: AppText.titleMd),
              const SizedBox(height: 4),
              Text(
                reportTitle,
                style: AppText.bodyMd.copyWith(
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Values are shown as recorded — no interpretation is made.',
                style: AppText.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: series.length < 2 || labels.isEmpty
                    ? Center(
                        child: Text(
                          series.length < 2
                              ? 'Add another report with the same title to see trends over time.'
                              : 'This report has no metrics to trend.',
                          style: AppText.bodyMd.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            columns: [
                              const DataColumn(
                                label: Text('Metric'),
                              ),
                              for (final r in series)
                                DataColumn(
                                  label: Text(
                                    DateFormat('MMM d, yyyy')
                                        .format(r.date),
                                  ),
                                ),
                            ],
                            rows: [
                              for (final label in labels)
                                DataRow(
                                  cells: [
                                    DataCell(Text(label)),
                                    for (final r in series)
                                      DataCell(
                                        Text(
                                          _cellFor(r, label),
                                          style: AppText.metric(13),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _cellFor(LabReport r, String label) {
    for (final m in r.metrics) {
      if (m.label == label) {
        return m.unit.isEmpty ? m.value : '${m.value} ${m.unit}';
      }
    }
    return '—';
  }
}
