import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_error.dart';
import '../main.dart';
import '../models/attachment.dart';
import '../models/medical_record.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_header.dart';
import '../widgets/attachment_row.dart';
import '../widgets/chips.dart';
import '../widgets/state_views.dart';
import 'forms/record_form.dart';
import 'profile_settings_screen.dart';

/// Medical timeline: searchable, filterable chronological history grouped
/// by year, backed by Google Drive records.
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => TimelineScreenState();
}

class TimelineScreenState extends State<TimelineScreen> {
  late AppState _app;
  Future<List<MedicalRecord>>? _future;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  String _query = '';
  RecordCategory? _filter; // null = all
  final Map<int, GlobalKey> _yearKeys = {};
  String _avatarInitial = '?';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.isReady && _future == null) {
      _future = _load();
    }
  }

  Future<List<MedicalRecord>> _load() async {
    final records = await _app.records.listNewestFirst();
    final profile = await _app.profiles.load();
    final name = profile?.name.trim() ?? '';
    if (mounted && name.isNotEmpty) {
      setState(() => _avatarInitial = name[0].toUpperCase());
    }
    return records;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() => _future = _load());
  }

  /// Public refresh used by the shell's "Record Event" action.
  void refresh() => _refresh();

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()),
    );
  }

  List<MedicalRecord> _filtered(List<MedicalRecord> records) {
    final q = _query.trim().toLowerCase();
    return records.where((r) {
      if (_filter != null && r.category != _filter) return false;
      if (q.isEmpty) return true;
      return r.title.toLowerCase().contains(q) ||
          r.description.toLowerCase().contains(q) ||
          r.doctor.toLowerCase().contains(q) ||
          r.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  Map<int, List<MedicalRecord>> _byYear(List<MedicalRecord> records) {
    final map = <int, List<MedicalRecord>>{};
    for (final r in records) {
      map.putIfAbsent(r.date.year, () => []).add(r);
    }
    return map;
  }

  void _jumpToYear(int year) {
    final key = _yearKeys[year];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 400),
        alignment: 0.05,
      );
    }
  }

  Color _categoryColor(RecordCategory c) {
    switch (c) {
      case RecordCategory.visit:
        return AppColors.primary;
      case RecordCategory.lab:
        return AppColors.info;
      case RecordCategory.imaging:
        return AppColors.deepBlue;
      case RecordCategory.prescription:
        return AppColors.warning;
      case RecordCategory.note:
        return AppColors.textSecondary;
      case RecordCategory.vaccine:
        return AppColors.success;
      case RecordCategory.surgery:
        return AppColors.blood;
    }
  }

  IconData _categoryIcon(RecordCategory c) {
    switch (c) {
      case RecordCategory.visit:
        return Icons.monitor_heart_outlined;
      case RecordCategory.lab:
        return Icons.science_outlined;
      case RecordCategory.imaging:
        return Icons.image_outlined;
      case RecordCategory.prescription:
        return Icons.medication_outlined;
      case RecordCategory.note:
        return Icons.edit_note_outlined;
      case RecordCategory.vaccine:
        return Icons.vaccines_outlined;
      case RecordCategory.surgery:
        return Icons.healing_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AppHeader(
            subtitle: 'Timeline',
            connected: _app.isReady,
            avatarLabel: _avatarInitial,
            onProfileTap: _openProfile,
          ),
        ),
        Expanded(
          child: !_app.isReady
              ? ConnectDriveView(app: _app, feature: 'medical history')
              : FutureBuilder<List<MedicalRecord>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const LoadingView(
                        message: 'Loading your timeline…',
                      );
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        message: userMessageOf(snapshot.error!),
                        onRetry: _refresh,
                      );
                    }
                    final records = _filtered(snapshot.data!);
                    final years = _byYear(records);
                    final sortedYears = years.keys.toList()
                      ..sort((a, b) => b.compareTo(a));
                    for (final y in sortedYears) {
                      _yearKeys.putIfAbsent(y, () => GlobalKey());
                    }
                    final categoriesPresent = RecordCategory.values
                        .where((c) => snapshot.data!
                            .any((r) => r.category == c))
                        .toList();
                    return RefreshIndicator(
                      onRefresh: () async => _refresh(),
                      color: AppColors.primary,
                      child: ListView(
                        controller: _scrollController,
                        padding:
                            const EdgeInsets.fromLTRB(16, 16, 16, 110),
                        children: [
                          SearchField(
                            hint: 'Search visits, doctors, notes…',
                            controller: _searchController,
                            onChanged: (v) =>
                                setState(() => _query = v),
                          ),
                          const SizedBox(height: 14),
                          _filterChips(snapshot.data!, categoriesPresent),
                          const SizedBox(height: 14),
                          if (sortedYears.length > 1)
                            _yearJumpRow(sortedYears),
                          if (records.isEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 32),
                              child: EmptyView(
                                icon: Icons.menu_book_outlined,
                                title: _query.isNotEmpty || _filter != null
                                    ? 'No matching records'
                                    : 'No records yet',
                                subtitle: _query.isNotEmpty || _filter != null
                                    ? 'Try a different search or filter.'
                                    : 'Record your first medical event to start your timeline.',
                                actionLabel:
                                    _query.isNotEmpty || _filter != null
                                        ? null
                                        : 'Record event',
                                onAction: () async {
                                  final saved = await showRecordForm(
                                    context,
                                    app: _app,
                                  );
                                  if (saved) _refresh();
                                },
                              ),
                            )
                          else
                            for (final year in sortedYears)
                              _yearBlock(
                                year,
                                years[year]!,
                                isCurrent: year == DateTime.now().year,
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

  Widget _filterChips(
    List<MedicalRecord> all,
    List<RecordCategory> categories,
  ) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == 0) {
            return _filterChip(
              label: 'All',
              count: all.length,
              active: _filter == null,
              onTap: () => setState(() => _filter = null),
            );
          }
          final c = categories[i - 1];
          final count = all.where((r) => r.category == c).length;
          return _filterChip(
            label: c.label,
            count: count,
            dot: _categoryColor(c),
            active: _filter == c,
            onTap: () => setState(
              () => _filter = _filter == c ? null : c,
            ),
          );
        },
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required int count,
    required bool active,
    required VoidCallback onTap,
    Color? dot,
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
            if (dot != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dot,
                  shape: BoxShape.circle,
                ),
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
                  color: active
                      ? Colors.white
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _yearJumpRow(List<int> years) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_month_outlined,
            size: 16,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            'Jump to:',
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final y in years)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => _jumpToYear(y),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '$y',
                            style: AppText.labelLg.copyWith(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _yearBlock(int year, List<MedicalRecord> events,
      {required bool isCurrent}) {
    return Column(
      key: _yearKeys[year],
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isCurrent
                    ? AppColors.deepBlue
                    : AppColors.neutralBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCurrent ? Icons.flag_outlined : Icons.history,
                color:
                    isCurrent ? Colors.white : AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text('$year', style: AppText.titleLg),
            const SizedBox(width: 8),
            StatusChip(
              label: '${events.length} event${events.length == 1 ? '' : 's'}',
              tone: isCurrent ? ChipTone.sage : ChipTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < events.length; i++)
          _timelineRow(
            events[i],
            isLast: i == events.length - 1,
          ),
      ],
    );
  }

  Widget _timelineRow(MedicalRecord record, {required bool isLast}) {
    final accent = _categoryColor(record.category);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: CustomPaint(
              painter: _TrackPainter(
                dotColor: accent,
                drawLine: !isLast,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _RecordCard(
                key: ValueKey(record.id),
                app: _app,
                record: record,
                accent: accent,
                icon: _categoryIcon(record.category),
                onChanged: _refresh,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A single timeline event card with edit/delete and attachments.
class _RecordCard extends StatefulWidget {
  final AppState app;
  final MedicalRecord record;
  final Color accent;
  final IconData icon;
  final VoidCallback onChanged;

  const _RecordCard({
    super.key,
    required this.app,
    required this.record,
    required this.accent,
    required this.icon,
    required this.onChanged,
  });

  @override
  State<_RecordCard> createState() => _RecordCardState();
}

class _RecordCardState extends State<_RecordCard> {
  late Future<List<Attachment>> _attachments;

  @override
  void initState() {
    super.initState();
    _attachments = widget.app.attachments.forRecord(widget.record.id);
  }

  void _reloadAttachments() {
    setState(() {
      _attachments = widget.app.attachments.forRecord(widget.record.id);
    });
  }

  Future<void> _edit() async {
    final saved = await showRecordForm(
      context,
      app: widget.app,
      existing: widget.record,
    );
    if (saved) widget.onChanged();
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete record?',
      message: '“${widget.record.title}” will be permanently removed from '
          'Google Drive. Attached documents stay in Drive unless you delete '
          'them individually.',
    );
    if (!confirmed || !mounted) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Deleting…',
      successMessage: 'Record deleted.',
      action: () => widget.app.records.delete(widget.record.id),
    );
    if (ok) widget.onChanged();
  }

  Future<void> _upload() async {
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
          ownerRecordId: widget.record.id,
          ownerKind: 'medicalRecord',
        );
        await widget.app.records.save(
          widget.record.copyWith(
            attachmentIds: [
              ...widget.record.attachmentIds,
              attachment.id,
            ],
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

  Future<void> _deleteAttachment(Attachment a) async {
    await widget.app.attachments.deleteWithFile(a.id);
    final ids = widget.record.attachmentIds.where((id) => id != a.id).toList();
    await widget.app.records.save(
      widget.record.copyWith(attachmentIds: ids, updatedAt: DateTime.now()),
    );
    _reloadAttachments();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: widget.accent,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('MMMM d, yyyy').format(record.date),
                                style: AppText.bodySm,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                record.title,
                                style: AppText.titleSm.copyWith(
                                  fontSize: 17,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusChip(
                          label: record.category.label,
                          tone: record.category == RecordCategory.surgery
                              ? ChipTone.blood
                              : ChipTone.sage,
                        ),
                      ],
                    ),
                    if (record.doctor.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: widget.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              widget.icon,
                              size: 17,
                              color: widget.accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              record.doctor,
                              style: AppText.labelLg.copyWith(fontSize: 13.5),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (record.description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        record.description,
                        style: AppText.bodyMd.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                    if (record.tags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in record.tags)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.neutralBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                t,
                                style: AppText.labelMd.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                        ],
                      ),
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
                          onTap: _upload,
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
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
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
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: _edit,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit'),
                        ),
                        TextButton.icon(
                          onPressed: _delete,
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: AppColors.blood,
                          ),
                          label: const Text(
                            'Delete',
                            style: TextStyle(color: AppColors.blood),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dashed vertical track with a colored node dot at the top.
class _TrackPainter extends CustomPainter {
  final Color dotColor;
  final bool drawLine;

  _TrackPainter({required this.dotColor, required this.drawLine});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    if (drawLine) {
      final paint = Paint()
        ..color = AppColors.border
        ..strokeWidth = 2;
      const dash = 5.0;
      const gap = 5.0;
      var y = 26.0;
      while (y < size.height) {
        canvas.drawLine(Offset(cx, y), Offset(cx, y + dash), paint);
        y += dash + gap;
      }
    }
    canvas.drawCircle(Offset(cx, 14), 7, Paint()..color = dotColor);
    canvas.drawCircle(
      Offset(cx, 14),
      7,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawCircle(Offset(cx, 14), 2.6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
