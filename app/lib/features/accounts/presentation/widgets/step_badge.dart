import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Pill that shows the current step of a wizard. [step] starts at 1.
class StepBadge extends StatelessWidget {
  final int step;
  final int total;

  const StepBadge({super.key, required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.authAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.authAccent.withValues(alpha: 0.40),
        ),
      ),
      child: Text(
        'Paso $step de $total',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.authAccent,
        ),
      ),
    );
  }
}
