import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/empty_state_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/worker_avatar.dart';
import 'book_service_screen.dart';

class VerifiedWorkersTab extends StatefulWidget {
  const VerifiedWorkersTab({
    required this.onBookingCreated,
    super.key,
  });

  final VoidCallback onBookingCreated;

  @override
  State<VerifiedWorkersTab> createState() => _VerifiedWorkersTabState();
}

class _VerifiedWorkersTabState extends State<VerifiedWorkersTab> {
  ServiceCategory? _categoryFilter;

  Future<void> _bookWorker(WorkerProfile worker) async {
    final backend = context.read<SessionController>().backend;
    final services = await backend.services.listServices(activeOnly: true);
    final matching = services
        .where((s) => s.category == worker.primaryCategory)
        .toList();

    if (!mounted) return;
    if (matching.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No active ${worker.primaryCategory.displayLabel} service is currently listed.',
          ),
        ),
      );
      return;
    }

    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookServiceScreen(
          initialService: matching.first,
          preselectedWorker: worker,
        ),
      ),
    );
    if (created == true) {
      widget.onBookingCreated();
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = context.read<SessionController>().backend;

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All Verified'),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                for (final category in ServiceCategory.values) ...[
                  FilterChip(
                    avatar: Icon(categoryIcon(category), size: 16),
                    label: Text(category.displayLabel),
                    selected: _categoryFilter == category,
                    onSelected: (_) => setState(() {
                      _categoryFilter =
                          _categoryFilter == category ? null : category;
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
        const Divider(),
        Expanded(
          child: StreamBuilder<List<WorkerProfile>>(
            stream: backend.workers.watchEligibleWorkers(
              category: _categoryFilter,
            ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: EmptyStateCard(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load workers',
                    subtitle: snapshot.error.toString(),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final workers = snapshot.data!;
              if (workers.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyStateCard(
                    icon: Icons.verified_user_outlined,
                    title: 'No verified workers available',
                    subtitle:
                        'Only admin CNIC-verified technicians appear here. Check back soon or try another skill.',
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: workers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final worker = workers[index];
                  return _WorkerCard(
                    worker: worker,
                    onBook: () => _bookWorker(worker),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({
    required this.worker,
    required this.onBook,
  });

  final WorkerProfile worker;
  final VoidCallback onBook;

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
                WorkerAvatar(worker: worker, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        worker.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${worker.primaryCategory.displayLabel} · ${worker.experienceYears} yrs exp · ${worker.serviceArea}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, size: 17, color: Color(0xFFD97706)),
                        const SizedBox(width: 3),
                        Text(
                          worker.ratingCount == 0
                              ? 'New'
                              : worker.ratingAverage.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${worker.completedJobsCount} jobs',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (worker.bio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                worker.bio,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge.fromVerification(worker.verificationStatus),
                      Text(
                        'CNIC ${worker.cnic.masked}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: onBook,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Book'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
