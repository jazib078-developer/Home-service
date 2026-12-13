import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/session_controller.dart';
import '../notifications/notifications_tab.dart';
import 'customer_bookings_tab.dart';
import 'services_catalog_tab.dart';
import 'verified_workers_tab.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.currentUser;
    if (user == null) return const SizedBox.shrink();

    final pages = [
      ServicesCatalogTab(onBookingCreated: () => setState(() => _index = 2)),
      VerifiedWorkersTab(onBookingCreated: () => setState(() => _index = 2)),
      const CustomerBookingsTab(),
      const NotificationsAndAccountTab(),
    ];

    const titles = [
      'Home Service · Services',
      'CNIC-Verified Workers',
      'My Bookings',
      'Alerts & Account',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                user.fullName.split(' ').first,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFFCBD5E1),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: StreamBuilder<List<AppNotification>>(
        stream: session.backend.notifications.watchUserNotifications(user.id),
        builder: (context, snapshot) {
          final unread = (snapshot.data ?? const [])
              .where((n) => !n.isRead)
              .length;

          return NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_repair_service_outlined),
                selectedIcon: Icon(Icons.home_repair_service_rounded),
                label: 'Services',
              ),
              const NavigationDestination(
                icon: Icon(Icons.verified_user_outlined),
                selectedIcon: Icon(Icons.verified_user_rounded),
                label: 'Workers',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Bookings',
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
