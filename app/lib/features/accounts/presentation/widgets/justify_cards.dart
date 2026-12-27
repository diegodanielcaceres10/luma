import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import 'justification_summary.dart';
import 'pending_movement_persistence.dart';

class NothingToJustifyCard extends StatelessWidget {
  final VoidCallback onBack;

  const NothingToJustifyCard({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.authCardFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.authCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline_rounded,
              color: AppColors.authAccent, size: 28),
          const SizedBox(height: 12),
          const Text(
            'No hay nada sin declarar',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.authTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Esta cuenta no tiene saldo sin declarar este mes.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.authTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SecondaryButton(
              label: 'Volver',
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(vertical: 14),
              borderRadius: 30,
              onPressed: onBack,
            ),
          ),
        ],
      ),
    );
  }
}

class JustifySummaryCard extends StatelessWidget {
  final double total;
  final double? remainder;
  final String currency;

  const JustifySummaryCard({
    super.key,
    required this.total,
    required this.remainder,
    required this.currency,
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
      title = 'Cargando datos';
      message = 'Esperá a que termine de cargar el saldo sin declarar.';
    } else if (rem.abs() < kRemainderEpsilon) {
      tone = AppColors.authAccent;
      icon = Icons.check_rounded;
      title = 'Todo justificado';
      message = 'No va a quedar saldo sin declarar este mes en esta cuenta.';
    } else {
      // Partial justification is always valid on this screen.
      final kind = rem > 0 ? 'ingreso' : 'gasto';
      tone = rem > 0 ? AppColors.authIncome : AppColors.authExpense;
      icon = Icons.priority_high_rounded;
      title = 'Diferencia sin justificar';
      message = 'Puedes guardar. Seguirá como $kind sin declarar de este mes.';
      pending = rem;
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
