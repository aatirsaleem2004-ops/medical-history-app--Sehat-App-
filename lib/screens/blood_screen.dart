import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_error.dart';
import '../main.dart';
import '../models/blood_donation.dart';
import '../models/lab_report.dart';
import '../models/patient_profile.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_header.dart';
import '../widgets/chips.dart';
import '../widgets/state_views.dart';
import 'forms/donation_form.dart';
import 'forms/lab_report_form.dart';
import 'profile_settings_screen.dart';

/// Blood section: red-accented identity on white surfaces. Blood group,
/// blood-test records, and donation history — no clinical interpretations.
class BloodScreen extends StatefulWidget {
  const BloodScreen({super.key});

  @override
  State<BloodScreen> createState() => _BloodScreenState();
}

class _BloodData {
  final PatientProfile? profile;
  final List<LabReport> bloodTests;
  final List<BloodDonation> donations;

  _BloodData({
    required this.profile,
    required this.bloodTests,
    required this.donations,
  });
}

class _BloodScreenState extends State<BloodScreen> {
  late AppState _app;
  Future<_BloodData>? _future;
  String _avatarInitial = '?';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.isReady && _future == null) {
      _future = _load();
    }
  }

  Future<_BloodData> _load() async {
    final profile = await _app.profiles.load();
    final bloodTests = await _app.labReports.listBloodWork();
    final donations = await _app.donations.listNewestFirst();
    final name = profile?.name.trim() ?? '';
    if (mounted && name.isNotEmpty) {
      setState(() => _avatarInitial = name[0].toUpperCase());
    }
    return _BloodData(
      profile: profile,
      bloodTests: bloodTests,
      donations: donations,
    );
  }

  void _refresh() {
    setState(() => _future = _load());
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AppHeader(
            subtitle: 'Blood',
            connected: _app.isReady,
            avatarLabel: _avatarInitial,
            onProfileTap: _openProfile,
          ),
        ),
        Expanded(
          child: !_app.isReady
              ? ConnectDriveView(app: _app, feature: 'blood records')
              : FutureBuilder<_BloodData>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const LoadingView(
                        message: 'Loading blood records…',
                      );
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        message: userMessageOf(snapshot.error!),
                        onRetry: _refresh,
                      );
                    }
                    final data = snapshot.data!;
                    return RefreshIndicator(
                      onRefresh: () async => _refresh(),
                      color: AppColors.blood,
                      child: ListView(
                        padding:
                            const EdgeInsets.fromLTRB(16, 16, 16, 110),
                        children: [
                          _bloodGroupCard(data.profile),
                          const SizedBox(height: 24),
                          _sectionHeader(
                            'Blood Tests',
                            onAdd: () => _addBloodTest(),
                          ),
                          const SizedBox(height: 12),
                          if (data.bloodTests.isEmpty)
                            _emptyNote(
                              'No blood test records yet.',
                              'Add one to track them here.',
                            )
                          else
                            for (final r in data.bloodTests)
                              _bloodTestCard(r),
                          const SizedBox(height: 24),
                          _sectionHeader(
                            'Donation History',
                            onAdd: () => _addDonation(),
                          ),
                          const SizedBox(height: 12),
                          if (data.donations.isEmpty)
                            _emptyNote(
                              'No donations logged yet.',
                              'Log your first donation to start your history.',
                            )
                          else
                            for (final d in data.donations)
                              _donationCard(d),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, {required VoidCallback onAdd}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(
              Icons.bloodtype,
              size: 20,
              color: AppColors.blood,
            ),
            const SizedBox(width: 8),
            Text(title, style: AppText.titleMd.copyWith(fontSize: 19)),
          ],
        ),
        GestureDetector(
          onTap: onAdd,
          child: Row(
            children: [
              const Icon(Icons.add, size: 16, color: AppColors.blood),
              const SizedBox(width: 4),
              Text(
                'Add',
                style: AppText.labelLg.copyWith(
                  color: AppColors.blood,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyNote(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.bloodtype_outlined,
            size: 32,
            color: AppColors.blood,
          ),
          const SizedBox(height: 8),
          Text(title, style: AppText.labelLg.copyWith(fontSize: 13.5)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppText.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ---------- blood group card ----------

  Widget _bloodGroupCard(PatientProfile? profile) {
    final group = profile?.bloodGroup.trim().isNotEmpty ?? false
        ? profile!.bloodGroup.trim()
        : 'Not set';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.bloodSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.bloodtype,
              color: AppColors.blood,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BLOOD GROUP',
                  style: AppText.eyebrow.copyWith(
                    color: AppColors.blood,
                  ),
                ),
                const SizedBox(height: 4),
                Text(group, style: AppText.headlineLg),
                if (profile?.allergies.isNotEmpty ?? false) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Allergies: ${profile!.allergies.join(', ')}',
                    style: AppText.bodySm,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: _openProfile,
            child: const Text(
              'Edit',
              style: TextStyle(color: AppColors.blood),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- blood tests ----------

  Widget _bloodTestCard(LabReport r) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconTile(
                    icon: Icons.bloodtype_outlined,
                    bg: AppColors.bloodSoft,
                    fg: AppColors.blood,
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
                          maxLines: 1,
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
                  if (r.metrics.isNotEmpty)
                    StatusChip(
                      label: '${r.metrics.length} metric${r.metrics.length == 1 ? '' : 's'}',
                      tone: ChipTone.blood,
                    ),
                ],
              ),
              if (r.metrics.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final m in r.metrics.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.label,
                            style: AppText.bodyMd,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          m.unit.isEmpty
                              ? m.value
                              : '${m.value} ${m.unit}',
                          style: AppText.metric(14),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          m.normal
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                          size: 16,
                          color: m.normal
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ],
                    ),
                  ),
                if (r.metrics.length > 4)
                  Text(
                    '+ ${r.metrics.length - 4} more',
                    style: AppText.bodySm,
                  ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _editBloodTest(r),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: AppColors.blood,
                    ),
                    label: const Text(
                      'Edit',
                      style: TextStyle(color: AppColors.blood),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _deleteBloodTest(r),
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
    );
  }

  Future<void> _addBloodTest() async {
    final saved = await showLabReportForm(
      context,
      app: _app,
      initialCategory: LabCategory.blood,
    );
    if (saved != null) _refresh();
  }

  Future<void> _editBloodTest(LabReport r) async {
    final saved = await showLabReportForm(
      context,
      app: _app,
      existing: r,
    );
    if (saved != null) _refresh();
  }

  Future<void> _deleteBloodTest(LabReport r) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete blood test record?',
      message: '“${r.title}” will be removed from Google Drive. Attached '
          'documents stay in Drive unless you delete them individually.',
    );
    if (!confirmed || !mounted) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Deleting…',
      successMessage: 'Record deleted.',
      action: () => _app.labReports.delete(r.id),
    );
    if (ok) _refresh();
  }

  // ---------- donations ----------

  Widget _donationCard(BloodDonation d) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: AppColors.bloodSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  DateFormat('MMM').format(d.date).toUpperCase(),
                  style: AppText.labelSm.copyWith(
                    color: AppColors.blood,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.location.isEmpty ? 'Blood donation' : d.location,
                      style: AppText.titleSm.copyWith(fontSize: 16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormat('EEEE, MMM d, yyyy').format(d.date),
                      style: AppText.bodySm,
                    ),
                    if (d.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        d.notes,
                        style: AppText.bodyMd.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit donation',
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.blood,
                    ),
                    onPressed: () => _editDonation(d),
                  ),
                  IconButton(
                    tooltip: 'Delete donation',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.blood,
                    ),
                    onPressed: () => _deleteDonation(d),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addDonation() async {
    final saved = await showDonationForm(context, app: _app);
    if (saved) _refresh();
  }

  Future<void> _editDonation(BloodDonation d) async {
    final saved = await showDonationForm(
      context,
      app: _app,
      existing: d,
    );
    if (saved) _refresh();
  }

  Future<void> _deleteDonation(BloodDonation d) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete donation record?',
      message: 'This donation entry will be removed from Google Drive.',
    );
    if (!confirmed || !mounted) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Deleting…',
      successMessage: 'Donation deleted.',
      action: () => _app.donations.delete(d.id),
    );
    if (ok) _refresh();
  }
}
