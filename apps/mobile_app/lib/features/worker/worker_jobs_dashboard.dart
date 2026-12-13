import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/empty_state_card.dart';
import '../../shared/widgets/status_badge.dart';

class WorkerJobsDashboard extends StatelessWidget {
  const WorkerJobsDashboard({
    required this.worker,
    super.key,
  });

  final WorkerProfile worker;

  Future<void> _toggleAvailability(BuildContext context, bool value) async {
    final backend = context.read<SessionController>().backend;
    try {
      await backend.workers.setAvailability(
        workerId: worker.id,
        isAvailable: value,
      );
    } on DomainException catch (err) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  Future<void> _accept(BuildContext context, Booking booking) async {
    final backend = context.read<SessionController>().backend;
    try {
      await backend.bookings.acceptBooking(
        bookingId: booking.id,
        workerId: worker.id,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order accepted. Customer notified.')),
      );
    } on DomainException catch (err) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  Future<void> _reject(BuildContext context, Booking booking) async {
    final controller = TextEditingController(text: 'Busy at requested slot');
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Service Request'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Reason for customer',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Decline Order'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !context.mounted) return;

    try {
      await context.read<SessionController>().backend.bookings.rejectBooking(
            bookingId: booking.id,
            workerId: worker.id,
            reason: reason,
          );
    } on DomainException catch (err) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  Future<void> _complete(BuildContext context, Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Work Completed?'),
        content: Text(
          'Confirm ${booking.serviceTitle} is finished and ${booking.fixedPrice.formatted} (${booking.paymentMethod}) has been settled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not Yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Mark Complete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<SessionController>().backend.bookings.completeBooking(
            bookingId: booking.id,
            workerId: worker.id,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job marked complete!')),
      );
    } on DomainException catch (err) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = context.read<SessionController>().backend;

    return StreamBuilder<List<Booking>>(
      stream: backend.bookings.watchWorkerBookings(worker.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: EmptyStateCard(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load worker bookings',
              subtitle: snapshot.error.toString(),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bookings = snapshot.data!;
        final incoming =
            bookings.where((b) => b.status == BookingStatus.pending).toList();
        final active =
            bookings.where((b) => b.status == BookingStatus.accepted).toList();
        final completed =
            bookings.where((b) => b.status == BookingStatus.completed).toList();
        final earningsPkr = completed.fold<MoneyPkr>(
          MoneyPkr.fromInt(0),
          (sum, b) => sum + b.fixedPrice,
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _WorkerStatsCard(
              worker: worker,
              completedCount: completed.length,
              totalEarnings: earningsPkr,
              onToggleAvailability: (val) => _toggleAvailability(context, val),
            ),
            const SizedBox(height: 18),
            _SectionHeader(
              title: 'INCOMING REQUESTS',
              count: incoming.length,
            ),
            const SizedBox(height: 8),
            if (incoming.isEmpty)
              const EmptyStateCard(
                icon: Icons.inbox_outlined,
                title: 'No pending requests',
                subtitle: 'New customer requests for your skill appear here.',
              )
            else
              for (final b in incoming) ...[
                _WorkerBookingCard(
                  booking: b,
                  primaryActionLabel: 'Accept',
                  onPrimaryAction: () => _accept(context, b),
                  secondaryActionLabel: 'Decline',
                  onSecondaryAction: () => _reject(context, b),
                ),
                const SizedBox(height: 12),
              ],
            const SizedBox(height: 18),
            _SectionHeader(
              title: 'ACTIVE JOBS',
              count: active.length,
            ),
            const SizedBox(height: 8),
            if (active.isEmpty)
              const EmptyStateCard(
                icon: Icons.engineering_outlined,
                title: 'No active jobs in progress',
                subtitle: 'Accepted orders appear here until marked completed.',
              )
            else
              for (final b in active) ...[
                _WorkerBookingCard(
                  booking: b,
                  primaryActionLabel: 'Mark Completed',
                  onPrimaryAction: () => _complete(context, b),
                ),
                const SizedBox(height: 12),
              ],
            if (completed.isNotEmpty) ...[
              const SizedBox(height: 18),
              _SectionHeader(
                title: 'COMPLETED EARNINGS HISTORY',
                count: completed.length,
              ),
              const SizedBox(height: 8),
              for (final b in completed) ...[
                _WorkerBookingCard(booking: b),
                const SizedBox(height: 12),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _WorkerStatsCard extends StatelessWidget {
  const _WorkerStatsCard({
    required this.worker,
    required this.completedCount,
    required this.totalEarnings,
    required this.onToggleAvailability,
  });

  final WorkerProfile worker;
  final int completedCount;
  final MoneyPkr totalEarnings;
  final ValueChanged<bool> onToggleAvailability;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge.fromVerification(worker.verificationStatus),
                const Spacer(),
                Text(
                  worker.primaryCategory.displayLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Completed Jobs',
                    value: '$completedCount',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'Earnings (Recorded)',
                    value: totalEarnings.formatted,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Available for New Bookings',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                worker.isAvailable
                    ? 'Visible in customer search results'
                    : 'Hidden from new customer bookings',
                style: const TextStyle(fontSize: 12),
              ),
              value: worker.isAvailable,
              onChanged: onToggleAvailability,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _WorkerBookingCard extends StatelessWidget {
  const _WorkerBookingCard({
    required this.booking,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final Booking booking;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.serviceTitle,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                StatusBadge.fromBooking(booking.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Customer: ${booking.customerName} (${booking.customerPhone.localFormatted})',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Slot: ${booking.scheduledDate} · ${booking.timeSlot}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              'Address: ${booking.address}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (booking.notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Notes: ${booking.notes}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              ),
            ],
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.fixedPrice.formatted,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (secondaryActionLabel != null && onSecondaryAction != null)
                      OutlinedButton(
                        onPressed: onSecondaryAction,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          minimumSize: const Size(0, 38),
                        ),
                        child: Text(secondaryActionLabel!),
                      ),
                    if (primaryActionLabel != null && onPrimaryAction != null)
                      FilledButton(
                        onPressed: onPrimaryAction,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 38),
                        ),
                        child: Text(primaryActionLabel!),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
