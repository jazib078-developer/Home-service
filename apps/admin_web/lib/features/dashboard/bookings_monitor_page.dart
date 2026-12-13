import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';

class BookingsMonitorPage extends StatefulWidget {
  const BookingsMonitorPage({super.key});

  @override
  State<BookingsMonitorPage> createState() => _BookingsMonitorPageState();
}

class _BookingsMonitorPageState extends State<BookingsMonitorPage> {
  BookingStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final backend = context.read<AdminSessionController>().backend;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bookings Monitor',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AdminColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track live customer requests and technician completion statuses.',
            style: TextStyle(color: AdminColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('All'),
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              for (final status in BookingStatus.values)
                FilterChip(
                  label: Text(status.displayLabel),
                  selected: _statusFilter == status,
                  onSelected: (_) => setState(() => _statusFilter = status),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<List<Booking>>(
              stream: backend.bookings.watchAllBookings(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final bookings = snapshot.data!.where((b) {
                  if (_statusFilter != null && b.status != _statusFilter) {
                    return false;
                  }
                  return true;
                }).toList();

                if (bookings.isEmpty) {
                  return const Center(child: Text('No bookings found.'));
                }

                return Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Service')),
                          DataColumn(label: Text('Customer')),
                          DataColumn(label: Text('Worker')),
                          DataColumn(label: Text('Schedule')),
                          DataColumn(label: Text('Fixed Price')),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: [
                          for (final b in bookings)
                            DataRow(
                              cells: [
                                DataCell(Text(b.serviceTitle)),
                                DataCell(Text(b.customerName)),
                                DataCell(Text(b.workerName)),
                                DataCell(Text('${b.scheduledDate} · ${b.timeSlot}')),
                                DataCell(Text(b.fixedPrice.formatted)),
                                DataCell(Text(b.status.displayLabel)),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
