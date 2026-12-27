import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/currency_format.dart';

/// Message for a pending amount that must be covered with movements before
/// saving. [kind] is either 'ingreso' or 'gasto'.
String blockedRemainderMessage(String kind) =>
    'Para guardar, hay que cubrir este importe con ${kind}s. '
    'Los gastos no controlados están desactivados.';

/// Compact line with the amount covered by the loaded movements. It stays
/// quiet on purpose so that [UnjustifiedPanel] below it stands out.
class MovementsTotalRow extends StatelessWidget {
  final double total;
  final String currency;

  const MovementsTotalRow({
    super.key,
    required this.total,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Flexible(
          child: Text(
            'Total de movimientos',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.authTextSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          formatCurrency(total, currency),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.authTextPrimary,
          ),
        ),
      ],
    );
  }
}

/// Highlighted result of a justification: what is still unjustified and what
/// that means for saving.
class UnjustifiedPanel extends StatelessWidget {
  final Color tone;
  final IconData icon;
  final String title;
  final String message;
  final String currency;

  /// Pending amount, signed. `null` when there is nothing to show.
  final double? amount;

  const UnjustifiedPanel({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    required this.message,
    required this.currency,
    this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final pending = amount;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tone.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: tone, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                  if (pending != null) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${pending > 0 ? '+' : ''}'
                        '${formatCurrency(pending, currency)}',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: tone,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.authTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
