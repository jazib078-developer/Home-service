import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';

class WorkerVerificationPage extends StatefulWidget {
  const WorkerVerificationPage({super.key});

  @override
  State<WorkerVerificationPage> createState() => _WorkerVerificationPageState();
}

class _WorkerVerificationPageState extends State<WorkerVerificationPage> {
  VerificationStatus? _filter;

  Future<void> _approve(WorkerProfile worker) async {
    final backend = context.read<AdminSessionController>().backend;
    try {
      await backend.workers.approveWorker(worker.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${worker.fullName} CNIC approved.')),
      );
    } on DomainException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  Future<void> _reject(WorkerProfile worker) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject ${worker.fullName}'),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason',
            hintText: 'e.g. CNIC digits do not match uploaded photo',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !mounted) return;

    try {
      await context.read<AdminSessionController>().backend.workers.rejectWorker(
            workerId: worker.id,
            reason: reason,
          );
    } on DomainException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  Future<void> _toggleBlock(WorkerProfile worker) async {
    try {
      await context
          .read<AdminSessionController>()
          .backend
          .workers
          .setWorkerBlocked(
            workerId: worker.id,
            isBlocked: !worker.isBlocked,
          );
    } on DomainException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = context.read<AdminSessionController>().backend;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CNIC Worker Verification',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AdminColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Verify worker CNIC details before granting booking access.',
            style: TextStyle(color: AdminColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('All'),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final status in VerificationStatus.values)
                FilterChip(
                  label: Text(status.displayLabel),
                  selected: _filter == status,
                  onSelected: (_) => setState(() => _filter = status),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<List<WorkerProfile>>(
              stream: backend.workers.watchAllWorkers(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final filtered = snapshot.data!.where((w) {
                  if (_filter != null && w.verificationStatus != _filter) {
                    return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No workers match the selected filter.'),
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final worker = filtered[index];
                    return _WorkerReviewCard(
                      worker: worker,
                      onApprove: () => _approve(worker),
                      onReject: () => _reject(worker),
                      onToggleBlock: () => _toggleBlock(worker),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerReviewCard extends StatelessWidget {
  const _WorkerReviewCard({
    required this.worker,
    required this.onApprove,
    required this.onReject,
    required this.onToggleBlock,
  });

  final WorkerProfile worker;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onToggleBlock;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (worker.verificationStatus) {
      VerificationStatus.pending => (AdminColors.warning, AdminColors.warningSoft),
      VerificationStatus.approved => (AdminColors.success, AdminColors.successSoft),
      VerificationStatus.rejected => (AdminColors.danger, AdminColors.dangerSoft),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 260, maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        worker.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          worker.verificationStatus.displayLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ),
                      if (worker.isBlocked)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AdminColors.dangerSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'BLOCKED',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AdminColors.danger,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'CNIC: ${worker.cnic.formatted} · Phone: ${worker.phone.localFormatted}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AdminColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Skill: ${worker.primaryCategory.displayLabel} (${worker.experienceYears} yrs) · Area: ${worker.serviceArea}',
                    style: const TextStyle(color: AdminColors.textSecondary),
                  ),
                  if (worker.rejectionReason != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Rejection note: ${worker.rejectionReason}',
                      style: const TextStyle(color: AdminColors.danger),
                    ),
                  ],
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (worker.verificationStatus != VerificationStatus.approved)
                  FilledButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Approve CNIC'),
                  ),
                if (worker.verificationStatus != VerificationStatus.rejected)
                  OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Reject'),
                  ),
                TextButton(
                  onPressed: onToggleBlock,
                  style: TextButton.styleFrom(
                    foregroundColor:
                        worker.isBlocked ? AdminColors.success : AdminColors.danger,
                  ),
                  child: Text(worker.isBlocked ? 'Unblock' : 'Block'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
