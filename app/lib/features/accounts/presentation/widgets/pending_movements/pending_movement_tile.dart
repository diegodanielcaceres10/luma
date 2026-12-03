import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/utils/category_visuals.dart';
import '../../../../../core/utils/currency_format.dart';
import '../../../../../core/utils/date_format.dart';
import '../../../../../core/widgets/cards/movement_tile.dart';
import 'pending_movement.dart';

/// A [PendingMovement] as a stacked [MovementTile]: the description gets the
/// full width, followed by the date and label (category, transfer or invoice),
/// with the amount and row actions at the bottom. The marker is a bare icon,
/// without the framed box the history uses.
class PendingMovementTile extends StatelessWidget {
  final PendingMovement movement;
  final String currency;

  /// Row actions; the read-only recap has none.
  final Widget? trailing;

  static const double _leadingSize = 28;

  const PendingMovementTile({
    super.key,
    required this.movement,
    required this.currency,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final amount = movement.amount;
    final formattedAmount = formatCurrency(amount, currency);

    // Without a category the line is just the date.
    final (leading, label) = switch (movement) {
      CategoryPendingMovement(:final category) => (
          category == null
              ? const MovementLeading.uncategorized(
                  size: _leadingSize,
                  framed: false,
                )
              : MovementLeading.category(
                  size: _leadingSize,
                  framed: false,
                  color: colorFromHex(
                    category.color,
                    fallback: AppColors.authTextSecondary,
                  ),
                ),
          category?.name,
        ),
      TransferPendingMovement() => (
          const MovementLeading.transfer(size: _leadingSize, framed: false),
          movement.displayLabel,
        ),
      InvoicePendingMovement() => (
          const MovementLeading.servicePayment(
            size: _leadingSize,
            framed: false,
          ),
          movement.displayLabel,
        ),
    };

    return MovementTile(
      stacked: true,
      leading: leading,
      title: movement.description,
      subtitle: [formatDate(movement.date), if (label != null) label]
          .join(' · '),
      amountText: amount > 0 ? '+$formattedAmount' : formattedAmount,
      amountColor: amount > 0 ? AppColors.authIncome : AppColors.authExpense,
      trailing: trailing,
    );
  }
}
