import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/blood_screen.dart';
import 'screens/forms/record_form.dart';
import 'screens/lab_reports_screen.dart';
import 'screens/medications_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/timeline_screen.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'theme/app_theme.dart';
import 'widgets/bottom_nav.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  final appState = AppState();
  // AppScope sits above MaterialApp so every route, dialog, and screen —
  // including pages pushed via Navigator — can reach the AppState.
  runApp(
    AppScope(
      appState: appState,
      child: MedicalHistoryApp(appState: appState),
    ),
  );
  // Silent sign-in restore runs without blocking the first frame.
  appState.init();
}

class MedicalHistoryApp extends StatelessWidget {
  final AppState appState;

  const MedicalHistoryApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Medical History',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}

/// Makes the [AppState] available to the whole widget tree and rebuilds
/// dependents whenever it notifies.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState appState,
    required super.child,
  }) : super(notifier: appState);

  static AppState of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in the widget tree.');
    return scope!.notifier!;
  }
}

/// Root shell: 5-tab navigation.
/// - Narrow (< 800px): floating pill bottom navigation.
/// - Wide (>= 800px): NavigationRail sidebar + centered content (max 1100px).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _timelineKey = GlobalKey<TimelineScreenState>();

  List<Widget> get _screens => [
        OverviewScreen(onOpenTab: (i) => setState(() => _index = i)),
        TimelineScreen(key: _timelineKey),
        const MedicationsScreen(),
        const LabReportsScreen(),
        const BloodScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 800) {
          return _buildWide(context);
        }
        return _buildNarrow(context);
      },
    );
  }

  // ---------- mobile ----------

  Widget _buildNarrow(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: _screens,
        ),
      ),
      floatingActionButton:
          _index == 1 ? _recordEventFab(context) : null,
      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }

  // ---------- web / tablet ----------

  Widget _buildWide(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.deepBlue,
                ),
              ),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: Text('Overview'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: Text('Timeline'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.medication_outlined),
                selectedIcon: Icon(Icons.medication_rounded),
                label: Text('Meds'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.description_outlined),
                selectedIcon: Icon(Icons.description_rounded),
                label: Text('Labs'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.bloodtype_outlined),
                selectedIcon: Icon(Icons.bloodtype),
                label: Text('Blood'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: IndexedStack(
                  index: _index,
                  children: _screens,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton:
          _index == 1 ? _recordEventFab(context) : null,
      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _recordEventFab(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 76),
      child: ElevatedButton.icon(
        onPressed: () async {
          final saved = await showRecordForm(context, app: app);
          if (saved) _timelineKey.currentState?.refresh();
        },
        icon: const Icon(Icons.add_circle_outline, size: 20),
        label: const Text('Record Event'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.deepBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: AppText.labelLg.copyWith(color: Colors.white),
          elevation: 6,
          shadowColor: AppColors.primary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}
