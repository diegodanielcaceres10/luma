import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../buttons/primary_button.dart';
import '../buttons/secondary_button.dart';

/// Asks the user to confirm before continuing, e.g. before saving a record.
///
/// Resolves to `true` only when "Sí" is pressed. Pressing "No" or tapping
/// outside the dialog resolves to `false`, so nothing is saved by accident.
Future<bool> showConfirmDialog(
  BuildContext context, {
  String title = '¿Estás seguro?',
  String message = '¿Seguro que querés continuar?',
  String confirmLabel = 'Sí',
  String cancelLabel = 'No',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.authBackgroundBottom,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.authCardBorder),
      ),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.authTextPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.authTextSecondary,
          fontSize: 14,
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: cancelLabel,
                labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                label: confirmLabel,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
