import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';
import '../../app/backend_factory.dart';
import 'bookings_monitor_page.dart';
import 'overview_page.dart';
import 'services_catalog_page.dart';
import 'users_directory_page.dart';
import 'worker_verification_page.dart';

class AdminPortalShell extends StatefulWidget {
  const AdminPortalShell({super.key});

  @override
  State<AdminPortalShell> createState() => _AdminPortalShellState();
}

class _AdminPortalShellState extends State<AdminPortalShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AdminSessionController>();
    final isWide = MediaQuery.sizeOf(context).width >= 820;

    final pages = [
      OverviewPage(onNavigate: (i) => setState(() => _selectedIndex = i)),
      const WorkerVerificationPage(),
      const ServicesCatalogPage(),
      const BookingsMonitorPage(),
      const UsersDirectoryPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AdminColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Home Service · Admin Portal'),
        actions: [
          if (isWide)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: Text(
                  '${session.adminUser?.fullName ?? 'Admin'} · ${AdminBackendFactory.modeLabel}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => session.signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  extended: MediaQuery.sizeOf(context).width >= 1060,
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard_rounded),
                      label: Text('Overview'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.verified_user_outlined),
                      selectedIcon: Icon(Icons.verified_user_rounded),
                      label: Text('Verify Workers'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.home_repair_service_outlined),
                      selectedIcon: Icon(Icons.home_repair_service_rounded),
                      label: Text('Services'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long_rounded),
                      label: Text('Bookings'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.group_outlined),
                      selectedIcon: Icon(Icons.group_rounded),
                      label: Text('Users'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: pages[_selectedIndex]),
              ],
            )
          : pages[_selectedIndex],
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  label: 'Overview',
                ),
                NavigationDestination(
                  icon: Icon(Icons.verified_user_outlined),
                  label: 'Verify',
                ),
                NavigationDestination(
                  icon: Icon(Icons.home_repair_service_outlined),
                  label: 'Services',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  label: 'Bookings',
                ),
                NavigationDestination(
                  icon: Icon(Icons.group_outlined),
                  label: 'Users',
                ),
              ],
            ),
    );
  }
}
