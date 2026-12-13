import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/error_banner.dart';
import '../../shared/widgets/worker_avatar.dart';

class BookServiceScreen extends StatefulWidget {
  const BookServiceScreen({
    required this.initialService,
    this.preselectedWorker,
    super.key,
  });

  final ServiceItem initialService;
  final WorkerProfile? preselectedWorker;

  @override
  State<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends State<BookServiceScreen> {
  static const List<String> _timeSlots = [
    '09:00 AM - 11:00 AM',
    '11:00 AM - 01:00 PM',
    '02:00 PM - 04:00 PM',
    '04:00 PM - 06:00 PM',
  ];

  late ServiceItem _selectedService;
  String? _selectedWorkerId;
  late DateTime _selectedDate;
  String _selectedSlot = _timeSlots.first;
  late TextEditingController _addressController;
  final _notesController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedService = widget.initialService;
    _selectedWorkerId = widget.preselectedWorker?.id;
    _selectedDate = DateTime.now().add(const Duration(days: 1));
    final userAddress = context.read<SessionController>().currentUser?.defaultAddress ?? '';
    _addressController = TextEditingController(text: userAddress);
  }

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitBooking() async {
    final session = context.read<SessionController>();
    final user = session.currentUser;
    if (user == null) return;

    final workerId = _selectedWorkerId;
    if (workerId == null) {
      setState(() => _errorMessage = 'Select a CNIC-verified technician first.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      await session.backend.bookings.createBooking(
        customerId: user.id,
        workerId: workerId,
        serviceId: _selectedService.id,
        scheduledDate: dateStr,
        timeSlot: _selectedSlot,
        address: _addressController.text,
        notes: _notesController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking submitted! The worker has been notified.'),
        ),
      );
      Navigator.of(context).pop(true);
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = err.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = context.read<SessionController>().backend;
    final formattedDate = DateFormat('EEE, dd MMM yyyy').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Booking')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  ErrorBanner(message: _errorMessage!),
                  const SizedBox(height: 14),
                ],
                StreamBuilder<List<ServiceItem>>(
                  stream: backend.services.watchServices(activeOnly: true),
                  builder: (context, svcSnap) {
                    final categoryServices = (svcSnap.data ?? [_selectedService])
                        .where((s) => s.category == _selectedService.category)
                        .toList();

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_selectedService.category.displayLabel} · Fixed Price Service',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navyLight,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (widget.preselectedWorker != null && categoryServices.length > 1)
                              DropdownButtonFormField<String>(
                                initialValue: _selectedService.id,
                                decoration: const InputDecoration(
                                  labelText: 'Select Fixed-Price Service',
                                ),
                                items: [
                                  for (final item in categoryServices)
                                    DropdownMenuItem(
                                      value: item.id,
                                      child: Text(
                                        '${item.title} (${item.fixedPrice.formatted})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (id) {
                                  if (id == null) return;
                                  final match = categoryServices
                                      .where((s) => s.id == id)
                                      .firstOrNull;
                                  if (match != null) {
                                    setState(() => _selectedService = match);
                                  }
                                },
                              )
                            else
                              Text(
                                _selectedService.title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.successSoft,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _selectedService.fixedPrice.formatted,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Cash on Delivery · No bargaining',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  '1. Select CNIC-Verified Worker',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<WorkerProfile>>(
                  stream: backend.workers.watchEligibleWorkers(
                    category: _selectedService.category,
                  ),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final workers = snapshot.data!;
                    if (workers.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No verified ${_selectedService.category.displayLabel} worker is available right now. Please try another category or check back after Admin verification.',
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }

                    final effectiveSelected =
                        workers.any((w) => w.id == _selectedWorkerId)
                            ? _selectedWorkerId
                            : workers.first.id;
                    if (effectiveSelected != _selectedWorkerId) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() => _selectedWorkerId = effectiveSelected);
                        }
                      });
                    }

                    return Column(
                      children: [
                        for (final worker in workers) ...[
                          Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: effectiveSelected == worker.id
                                    ? AppColors.navy
                                    : AppColors.border,
                                width: effectiveSelected == worker.id ? 1.8 : 1,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => _selectedWorkerId = worker.id),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    WorkerAvatar(worker: worker, radius: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            worker.fullName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            '${worker.experienceYears} yrs exp · ${worker.serviceArea}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      effectiveSelected == worker.id
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      color: effectiveSelected == worker.id
                                          ? AppColors.navy
                                          : AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  '2. Schedule Date & Time',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _isSubmitting ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text('Service Date: $formattedDate'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in _timeSlots)
                      ChoiceChip(
                        label: Text(slot),
                        selected: _selectedSlot == slot,
                        onSelected: (_) => setState(() => _selectedSlot = slot),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  '3. Address & Notes',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _addressController,
                  enabled: !_isSubmitting,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Complete Address (Faisalabad)',
                    hintText: 'House / Street / Colony name',
                    prefixIcon: Icon(Icons.home_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesController,
                  enabled: !_isSubmitting,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Problem Description (optional)',
                    hintText: 'Any extra detail for the technician...',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submitBooking,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Confirm Booking · ${_selectedService.fixedPrice.formatted}',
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
