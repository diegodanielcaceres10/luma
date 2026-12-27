import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import 'justification_summary.dart';
import 'pending_movement_persistence.dart';

class MovementsSummaryCard extends StatelessWidget {
  final double total;

  final double? remainder;
  final String currency;

  /// When false, the difference can't be saved until movements cover it.
  final bool uncontrolledExpensesEnabled;

  const MovementsSummaryCard({
    super.key,
    required this.total,
    required this.remainder,
    required this.currency,
    required this.uncontrolledExpensesEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final rem = remainder;

    final Color tone;
    final IconData icon;
    final String title;
    final String message;
    double? pending;

    if (rem == null) {
      tone = AppColors.authTextSecondary;
      icon = Icons.info_outline_rounded;
      title = 'Falta el saldo nuevo';
      message = 'Ingresa el nuevo saldo para calcular la diferencia.';
    } else if (rem.abs() < kRemainderEpsilon) {
      tone = AppColors.authAccent;
      icon = Icons.check_rounded;
      title = 'Coincide con la diferencia';
      message = 'El saldo se actualiza correctamente.';
    } else {
      final kind = rem > 0 ? 'ingreso' : 'gasto';
      tone = rem > 0 ? AppColors.authIncome : AppColors.authExpense;
      pending = rem;
      if (uncontrolledExpensesEnabled) {
        icon = Icons.priority_high_rounded;
        title = 'Diferencia sin justificar';
        message = 'Puedes guardar. Se ajustará el saldo como $kind no '
            'controlado, sin registrar un movimiento.';
      } else {
        icon = Icons.lock_outline_rounded;
        title = 'Falta justificar';
        message = 'Para guardar, hay que cubrir este importe con ${kind}s. '
            'Los gastos no controlados están desactivados.';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.authCardFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.authCardBorder),
      ),
      child: Column(
        children: [
          MovementsTotalRow(total: total, currency: currency),
          const SizedBox(height: 12),
          UnjustifiedPanel(
            tone: tone,
            icon: icon,
            title: title,
            message: message,
            currency: currency,
            amount: pending,
          ),
        ],
      ),
    );
  }
}
