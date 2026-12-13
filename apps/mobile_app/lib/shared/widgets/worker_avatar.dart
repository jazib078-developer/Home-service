import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';

import '../../app/app_theme.dart';

class WorkerAvatar extends StatelessWidget {
  const WorkerAvatar({
    required this.worker,
    this.radius = 24,
    super.key,
  });

  final WorkerProfile worker;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final isVerified = worker.verificationStatus == VerificationStatus.approved;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.navy.withValues(alpha: 0.1),
          child: Text(
            worker.initials,
            style: TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
              fontSize: radius * 0.68,
            ),
          ),
        ),
        if (isVerified)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_rounded,
                size: 16,
                color: AppColors.success,
              ),
            ),
          ),
      ],
    );
  }
}
