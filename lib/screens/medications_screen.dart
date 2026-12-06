import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_error.dart';
import '../main.dart';
import '../models/medication.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_header.dart';
import '../widgets/chips.dart';
import '../widgets/painters.dart';
import '../widgets/state_views.dart';
import 'forms/medication_form.dart';
import 'profile_settings_screen.dart';

/// Medication list with real dose logging, backed by Google Drive.
class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  late AppState _app;
  Future<List<Medication>>? _future;
  final _searchController = TextEditingController();
  String _query = '';
  String? _categoryFilter; // null = all
  String _avatarInitial = '?';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.isReady && _future == null) {
      _future = _load();
    }
  }

  Future<List<Medication>> _load() async {
    final meds = await _app.medications.listByName();
    final profile = await _app.profiles.load();
    final name = profile?.name.trim() ?? '';
    if (mounted && name.isNotEmpty) {
      setState(() => _avatarInitial = name[0].toUpperCase());
    }
    return meds;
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

  String _todayYmd() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  List<Medication> _filtered(List<Medication> meds) {
    final q = _query.trim().toLowerCase();
    return meds.where((m) {
      if (_categoryFilter != null && m.category != _categoryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.prescriber.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AppHeader(
            subtitle: 'Medications',
            connected: _app.isReady,
            avatarLabel: _avatarInitial,
            onProfileTap: _openProfile,
          ),
        ),
        Expanded(
          child: !_app.isReady
              ? ConnectDriveView(app: _app, feature: 'medications')
              : FutureBuilder<List<Medication>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const LoadingView(
                        message: 'Loading your medications…',
                      );
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        message: userMessageOf(snapshot.error!),
                        onRetry: _refresh,
                      );
                    }
                    final all = snapshot.data!;
                    final meds = _filtered(all);
                    final categories = all
                        .map((m) => m.category)
                        .where((c) => c.isNotEmpty)
                        .toSet()
                        .toList()
                      ..sort();
                    return RefreshIndicator(
                      onRefresh: () async => _refresh(),
                      color: AppColors.primary,
                      child: ListView(
                        padding:
                            const EdgeInsets.fromLTRB(16, 16, 16, 110),
                        children: [
                          SearchField(
                            hint: 'Search medications…',
                            controller: _searchController,
                            onChanged: (v) =>
                                setState(() => _query = v),
                            onFilterPressed: () =>
                                _filterSheet(categories),
                          ),
                          const SizedBox(height: 16),
                          _progressCard(all),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Your Medications',
                                style: AppText.titleMd
                                    .copyWith(fontSize: 19),
                              ),
                              if (_categoryFilter != null)
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _categoryFilter = null,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.clear,
                                        size: 15,
                                        color: AppColors.deepBlue,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Clear filter',
                                        style: AppText.labelLg.copyWith(
                                          color: AppColors.deepBlue,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          if (_categoryFilter != null)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 8),
                              child: StatusChip(
                                label: _categoryFilter!,
                                tone: ChipTone.sage,
                              ),
                            ),
                          const SizedBox(height: 12),
                          if (meds.isEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 24),
                              child: EmptyView(
                                icon: Icons.medication_outlined,
                                title: _query.isNotEmpty ||
                                        _categoryFilter != null
                                    ? 'No matching medications'
                                    : 'No medications yet',
                                subtitle:
                                    _query.isNotEmpty ||
                                            _categoryFilter != null
                                        ? 'Try a different search or filter.'
                                        : 'Add your first medication to track doses here.',
                                actionLabel:
                                    _query.isNotEmpty ||
                                            _categoryFilter != null
                                        ? null
                                        : 'Add medication',
                                onAction: _addMedication,
                              ),
                            )
                          else
                            for (final m in meds) _medCard(m),
                          _pharmacyCard(all),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _addMedication,
                            icon: const Icon(
                              Icons.add,
                              size: 20,
                            ),
                            label: const Text('Add New Medication'),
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

  // ---------- progress ----------

  Widget _progressCard(List<Medication> all) {
    final today = _todayYmd();
    final taken = all.where((m) => m.takenOn(today)).length;
    final total = all.length;
    final value = total == 0 ? 0.0 : taken / total;
    final takenDates = <String>{};
    for (final m in all) {
      takenDates.addAll(m.takenDates);
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Today's Progress",
                        style: AppText.titleMd.copyWith(fontSize: 21),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        total == 0
                            ? 'No medications tracked'
                            : '$taken of $total doses taken today',
                        style: AppText.bodyMd.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ProgressRing(
                  value: value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(value * 100).round()}%',
                        style: AppText.metric(19),
                      ),
                      Text(
                        '$taken / $total',
                        style: AppText.bodySm,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1),
            ),
            Row(
              children: [
                const Icon(
                  Icons.history,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    takenDates.isEmpty
                        ? 'No doses logged yet'
                        : '${takenDates.length} day${takenDates.length == 1 ? '' : 's'} with logged doses',
                    style: AppText.bodyMd,
                  ),
                ),
                GestureDetector(
                  onTap: () => _viewLog(all),
                  child: Text(
                    'View Log',
                    style: AppText.labelLg.copyWith(
                      color: AppColors.deepBlue,
                      fontSize: 13,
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

  Future<void> _viewLog(List<Medication> all) async {
    final entries = <({String name, String date})>[];
    for (final m in all) {
      for (final d in m.takenDates) {
        entries.add((name: m.name, date: d));
      }
    }
    entries.sort((a, b) => b.date.compareTo(a.date));
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: 480, maxHeight: 520),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Dose log', style: AppText.titleMd),
                const SizedBox(height: 12),
                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Text(
                            'No doses logged yet.',
                            style: AppText.bodyMd.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: entries.length,
                          itemBuilder: (context, i) {
                            final e = entries[i];
                            DateTime? date;
                            try {
                              final p = e.date
                                  .split('-')
                                  .map(int.parse)
                                  .toList();
                              date = DateTime(p[0], p[1], p[2]);
                            } catch (_) {}
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                              ),
                              title: Text(
                                e.name,
                                style: AppText.labelLg
                                    .copyWith(fontSize: 13.5),
                              ),
                              trailing: Text(
                                date == null
                                    ? e.date
                                    : DateFormat('EEE, MMM d, yyyy')
                                        .format(date),
                                style: AppText.bodySm,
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
      ),
    );
  }

  Future<void> _filterSheet(List<String> categories) async {
    // Sentinel distinguishes "All" from sheet dismissal (which is null).
    const allSentinel = '__ALL__';
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Filter by category', style: AppText.titleMd),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _categoryFilter == null,
                    onSelected: (_) =>
                        Navigator.of(context).pop(allSentinel),
                  ),
                  for (final c in categories)
                    ChoiceChip(
                      label: Text(c),
                      selected: _categoryFilter == c,
                      onSelected: (_) =>
                          Navigator.of(context).pop(c),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return; // dismissed: keep filter
    setState(
      () => _categoryFilter = selected == allSentinel ? null : selected,
    );
  }

  // ---------- med cards ----------

  Widget _medCard(Medication m) {
    final takenToday = m.takenOn(_todayYmd());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (m.refillInfo.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          m.refillInfo,
                          style: AppText.labelMd.copyWith(
                            color: AppColors.warning,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const IconTile(
                    icon: Icons.medication_outlined,
                    bg: AppColors.softBlue,
                    fg: AppColors.deepBlue,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                m.name,
                                style: AppText.titleSm
                                    .copyWith(fontSize: 16),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (m.strength.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.bloodSoft,
                                  borderRadius:
                                      BorderRadius.circular(999),
                                ),
                                child: Text(
                                  m.strength,
                                  style: AppText.labelSm.copyWith(
                                    color: AppColors.blood,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (m.instruction.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            m.instruction,
                            style: AppText.bodyMd.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        if (m.schedule.isNotEmpty)
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  m.schedule,
                                  style: AppText.labelMd.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        if (m.category.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${m.category}'
                            '${m.prescriber.isNotEmpty ? ' • ${m.prescriber}' : ''}',
                            style: AppText.bodySm,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    children: [
                      if (takenToday)
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: AppColors.successBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: AppColors.success,
                            size: 20,
                          ),
                        )
                      else
                        ElevatedButton(
                          onPressed: () => _takeDose(m),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check, size: 15),
                              SizedBox(width: 4),
                              Text('Take'),
                            ],
                          ),
                        ),
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        onSelected: (v) {
                          if (v == 'edit') {
                            _editMedication(m);
                          } else {
                            _deleteMedication(m);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style:
                                  TextStyle(color: AppColors.blood),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _takeDose(Medication m) async {
    final today = _todayYmd();
    if (m.takenOn(today)) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Logging dose…',
      successMessage: 'Dose logged for today.',
      action: () => _app.medications.save(
        m.copyWith(
          takenDates: [...m.takenDates, today],
          updatedAt: DateTime.now(),
        ),
      ),
    );
    if (ok) _refresh();
  }

  Future<void> _addMedication() async {
    final saved = await showMedicationForm(context, app: _app);
    if (saved) _refresh();
  }

  Future<void> _editMedication(Medication m) async {
    final saved = await showMedicationForm(
      context,
      app: _app,
      existing: m,
    );
    if (saved) _refresh();
  }

  Future<void> _deleteMedication(Medication m) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete medication?',
      message: '“${m.name}” and its dose history will be permanently '
          'removed from Google Drive.',
    );
    if (!confirmed || !mounted) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Deleting…',
      successMessage: 'Medication deleted.',
      action: () => _app.medications.delete(m.id),
    );
    if (ok) _refresh();
  }

  // ---------- pharmacy ----------

  Widget _pharmacyCard(List<Medication> all) {
    final withPharmacy =
        all.where((m) => m.pharmacy.trim().isNotEmpty).toList();
    if (withPharmacy.isEmpty) return const SizedBox.shrink();
    final m = withPharmacy.first;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const IconTile(
                icon: Icons.local_pharmacy_outlined,
                bg: AppColors.warningBg,
                fg: AppColors.warning,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.pharmacy,
                      style: AppText.labelLg.copyWith(fontSize: 13.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.refillInfo.isEmpty
                          ? 'For ${m.name}'
                          : m.refillInfo,
                      style: AppText.bodySm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (m.pharmacyPhone.trim().isNotEmpty)
                ElevatedButton(
                  onPressed: () => _callPharmacy(m.pharmacyPhone),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warningBg,
                    foregroundColor: AppColors.warning,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: AppText.labelMd.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                  child: const Text('Call'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _callPharmacy(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      showSnack(context, 'Could not place the call.', isError: true);
    }
  }
}
