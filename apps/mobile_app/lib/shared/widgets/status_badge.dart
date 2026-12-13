import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';

import '../../app/app_theme.dart';

/// Shared pill badge for booking and verification states.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    super.key,
  });

  factory StatusBadge.fromBooking(BookingStatus status) {
    return switch (status) {
      BookingStatus.pending => const StatusBadge(
          label: 'Pending',
          foreground: AppColors.warning,
          background: AppColors.warningSoft,
          icon: Icons.schedule_rounded,
        ),
      BookingStatus.accepted => const StatusBadge(
          label: 'Accepted',
          foreground: AppColors.info,
          background: AppColors.infoSoft,
          icon: Icons.check_circle_outline_rounded,
        ),
      BookingStatus.completed => const StatusBadge(
          label: 'Completed',
          foreground: AppColors.success,
          background: AppColors.successSoft,
          icon: Icons.verified_rounded,
        ),
      BookingStatus.rejected => const StatusBadge(
          label: 'Rejected',
          foreground: AppColors.danger,
          background: AppColors.dangerSoft,
          icon: Icons.cancel_outlined,
        ),
      BookingStatus.cancelled => const StatusBadge(
          label: 'Cancelled',
          foreground: AppColors.textSecondary,
          background: Color(0xFFE2E8F0),
          icon: Icons.block_rounded,
        ),
    };
  }

  factory StatusBadge.fromVerification(VerificationStatus status) {
    return switch (status) {
      VerificationStatus.pending => const StatusBadge(
          label: 'Pending CNIC Review',
          foreground: AppColors.warning,
          background: AppColors.warningSoft,
          icon: Icons.hourglass_top_rounded,
        ),
      VerificationStatus.approved => const StatusBadge(
          label: 'CNIC Verified',
          foreground: AppColors.success,
          background: AppColors.successSoft,
          icon: Icons.verified_user_rounded,
        ),
      VerificationStatus.rejected => const StatusBadge(
          label: 'Verification Rejected',
          foreground: AppColors.danger,
          background: AppColors.dangerSoft,
          icon: Icons.gpp_bad_outlined,
        ),
    };
  }

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

IconData categoryIcon(ServiceCategory category) {
  return switch (category) {
    ServiceCategory.plumber => Icons.plumbing_rounded,
    ServiceCategory.electrician => Icons.electrical_services_rounded,
    ServiceCategory.acTechnician => Icons.ac_unit_rounded,
    ServiceCategory.cleaning => Icons.cleaning_services_rounded,
    ServiceCategory.carpenter => Icons.carpenter_rounded,
  };
}
