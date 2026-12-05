import 'package:flutter/material.dart';

import '../../core/widgets/buttons/primary_button.dart';
import '../theme/app_colors.dart';

/// Shown when the app could not start (the backend failed to initialize or
/// can't be reached), so the splash doesn't loop forever with no way out.
class BootstrapErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  final String title;
  final String? message;

  const BootstrapErrorView({
    super.key,
    required this.onRetry,
    this.title = 'No pudimos iniciar Luma',
    this.message,
  });

  const BootstrapErrorView.unavailable({super.key, required this.onRetry})
      : title = 'No pudimos conectar con Luma',
        message = 'Revisa tu conexión a internet o inténtalo de nuevo en unos '
            'minutos.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authBackgroundTop,
      body: SafeArea(
        child: Center(
          // Scrolls instead of overflowing on small screens or large fonts.
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.authCardFill,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.authCardBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.authTextSecondary,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: AppColors.authTextPrimary,
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.authTextSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'Reintentar',
                    icon: Icons.refresh_rounded,
                    onPressed: onRetry,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
