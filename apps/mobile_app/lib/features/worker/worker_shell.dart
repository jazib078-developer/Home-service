import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/session_controller.dart';
import '../notifications/notifications_tab.dart';
import 'worker_jobs_dashboard.dart';
import 'worker_registration_screen.dart';
import 'worker_verification_gate.dart';

class WorkerShell extends StatefulWidget {
  const WorkerShell({super.key});

  @override
  State<WorkerShell> createState() => _WorkerShellState();
}

class _WorkerShellState extends State<WorkerShell> {
  int _tabIndex = 0;
  bool _editingProfile = false;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tabIndex == 0 ? 'Worker Workspace' : 'Alerts & Account',
        ),
      ),
      body: _tabIndex == 1
          ? const NotificationsAndAccountTab()
          : StreamBuilder<WorkerProfile?>(
              stream: session.backend.workers.watchWorkerById(user.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final worker = snapshot.data;
                if (worker == null || _editingProfile) {
                  return WorkerRegistrationScreen(
                    existingProfile: worker,
                    onSubmitted: () => setState(() => _editingProfile = false),
                  );
                }

                if (!worker.canOperate) {
                  return WorkerVerificationGate(
                    worker: worker,
                    onEditProfile: () => setState(() => _editingProfile = true),
                  );
                }

                return WorkerJobsDashboard(worker: worker);
              },
            ),
      bottomNavigationBar: StreamBuilder<List<AppNotification>>(
        stream: session.backend.notifications.watchUserNotifications(user.id),
        builder: (context, snapshot) {
          final unread = (snapshot.data ?? const [])
              .where((n) => !n.isRead)
              .length;

          return NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.work_outline_rounded),
                selectedIcon: Icon(Icons.work_rounded),
                label: 'Jobs',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_rounded),
                ),
                label: 'Account',
              ),
            ],
          );
        },
      ),
    );
  }
}
