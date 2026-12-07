import 'package:flutter/material.dart';

import '../../config/app_env.dart';

/// Marks every non-production build with a corner ribbon. It wraps the whole
/// app, so it also covers the splash, dialogs and screens outside the shell.
class EnvironmentRibbon extends StatelessWidget {
  final String environment;
  final Widget child;

  const EnvironmentRibbon({
    super.key,
    this.environment = AppEnv.environment,
    required this.child,
  });

  /// Ribbon text for an `APP_ENV` value, or null in production. A missing or
  /// unknown value counts as development, so only an explicit `production`
  /// hides the ribbon.
  static String? labelFor(String environment) =>
      switch (environment.trim().toLowerCase()) {
        'production' => null,
        'local' => 'LOCAL',
        'staging' => 'STAGING',
        'test' => 'TEST',
        _ => 'DEV',
      };

  @override
  Widget build(BuildContext context) {
    final label = labelFor(environment);
    if (label == null) return child;

    // Explicit directions: there is no Directionality above the app.
    return Banner(
      message: label,
      location: BannerLocation.topEnd,
      textDirection: TextDirection.ltr,
      layoutDirection: TextDirection.ltr,
      child: child,
    );
  }
}
