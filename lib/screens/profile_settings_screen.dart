import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_error.dart';
import '../main.dart';
import '../models/patient_profile.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/chips.dart';
import '../widgets/form_fields.dart';
import '../widgets/state_views.dart';

/// Patient profile editor + Google Drive connection management.
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

const _bloodGroups = [
  'Not set',
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late AppState _app;
  final _formKey = GlobalKey<FormState>();
  bool _dirty = false;
  bool _saving = false;
  bool _loading = true;
  bool _verifying = false;
  String? _verifyResult;
  PatientProfile? _profile;

  late final TextEditingController _name;
  late final TextEditingController _allergies;
  late final TextEditingController _emergencyName;
  late final TextEditingController _emergencyPhone;
  late final TextEditingController _doctorName;
  late final TextEditingController _doctorPhone;
  late final TextEditingController _notes;
  DateTime? _dateOfBirth;
  String _bloodGroup = 'Not set';

  bool _startedInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    // Load the profile as soon as Drive is reachable (including after a
    // sign-in that happens while this screen is open).
    if (_app.isReady && !_startedInit) {
      _startedInit = true;
      _init();
    }
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _allergies = TextEditingController();
    _emergencyName = TextEditingController();
    _emergencyPhone = TextEditingController();
    _doctorName = TextEditingController();
    _doctorPhone = TextEditingController();
    _notes = TextEditingController();
  }

  Future<void> _init() async {
    try {
      final profile = await _app.profiles.load();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _name.text = profile?.name ?? '';
        _allergies.text = profile?.allergies.join(', ') ?? '';
        _emergencyName.text = profile?.emergencyContactName ?? '';
        _emergencyPhone.text = profile?.emergencyContactPhone ?? '';
        _doctorName.text = profile?.doctorName ?? '';
        _doctorPhone.text = profile?.doctorPhone ?? '';
        _notes.text = profile?.notes ?? '';
        _dateOfBirth = profile?.dateOfBirth;
        final bg = profile?.bloodGroup.trim() ?? '';
        _bloodGroup = _bloodGroups.contains(bg) ? bg : 'Not set';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, userMessageOf(e), isError: true);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _allergies.dispose();
    _emergencyName.dispose();
    _emergencyPhone.dispose();
    _doctorName.dispose();
    _doctorPhone.dispose();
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
      final allergies = _allergies.text
          .split(',')
          .map((a) => a.trim())
          .where((a) => a.isNotEmpty)
          .toList();
      final profile = _profile != null
          ? _profile!.copyWith(
              name: _name.text.trim(),
              dateOfBirth: _dateOfBirth,
              bloodGroup:
                  _bloodGroup == 'Not set' ? '' : _bloodGroup,
              allergies: allergies,
              emergencyContactName: _emergencyName.text.trim(),
              emergencyContactPhone: _emergencyPhone.text.trim(),
              doctorName: _doctorName.text.trim(),
              doctorPhone: _doctorPhone.text.trim(),
              notes: _notes.text.trim(),
              updatedAt: DateTime.now(),
            )
          : PatientProfile(
              name: _name.text.trim(),
              dateOfBirth: _dateOfBirth,
              bloodGroup:
                  _bloodGroup == 'Not set' ? '' : _bloodGroup,
              allergies: allergies,
              emergencyContactName: _emergencyName.text.trim(),
              emergencyContactPhone: _emergencyPhone.text.trim(),
              doctorName: _doctorName.text.trim(),
              doctorPhone: _doctorPhone.text.trim(),
              notes: _notes.text.trim(),
            );
      await _app.profiles.save(profile);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _saving = false;
        _dirty = false;
      });
      showSnack(context, 'Profile saved.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, userMessageOf(e), isError: true);
    }
  }

  Future<void> _verifyAccess() async {
    setState(() {
      _verifying = true;
      _verifyResult = null;
    });
    try {
      final count = await _app.verifyAccess();
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _verifyResult =
            'Connected — found the MedicalHistoryApp folder with $count section folder${count == 1 ? '' : 's'}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _verifyResult = null;
      });
      showSnack(context, userMessageOf(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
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
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profile & Settings'),
        ),
        body: !_app.isReady
            ? ConnectDriveView(app: _app, feature: 'profile')
            : _loading
                ? const LoadingView(message: 'Loading profile…')
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: 640),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            _profileCard(),
                            const SizedBox(height: 16),
                            _driveCard(),
                            const SizedBox(height: 16),
                            _aboutCard(),
                          ],
                        ),
                      ),
                    ),
                  ),
      ),
    );
  }

  // ---------- profile ----------

  Widget _profileCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Patient profile', style: AppText.titleMd),
              const SizedBox(height: 4),
              Text(
                'Used across the app — greeting, emergency ID, blood section.',
                style: AppText.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Full name *',
                ),
                textInputAction: TextInputAction.next,
                validator: (v) => requiredValidator(v, 'your name'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _dobField(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppDropdownField<String>(
                      label: 'Blood group',
                      value: _bloodGroup,
                      items: _bloodGroups,
                      labelOf: (g) => g,
                      onChanged: (g) {
                        if (g != null) {
                          setState(() => _bloodGroup = g);
                          _markDirty();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _allergies,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Allergies (comma separated)',
                  hintText: 'Penicillin, Peanuts',
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _emergencyName,
                      onChanged: (_) => _markDirty(),
                      decoration: const InputDecoration(
                        labelText: 'Emergency contact name',
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _emergencyPhone,
                      onChanged: (_) => _markDirty(),
                      decoration: const InputDecoration(
                        labelText: 'Emergency contact phone',
                      ),
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: phoneValidator,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _doctorName,
                      onChanged: (_) => _markDirty(),
                      decoration: const InputDecoration(
                        labelText: 'Doctor name',
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _doctorPhone,
                      onChanged: (_) => _markDirty(),
                      decoration: const InputDecoration(
                        labelText: 'Doctor phone',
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
                controller: _notes,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Notes',
                ),
                maxLines: 3,
                textInputAction: TextInputAction.newline,
              ),
              const SizedBox(height: 20),
              FormActions(
                saving: _saving,
                // PopScope intercepts when the form is dirty.
                onCancel: () => Navigator.of(context).pop(),
                onSave: _save,
                saveLabel: 'Save profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dobField() {
    return TextFormField(
      readOnly: true,
      controller: TextEditingController(
        text: _dateOfBirth == null
            ? ''
            : DateFormat('MMM d, yyyy').format(_dateOfBirth!),
      ),
      decoration: const InputDecoration(
        labelText: 'Date of birth',
        suffixIcon: Icon(
          Icons.calendar_month_outlined,
          color: AppColors.textSecondary,
        ),
      ),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _dateOfBirth ?? DateTime(1990),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
        );
        if (picked != null) {
          setState(() => _dateOfBirth = picked);
          _markDirty();
        }
      },
    );
  }

  // ---------- drive ----------

  Widget _driveCard() {
    final email = _app.auth.email ?? _app.lastAccountEmail;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.softBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_done_outlined,
                    color: AppColors.deepBlue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Google Drive', style: AppText.titleSm),
                      const SizedBox(height: 2),
                      Text(
                        _app.isReady
                            ? 'Connected${email != null ? ' • $email' : ''}'
                            : 'Not connected',
                        style: AppText.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: _app.isReady ? 'SYNCED' : 'OFFLINE',
                  tone: _app.isReady ? ChipTone.sage : ChipTone.warning,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Storage folder: MedicalHistoryApp (created automatically in your Drive on first connect).',
              style: AppText.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (_verifyResult != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _verifyResult!,
                        style: AppText.bodyMd.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: _verifying ? null : _verifyAccess,
                  icon: _verifying
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('Verify access'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: 'Sign out?',
                      message: 'You will need to sign in again to access '
                          'your records. Your data stays in Google Drive.',
                      confirmLabel: 'Sign out',
                      danger: false,
                    );
                    if (confirmed && mounted) {
                      await _app.signOut();
                      if (mounted) Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Sign out'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: 'Disconnect Google account?',
                      message: 'This revokes the app\'s access to your '
                          'Google Drive. You can reconnect anytime.',
                    );
                    if (confirmed && mounted) {
                      await _app.disconnect();
                      if (mounted) Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(
                    Icons.link_off,
                    size: 18,
                    color: AppColors.blood,
                  ),
                  label: const Text(
                    'Disconnect',
                    style: TextStyle(color: AppColors.blood),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------- about ----------

  Widget _aboutCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('About & setup', style: AppText.titleSm),
            const SizedBox(height: 8),
            Text(
              'My Medical History v1.0.0 — your records live in your own '
              'Google Drive, in the MedicalHistoryApp folder. The app only '
              'requests access to files it created (drive.file scope).',
              style: AppText.bodyMd.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            const Text('Google Drive setup checklist:'),
            const SizedBox(height: 6),
            for (final item in [
              'Create a Google Cloud project and enable the Google Drive API.',
              'Configure the OAuth consent screen (External, test users as needed).',
              'Create OAuth clients: Android (with your SHA-1), iOS (reversed client ID), and Web.',
              'On web, set the google-signin-client_id meta tag in web/index.html.',
              'Sign in from the app and grant Drive access when asked.',
              'Tap “Verify access” above to confirm the folder is reachable.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(
                        Icons.check,
                        size: 14,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, style: AppText.bodyMd),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'Full step-by-step guide: docs/SETUP_GOOGLE_DRIVE.md in the project.',
              style: AppText.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
