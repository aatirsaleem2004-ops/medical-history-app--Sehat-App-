import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_error.dart';
import '../main.dart';
import '../models/appointment.dart';
import '../models/lab_report.dart';
import '../models/medical_record.dart';
import '../models/medication.dart';
import '../models/patient_profile.dart';
import '../models/vital.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_header.dart';
import '../widgets/chips.dart';
import '../widgets/painters.dart';
import '../widgets/state_views.dart';
import 'forms/appointment_form.dart';
import 'forms/lab_report_form.dart';
import 'forms/record_form.dart';
import 'forms/vital_form.dart';
import 'profile_settings_screen.dart';

/// Health overview dashboard: greeting, emergency ID, quick actions,
/// vitals, next appointment and recent activity — all backed by Drive.
class OverviewScreen extends StatefulWidget {
  final ValueChanged<int> onOpenTab;

  const OverviewScreen({super.key, required this.onOpenTab});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewData {
  final PatientProfile? profile;
  final Map<VitalType, Vital> vitals;
  final List<Appointment> upcoming;
  final List<Appointment> allAppointments;
  final List<MedicalRecord> records;
  final List<LabReport> labs;
  final List<Medication> medications;

  _OverviewData({
    required this.profile,
    required this.vitals,
    required this.upcoming,
    required this.allAppointments,
    required this.records,
    required this.labs,
    required this.medications,
  });
}

class _ActivityEntry {
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final String badge;
  final ChipTone badgeTone;
  final DateTime date;

  _ActivityEntry({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeTone,
    required this.date,
  });
}

class _OverviewScreenState extends State<OverviewScreen> {
  late AppState _app;
  Future<_OverviewData>? _future;
  String _avatarInitial = '?';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.isReady && _future == null) {
      _future = _load();
    }
  }

  Future<_OverviewData> _load() async {
    final results = await Future.wait([
      _app.profiles.load(),
      _app.vitals.latestByType(),
      _app.appointments.listUpcoming(),
      _app.appointments.listNewestFirst(),
      _app.records.listNewestFirst(),
      _app.labReports.listNewestFirst(),
      _app.medications.listByName(),
    ]);
    final profile = results[0] as PatientProfile?;
    final name = profile?.name.trim() ?? '';
    if (mounted && name.isNotEmpty) {
      setState(() => _avatarInitial = name[0].toUpperCase());
    }
    return _OverviewData(
      profile: profile,
      vitals: results[1] as Map<VitalType, Vital>,
      upcoming: results[2] as List<Appointment>,
      allAppointments: results[3] as List<Appointment>,
      records: results[4] as List<MedicalRecord>,
      labs: results[5] as List<LabReport>,
      medications: results[6] as List<Medication>,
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

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AppHeader(
            subtitle: 'Overview',
            connected: _app.isReady,
            avatarLabel: _avatarInitial,
            onProfileTap: _openProfile,
          ),
        ),
        Expanded(
          child: !_app.isReady
              ? ConnectDriveView(app: _app, feature: 'health records')
              : FutureBuilder<_OverviewData>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const LoadingView(
                        message: 'Loading your health overview…',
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
                      color: AppColors.primary,
                      child: ListView(
                        padding:
                            const EdgeInsets.fromLTRB(16, 18, 16, 110),
                        children: [
                          _greetingBlock(data.profile),
                          const SizedBox(height: 18),
                          _emergencyCard(data.profile),
                          const SizedBox(height: 24),
                          const SectionHeader(title: 'Quick Actions'),
                          const SizedBox(height: 14),
                          _quickActions(),
                          const SizedBox(height: 24),
                          _vitalsHeader(),
                          const SizedBox(height: 14),
                          _vitalsGrid(data),
                          const SizedBox(height: 24),
                          SectionHeader(
                            title: 'Next Appointment',
                            action: 'Manage',
                            onAction: () =>
                                _manageAppointments(data.allAppointments),
                          ),
                          const SizedBox(height: 14),
                          _appointmentCard(data),
                          const SizedBox(height: 24),
                          SectionHeader(
                            title: 'Recent Activity',
                            action: 'See History',
                            onAction: () => widget.onOpenTab(1),
                          ),
                          const SizedBox(height: 14),
                          ..._recentActivity(data).map(_activityRow),
                          if (_recentActivity(data).isEmpty)
                            Text(
                              'No recent activity yet.',
                              style: AppText.bodyMd.copyWith(
                                color: AppColors.textSecondary,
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

  // ---------- greeting ----------

  Widget _greetingBlock(PatientProfile? profile) {
    final name = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim().split(' ').first
        : 'there';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.wb_sunny_outlined,
              size: 16,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              DateFormat('EEEE, MMM d').format(DateTime.now()),
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(_greetingText(),
            style: AppText.titleLg.copyWith(fontSize: 26)),
        Text(name, style: AppText.headlineXl.copyWith(fontSize: 30)),
      ],
    );
  }

  // ---------- emergency card ----------

  Widget _emergencyCard(PatientProfile? profile) {
    final bloodGroup = profile?.bloodGroup.trim().isNotEmpty ?? false
        ? profile!.bloodGroup.trim()
        : '—';
    final allergy = profile?.allergies.isNotEmpty ?? false
        ? profile!.allergies.first
        : 'None recorded';
    final doctor = profile?.doctorName.trim().isNotEmpty ?? false
        ? profile!.doctorName.trim()
        : 'No doctor on file';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppColors.blood, Color(0xFF7A1B26)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40B42332),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bloodtype,
                  color: AppColors.blood,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EMERGENCY MEDICAL ID',
                      style: AppText.eyebrow.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Blood Type: $bloodGroup',
                      style: AppText.titleMd.copyWith(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _callDoctor(profile),
                icon: const Icon(Icons.call, size: 16),
                label: const Text('Call Doctor'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.blood,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle:
                      AppText.labelMd.copyWith(color: AppColors.blood),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _glassPill(Icons.warning_amber_rounded, 'Allergy: $allergy'),
              const SizedBox(width: 8),
              _glassPill(Icons.person_outline, doctor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _glassPill(IconData icon, String text) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 15),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: AppText.labelMd.copyWith(
                  color: Colors.white,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _callDoctor(PatientProfile? profile) async {
    final phone = profile?.doctorPhone.trim() ?? '';
    if (phone.isEmpty) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('No doctor number'),
          content: const Text(
            'Add your doctor\'s phone number in your profile to call them directly.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Open profile'),
            ),
          ],
        ),
      );
      if (go == true && mounted) _openProfile();
      return;
    }
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      showSnack(context, 'Could not place the call.', isError: true);
    }
  }

  // ---------- quick actions ----------

  Widget _quickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        QuickActionButton(
          icon: Icons.bar_chart_outlined,
          bg: AppColors.softBlue,
          fg: AppColors.deepBlue,
          label: 'Add Vitals',
          onTap: () async {
            final saved = await showVitalForm(context, app: _app);
            if (saved) _refresh();
          },
        ),
        QuickActionButton(
          icon: Icons.edit_note_outlined,
          bg: AppColors.infoBg,
          fg: AppColors.info,
          label: 'Log Note',
          onTap: () async {
            final saved = await showRecordForm(context, app: _app);
            if (saved) _refresh();
          },
        ),
        QuickActionButton(
          icon: Icons.cloud_upload_outlined,
          bg: AppColors.veryLightBlue,
          fg: AppColors.primary,
          label: 'Upload Lab',
          onTap: () async {
            final saved = await showLabReportForm(context, app: _app);
            if (saved != null) _refresh();
          },
        ),
        QuickActionButton(
          icon: Icons.receipt_long_outlined,
          bg: AppColors.bloodSoft,
          fg: AppColors.blood,
          label: 'Refill Rx',
          onTap: () => widget.onOpenTab(2),
        ),
      ],
    );
  }

  // ---------- vitals ----------

  Widget _vitalsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Vitals', style: AppText.titleMd.copyWith(fontSize: 19)),
        GestureDetector(
          onTap: () async {
            final saved = await showVitalForm(context, app: _app);
            if (saved) _refresh();
          },
          child: Row(
            children: [
              const Icon(Icons.add, size: 16, color: AppColors.deepBlue),
              const SizedBox(width: 4),
              Text(
                'Add reading',
                style: AppText.labelLg.copyWith(
                  color: AppColors.deepBlue,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _vitalsGrid(_OverviewData data) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.92,
      ),
      itemCount: VitalType.values.length,
      itemBuilder: (context, i) {
        final type = VitalType.values[i];
        return _vitalCard(type, data.vitals[type]);
      },
    );
  }

  Widget _vitalCard(VitalType type, Vital? vital) {
    final style = _vitalStyle(type);
    return GestureDetector(
      onTap: () => _vitalOptions(type, vital),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconTile(
                    icon: style.icon,
                    bg: style.bg,
                    fg: style.fg,
                    size: 38,
                  ),
                  const Spacer(),
                  if (vital != null)
                    StatusChip(
                      label: vital.status.isEmpty ? 'Logged' : vital.status,
                      tone: _toneForStatus(vital.status),
                    )
                  else
                    const StatusChip(
                      label: 'No data',
                      tone: ChipTone.neutral,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(type.label, style: AppText.bodyMd),
              const SizedBox(height: 2),
              if (vital != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        vital.value,
                        style: AppText.metric(28),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(vital.unit, style: AppText.unit),
                  ],
                )
              else
                Text(
                  'Tap to add',
                  style: AppText.bodyMd.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              const Spacer(),
              if (type == VitalType.heartRate && vital != null)
                const EcgSparkline(),
              if (vital != null)
                Text(
                  _relativeTime(vital.measuredAt),
                  style: AppText.bodySm,
                ),
            ],
          ),
        ),
      ),
    );
  }

  _VitalStyle _vitalStyle(VitalType type) {
    switch (type) {
      case VitalType.heartRate:
        return _VitalStyle(
          Icons.favorite,
          AppColors.bloodSoft,
          AppColors.blood,
        );
      case VitalType.bloodPressure:
        return _VitalStyle(
          Icons.speed_outlined,
          AppColors.softBlue,
          AppColors.deepBlue,
        );
      case VitalType.glucose:
        return _VitalStyle(
          Icons.water_drop_outlined,
          AppColors.infoBg,
          AppColors.info,
        );
      case VitalType.spo2:
        return _VitalStyle(
          Icons.air_outlined,
          AppColors.veryLightBlue,
          AppColors.primary,
        );
      case VitalType.weight:
        return _VitalStyle(
          Icons.monitor_weight_outlined,
          AppColors.neutralBg,
          AppColors.textSecondary,
        );
      case VitalType.temperature:
        return _VitalStyle(
          Icons.thermostat_outlined,
          AppColors.warningBg,
          AppColors.warning,
        );
    }
  }

  ChipTone _toneForStatus(String status) {
    final s = status.toLowerCase();
    if (s.contains('critical') || s.contains('emergency')) {
      return ChipTone.blood;
    }
    if (s.contains('high') ||
        s.contains('low') ||
        s.contains('elevated') ||
        s.contains('attention')) {
      return ChipTone.warning;
    }
    if (s.contains('normal') ||
        s.contains('optimal') ||
        s.contains('resting') ||
        s.contains('good') ||
        s.contains('stable')) {
      return ChipTone.success;
    }
    return ChipTone.sage;
  }

  Future<void> _vitalOptions(VitalType type, Vital? vital) async {
    if (vital == null) {
      final saved = await showVitalForm(
        context,
        app: _app,
        initialType: type,
      );
      if (saved) _refresh();
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${type.label}: ${vital.value} ${vital.unit}'),
        content: Text(
          'Measured ${_relativeTime(vital.measuredAt)}'
          '${vital.note.isNotEmpty ? '\n${vital.note}' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('edit'),
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('delete'),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.blood),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      final saved = await showVitalForm(
        context,
        app: _app,
        existing: vital,
      );
      if (saved) _refresh();
    } else if (action == 'delete') {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Delete reading?',
        message: 'This ${type.label.toLowerCase()} reading will be '
            'permanently removed from Google Drive.',
      );
      if (!confirmed || !mounted) return;
      final ok = await runWithProgress(
        context,
        dialogTitle: 'Deleting…',
        successMessage: 'Reading deleted.',
        action: () => _app.vitals.delete(vital.id),
      );
      if (ok) _refresh();
    }
  }

  // ---------- appointments ----------

  Widget _appointmentCard(_OverviewData data) {
    final upcoming = data.upcoming;
    if (upcoming.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Text(
                'No upcoming appointments',
                style: AppText.titleSm.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'Add your next visit to see it here.',
                style: AppText.bodyMd.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  final saved =
                      await showAppointmentForm(context, app: _app);
                  if (saved) _refresh();
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add appointment'),
              ),
            ],
          ),
        ),
      );
    }
    final a = upcoming.first;
    final initials = _initials(a.doctor);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.softBlue,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: AppText.titleSm.copyWith(
                      color: AppColors.deepBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.doctor, style: AppText.titleSm),
                      const SizedBox(height: 2),
                      Text(
                        a.type.isEmpty ? 'Appointment' : a.type,
                        style: AppText.bodyMd.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: _appointmentBadge(a),
                  tone: ChipTone.sage,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppColors.deepBlue,
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('EEE, MMM d • h:mm a').format(a.dateTime),
                  style: AppText.bodyMd,
                ),
              ],
            ),
            if (a.location.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.deepBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      a.location,
                      style: AppText.bodyMd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _appointmentDetails(a),
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 18,
                    ),
                    label: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _directions(a),
                    icon: const Icon(
                      Icons.navigation_outlined,
                      size: 18,
                    ),
                    label: const Text('Directions'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.softBlue,
                      foregroundColor: AppColors.deepBlue,
                      textStyle: AppText.labelLg.copyWith(
                        color: AppColors.deepBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts =
        name.replaceAll(RegExp(r'^(Dr\.?|Mr\.?|Ms\.?)\s*'), '').split(' ');
    final letters = parts.where((p) => p.isNotEmpty).take(2).map(
          (p) => p[0].toUpperCase(),
        );
    final result = letters.join();
    return result.isEmpty ? '?' : result;
  }

  String _appointmentBadge(Appointment a) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(a.dateTime.year, a.dateTime.month, a.dateTime.day);
    final diff = day.difference(today).inDays;
    if (diff <= 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return 'In $diff days';
  }

  Future<void> _appointmentDetails(Appointment a) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(a.doctor),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (a.type.isNotEmpty) Text('Type: ${a.type}'),
            const SizedBox(height: 6),
            Text(
              'When: ${DateFormat('EEEE, MMM d, yyyy • h:mm a').format(a.dateTime)}',
            ),
            if (a.location.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Where: ${a.location}'),
            ],
            if (a.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Notes: ${a.notes}'),
            ],
            const SizedBox(height: 6),
            Text('Status: ${a.status.label}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _directions(Appointment a) async {
    if (a.location.trim().isEmpty) {
      if (mounted) {
        showSnack(
          context,
          'No location saved for this appointment.',
          isError: true,
        );
      }
      return;
    }
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query='
      '${Uri.encodeComponent(a.location)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      showSnack(context, 'Could not open maps.', isError: true);
    }
  }

  Future<void> _manageAppointments(List<Appointment> all) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _AppointmentsDialog(
        app: _app,
        appointments: all,
        onChanged: _refresh,
      ),
    );
    _refresh();
  }

  // ---------- recent activity ----------

  List<_ActivityEntry> _recentActivity(_OverviewData data) {
    final entries = <_ActivityEntry>[
      for (final r in data.records)
        _ActivityEntry(
          icon: Icons.menu_book_outlined,
          iconBg: AppColors.softBlue,
          iconFg: AppColors.deepBlue,
          title: r.title,
          subtitle:
              '${r.category.label}${r.doctor.isNotEmpty ? ' • ${r.doctor}' : ''}',
          badge: r.category.label,
          badgeTone: ChipTone.sage,
          date: r.date,
        ),
      for (final l in data.labs)
        _ActivityEntry(
          icon: Icons.science_outlined,
          iconBg: AppColors.infoBg,
          iconFg: AppColors.info,
          title: l.title,
          subtitle: l.lab.isEmpty
              ? 'Lab report'
              : '${l.lab} • Report',
          badge: l.category.label,
          badgeTone: l.category == LabCategory.blood
              ? ChipTone.blood
              : ChipTone.info,
          date: l.date,
        ),
      for (final m in data.medications)
        if (m.takenDates.isNotEmpty)
          _ActivityEntry(
            icon: Icons.medication_outlined,
            iconBg: AppColors.veryLightBlue,
            iconFg: AppColors.primary,
            title: m.name,
            subtitle: 'Dose logged',
            badge: 'Taken',
            badgeTone: ChipTone.success,
            date: _parseYmd(m.takenDates.last),
          ),
    ];
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries.take(5).toList();
  }

  DateTime _parseYmd(String ymd) {
    try {
      final parts = ymd.split('-').map(int.parse).toList();
      return DateTime(parts[0], parts[1], parts[2]);
    } catch (_) {
      return DateTime(2000);
    }
  }

  String _relativeTime(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    if (diff <= 0) {
      final hours = now.difference(date).inHours;
      if (hours < 1) return 'Just now';
      return '$hours h ago';
    }
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return DateFormat('MMM d, yyyy').format(date);
  }

  Widget _activityRow(_ActivityEntry a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconTile(icon: a.icon, bg: a.iconBg, fg: a.iconFg),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.title,
                      style: AppText.labelLg.copyWith(fontSize: 13.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      a.subtitle,
                      style: AppText.bodySm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusChip(label: a.badge, tone: a.badgeTone),
                  const SizedBox(height: 4),
                  Text(
                    _relativeTime(a.date),
                    style: AppText.bodySm,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _VitalStyle {
  final IconData icon;
  final Color bg;
  final Color fg;

  _VitalStyle(this.icon, this.bg, this.fg);
}

/// Full appointment list with add/edit/delete, opened from "Manage".
class _AppointmentsDialog extends StatefulWidget {
  final AppState app;
  final List<Appointment> appointments;
  final VoidCallback onChanged;

  const _AppointmentsDialog({
    required this.app,
    required this.appointments,
    required this.onChanged,
  });

  @override
  State<_AppointmentsDialog> createState() => _AppointmentsDialogState();
}

class _AppointmentsDialogState extends State<_AppointmentsDialog> {
  late List<Appointment> _items;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.appointments);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Appointments', style: AppText.titleMd),
                  IconButton(
                    icon: const Icon(Icons.add, color: AppColors.deepBlue),
                    tooltip: 'Add appointment',
                    onPressed: () async {
                      final saved = await showAppointmentForm(
                        context,
                        app: widget.app,
                      );
                      if (saved) {
                        widget.onChanged();
                        if (mounted) Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _items.isEmpty
                    ? const Center(
                        child: Text('No appointments yet.'),
                      )
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (context, i) {
                          final a = _items[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              a.doctor,
                              style: AppText.labelLg.copyWith(fontSize: 13.5),
                            ),
                            subtitle: Text(
                              '${a.type.isEmpty ? 'Appointment' : a.type} • '
                              '${DateFormat('MMM d, yyyy • h:mm a').format(a.dateTime)}',
                              style: AppText.bodySm,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusChip(
                                  label: a.status.label,
                                  tone: a.status ==
                                          AppointmentStatus.upcoming
                                      ? ChipTone.sage
                                      : ChipTone.neutral,
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppColors.deepBlue,
                                  ),
                                  onPressed: () async {
                                    final saved =
                                        await showAppointmentForm(
                                      context,
                                      app: widget.app,
                                      existing: a,
                                    );
                                    if (saved) {
                                      widget.onChanged();
                                      if (mounted) {
                                        Navigator.of(context).pop();
                                      }
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: AppColors.blood,
                                  ),
                                  onPressed: () async {
                                    final confirmed =
                                        await showConfirmDialog(
                                      context,
                                      title: 'Delete appointment?',
                                      message:
                                          'This appointment will be removed from Google Drive.',
                                    );
                                    if (!confirmed || !context.mounted) {
                                      return;
                                    }
                                    final ok = await runWithProgress(
                                      context,
                                      dialogTitle: 'Deleting…',
                                      successMessage:
                                          'Appointment deleted.',
                                      action: () =>
                                          widget.app.appointments.delete(a.id),
                                    );
                                    if (ok) {
                                      widget.onChanged();
                                      if (context.mounted) {
                                        Navigator.of(context).pop();
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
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
}
