import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    required this.onNavigate,
    super.key,
  });

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final backend = context.read<AdminSessionController>().backend;

    return StreamBuilder<List<WorkerProfile>>(
      stream: backend.workers.watchAllWorkers(),
      builder: (context, workersSnap) {
        return StreamBuilder<List<ServiceItem>>(
          stream: backend.services.watchServices(activeOnly: false),
          builder: (context, servicesSnap) {
            return StreamBuilder<List<Booking>>(
              stream: backend.bookings.watchAllBookings(),
              builder: (context, bookingsSnap) {
                final workers = workersSnap.data ?? const <WorkerProfile>[];
                final services = servicesSnap.data ?? const <ServiceItem>[];
                final bookings = bookingsSnap.data ?? const <Booking>[];

                final pendingWorkers = workers
                    .where((w) => w.verificationStatus == VerificationStatus.pending)
                    .toList();
                final approvedWorkers = workers
                    .where((w) => w.verificationStatus == VerificationStatus.approved)
                    .length;
                final activeServices = services.where((s) => s.isActive).length;
                final completedRevenue = bookings
                    .where((b) => b.status == BookingStatus.completed)
                    .fold<MoneyPkr>(MoneyPkr.fromInt(0), (s, b) => s + b.fixedPrice);

                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Text(
                      'Platform Overview',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Real-time operational snapshot across Faisalabad service operations.',
                      style: TextStyle(color: AdminColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        _KpiCard(
                          label: 'Pending CNIC Reviews',
                          value: '${pendingWorkers.length}',
                          accent: AdminColors.warning,
                          icon: Icons.verified_user_outlined,
                          onTap: () => onNavigate(1),
                        ),
                        _KpiCard(
                          label: 'Verified Workers',
                          value: '$approvedWorkers',
                          accent: AdminColors.success,
                          icon: Icons.engineering_outlined,
                          onTap: () => onNavigate(1),
                        ),
                        _KpiCard(
                          label: 'Active Fixed Services',
                          value: '$activeServices',
                          accent: AdminColors.navy,
                          icon: Icons.home_repair_service_outlined,
                          onTap: () => onNavigate(2),
                        ),
                        _KpiCard(
                          label: 'Total Bookings',
                          value: '${bookings.length}',
                          accent: AdminColors.info,
                          icon: Icons.receipt_long_outlined,
                          onTap: () => onNavigate(3),
                        ),
                        _KpiCard(
                          label: 'Completed Job Volume',
                          value: completedRevenue.formatted,
                          accent: AdminColors.success,
                          icon: Icons.payments_outlined,
                          onTap: () => onNavigate(3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Workers Awaiting CNIC Approval',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => onNavigate(1),
                                  child: const Text('Open Verification Queue'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (pendingWorkers.isEmpty)
                              const Text(
                                'All worker applications have been reviewed.',
                                style: TextStyle(color: AdminColors.textMuted),
                              )
                            else
                              for (final worker in pendingWorkers)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        AdminColors.navy.withValues(alpha: 0.1),
                                    child: Text(worker.initials),
                                  ),
                                  title: Text(
                                    '${worker.fullName} · ${worker.primaryCategory.displayLabel}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    'CNIC: ${worker.cnic.formatted} · ${worker.serviceArea}',
                                  ),
                                  trailing: FilledButton(
                                    onPressed: () => onNavigate(1),
                                    child: const Text('Review'),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: accent, size: 22),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AdminColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
