import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/currency_format.dart';
import 'pending_movement_persistence.dart';

/// Tells how much of a balance difference is still unjustified.
class RemainderHint extends StatelessWidget {
  final double remainder;
  final String currency;

  /// When false, the whole difference has to be covered with movements.
  final bool uncontrolledExpensesEnabled;

  const RemainderHint({
    super.key,
    required this.remainder,
    required this.currency,
    required this.uncontrolledExpensesEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final isJustified = remainder.abs() < kRemainderEpsilon;
    final sign = remainder > 0 ? '+' : '';
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isJustified
                ? 'Ya justificaste toda la diferencia.'
                : 'Todavía falta justificar '
                    '$sign${formatCurrency(remainder, currency)}.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isJustified
                  ? AppColors.authAccent
                  : AppColors.authTextPrimary,
            ),
          ),
          if (!isJustified && !uncontrolledExpensesEnabled) ...[
            const SizedBox(height: 2),
            const Text(
              'Los gastos no controlados están desactivados. '
              'Cargá movimientos hasta llegar a cero.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.authTextSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
