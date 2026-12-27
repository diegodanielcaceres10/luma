import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/currency_format.dart';
import 'justification_summary.dart';
import 'pending_movement_persistence.dart';

/// Last step of the closed-month justification: the balances typed, what the
/// movements cover and what will stay as the month's uncontrolled total.
class ClosedMonthSummaryCard extends StatelessWidget {
  final double openingBalance;
  final double closingBalance;
  final double difference;
  final double movementsTotal;
  final double remainder;
  final String currency;

  /// Month in lowercase, as it reads inside a sentence.
  final String monthLabel;

  /// When false, the difference can't be saved until movements cover it.
  final bool uncontrolledExpensesEnabled;

  const ClosedMonthSummaryCard({
    super.key,
    required this.openingBalance,
    required this.closingBalance,
    required this.difference,
    required this.movementsTotal,
    required this.remainder,
    required this.currency,
    required this.monthLabel,
    required this.uncontrolledExpensesEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final Color tone;
    final IconData icon;
    final String title;
    final String message;
    double? pending;

    if (remainder.abs() < kRemainderEpsilon) {
      tone = AppColors.authAccent;
      icon = Icons.check_rounded;
      title = 'Todo justificado';
      message = 'No va a quedar saldo sin declarar en $monthLabel.';
    } else {
      final kind = remainder > 0 ? 'ingreso' : 'gasto';
      tone = remainder > 0 ? AppColors.authIncome : AppColors.authExpense;
      pending = remainder;
      if (uncontrolledExpensesEnabled) {
        icon = Icons.priority_high_rounded;
        title = 'Diferencia sin justificar';
        message = 'Puedes guardar. Quedará como $kind sin declarar de '
            '$monthLabel.';
      } else {
        icon = Icons.lock_outline_rounded;
        title = 'Falta justificar';
        message = blockedRemainderMessage(kind);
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryRow(
            label: 'Saldo inicial',
            value: formatCurrency(openingBalance, currency),
          ),
          _SummaryRow(
            label: 'Saldo final',
            value: formatCurrency(closingBalance, currency),
          ),
          _SummaryRow(
            label: 'Diferencia',
            value: formatCurrency(difference, currency),
          ),
          _SummaryRow(
            label: 'Total de movimientos',
            value: formatCurrency(movementsTotal, currency),
          ),
          const SizedBox(height: 8),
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

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.authTextSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.authTextPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
