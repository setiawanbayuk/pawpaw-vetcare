import 'package:flutter/material.dart';

import '../../core/permission_helper.dart';
import '../../core/theme.dart';
import '../reminders/add_reminder_screen.dart';
import '../reminders/reminder_list_screen.dart';
import 'add_patient_screen.dart';
import 'patient_list_screen.dart';

class PatientHubScreen extends StatefulWidget {
  const PatientHubScreen({super.key});

  static TabController? _tabController;

  static void switchToTab(int index) {
    _tabController?.animateTo(index);
  }

  @override
  State<PatientHubScreen> createState() => _PatientHubScreenState();
}

class _PatientHubScreenState extends State<PatientHubScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  bool _showRemindersTab = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final showReminders = context.canManageReminders;
    if (_tabController == null || _showRemindersTab != showReminders) {
      _tabController?.dispose();
      _showRemindersTab = showReminders;
      _tabController = TabController(
        length: showReminders ? 2 : 1,
        vsync: this,
      );
      PatientHubScreen._tabController = _tabController;
      _tabController!.addListener(() {
        if (!_tabController!.indexIsChanging) {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    if (PatientHubScreen._tabController == _tabController) {
      PatientHubScreen._tabController = null;
    }
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _tabController;
    if (controller == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final canRegister = context.canRegisterPatients;
    final canManageReminders = context.canManageReminders;

    Widget? fab;
    if (controller.index == 0 && canRegister) {
      fab = FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddPatientScreen(),
            ),
          );
        },
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      );
    } else if (controller.index == 1 && canManageReminders) {
      fab = FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddReminderScreen(),
            ),
          );
        },
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add_alarm),
        label: const Text('Pengingat Baru'),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.glassSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: TabBar(
                controller: controller,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                splashFactory: NoSplash.splashFactory,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.accentColor],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                labelColor: Colors.white,
                unselectedLabelColor: AppTheme.textSecondary,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                tabs: [
                  const Tab(
                    height: 42,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pets_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Pasien'),
                      ],
                    ),
                  ),
                  if (canManageReminders)
                    const Tab(
                      height: 42,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_active_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Pengingat'),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: controller,
              children: [
                PatientListScreen(
                  embedInHub: true,
                  onOpenRemindersTab: canManageReminders
                      ? () => controller.animateTo(1)
                      : null,
                ),
                if (canManageReminders)
                  const ReminderListScreen(embedInHub: true),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: fab,
    );
  }
}
