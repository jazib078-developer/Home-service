import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';

import '../../app/app_theme.dart';
import '../../shared/widgets/status_badge.dart';

class WorkerVerificationGate extends StatelessWidget {
  const WorkerVerificationGate({
    required this.worker,
    required this.onEditProfile,
    super.key,
  });

  final WorkerProfile worker;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final isBlocked = worker.isBlocked;
    final isRejected = worker.verificationStatus == VerificationStatus.rejected;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isBlocked
                            ? Icons.block_rounded
                            : isRejected
                                ? Icons.gpp_bad_outlined
                                : Icons.verified_user_outlined,
                        size: 32,
                        color: isBlocked || isRejected
                            ? AppColors.danger
                            : AppColors.warning,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isBlocked
                              ? 'Worker Account Blocked'
                              : isRejected
                                  ? 'Verification Rejected'
                                  : 'Awaiting Admin Approval',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StatusBadge.fromVerification(worker.verificationStatus),
                  const SizedBox(height: 14),
                  Text(
                    isBlocked
                        ? 'Your worker profile has been blocked by an administrator. Contact the platform support desk for review.'
                        : isRejected
                            ? 'Please review the reason below, update your CNIC or profile details, and resubmit for approval.'
                            : 'Your CNIC (${worker.cnic.formatted}) has been submitted. Once an administrator verifies your CNIC in the Admin Portal, your job dashboard will unlock automatically.',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (worker.rejectionReason != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Admin note: ${worker.rejectionReason}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 28),
                  _InfoLine(label: 'Name', value: worker.fullName),
                  _InfoLine(label: 'CNIC', value: worker.cnic.formatted),
                  _InfoLine(
                    label: 'Skill',
                    value:
                        '${worker.primaryCategory.displayLabel} (${worker.experienceYears} yrs)',
                  ),
                  _InfoLine(label: 'Area', value: worker.serviceArea),
                  if (!isBlocked) ...[
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: onEditProfile,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Update & Resubmit Details'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
