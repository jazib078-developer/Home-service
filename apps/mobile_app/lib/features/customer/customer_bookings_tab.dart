import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/empty_state_card.dart';
import '../../shared/widgets/status_badge.dart';

class CustomerBookingsTab extends StatelessWidget {
  const CustomerBookingsTab({super.key});

  Future<void> _cancelBooking(BuildContext context, Booking booking) async {
    final session = context.read<SessionController>();
    final customerId = session.currentUser?.id;
    if (customerId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: Text(
          'Cancel ${booking.serviceTitle} scheduled for ${booking.scheduledDate}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await session.backend.bookings.cancelBooking(
        bookingId: booking.id,
        customerId: customerId,
        reason: 'Cancelled by customer',
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled.')),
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
    final session = context.watch<SessionController>();
    final user = session.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<List<Booking>>(
      stream: session.backend.bookings.watchCustomerBookings(user.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: EmptyStateCard(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load bookings',
              subtitle: snapshot.error.toString(),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bookings = snapshot.data!;
        if (bookings.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: EmptyStateCard(
              icon: Icons.receipt_long_outlined,
              title: 'No bookings yet',
              subtitle:
                  'Select a fixed-price service from the Services tab to book a CNIC-verified technician.',
            ),
          );
        }

        final active = bookings.where((b) => b.status.isActive).toList();
        final history = bookings.where((b) => b.status.isTerminal).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (active.isNotEmpty) ...[
              const Text(
                'ACTIVE BOOKINGS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              for (final booking in active) ...[
                _BookingCard(
                  booking: booking,
                  onCancel: booking.status == BookingStatus.pending
                      ? () => _cancelBooking(context, booking)
                      : null,
                ),
                const SizedBox(height: 12),
              ],
            ],
            if (history.isNotEmpty) ...[
              if (active.isNotEmpty) const SizedBox(height: 8),
              const Text(
                'BOOKING HISTORY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              for (final booking in history) ...[
                _BookingCard(booking: booking),
                const SizedBox(height: 12),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    this.onCancel,
  });

  final Booking booking;
  final VoidCallback? onCancel;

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
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                StatusBadge.fromBooking(booking.status),
              ],
            ),
            const SizedBox(height: 10),
            _DetailRow(
              icon: Icons.engineering_outlined,
              text: 'Technician: ${booking.workerName}',
            ),
            const SizedBox(height: 5),
            _DetailRow(
              icon: Icons.calendar_today_outlined,
              text: '${booking.scheduledDate} · ${booking.timeSlot}',
            ),
            const SizedBox(height: 5),
            _DetailRow(
              icon: Icons.location_on_outlined,
              text: booking.address,
            ),
            if (booking.rejectionOrCancelReason != null) ...[
              const SizedBox(height: 6),
              _DetailRow(
                icon: Icons.info_outline_rounded,
                text: 'Note: ${booking.rejectionOrCancelReason}',
              ),
            ],
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${booking.fixedPrice.formatted} · ${booking.paymentMethod}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (onCancel != null) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    child: const Text('Cancel Request'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textMuted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
