import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_env.dart';
import '../../features/home/data/models/version_check_result.dart';
import '../../features/home/data/services/app_update_service.dart';
import 'backend_availability.dart';

/// What the app should do once its startup work is done.
sealed class BootstrapResult {
  const BootstrapResult();
}

/// The app can start. [pendingUpdateMessage] is set when the installed version
/// is outdated but still usable; LumaApp shows it once the first screen is
/// built.
final class BootstrapReady extends BootstrapResult {
  final String? pendingUpdateMessage;

  const BootstrapReady({this.pendingUpdateMessage});
}

/// The installed version is below the minimum one: only the update-required
/// screen is shown.
final class BootstrapBlocked extends BootstrapResult {
  final String message;

  const BootstrapBlocked(this.message);
}

/// Supabase can't be reached, so the app would not work if it started.
final class BootstrapUnavailable extends BootstrapResult {
  const BootstrapUnavailable();
}

/// Startup work that used to live in `main()`: starts the backend and checks
/// the installed version. The steps are injected so it can be tested without
/// a network.
class AppInitializer {
  final Future<void> Function() initializeBackend;
  final Future<VersionCheckResult?> Function() checkVersion;

  /// Keeps the splash from waiting forever on a request that never answers.
  final Duration versionCheckTimeout;

  const AppInitializer({
    required this.initializeBackend,
    required this.checkVersion,
    this.versionCheckTimeout = const Duration(seconds: 10),
  });

  factory AppInitializer.production() {
    return AppInitializer(
      initializeBackend: () => Supabase.initialize(
        url: AppEnv.supabaseUrl,
        publishableKey: AppEnv.supabasePublishableKey,
      ),
      checkVersion: _checkInstalledVersion,
    );
  }

  /// A backend initialization failure is rethrown: the caller decides how to
  /// show it. The version check is also the first request to Supabase, so it
  /// blocks startup only if Supabase is unreachable; its other errors are
  /// ignored.
  Future<BootstrapResult> run() async {
    await initializeBackend();

    VersionCheckResult? version;
    try {
      version = await checkVersion().timeout(versionCheckTimeout);
    } catch (error) {
      if (isBackendUnreachable(error)) return const BootstrapUnavailable();
    }

    return switch (version?.status) {
      VersionCheckStatus.blocked => BootstrapBlocked(version!.message),
      VersionCheckStatus.outdatedButUsable =>
        BootstrapReady(pendingUpdateMessage: version!.message),
      _ => const BootstrapReady(),
    };
  }
}

/// Calls the `check-app-version` Edge Function with the installed version
/// (`PackageInfo`, the real one, nothing forced). Errors are handled by
/// [AppInitializer.run].
Future<VersionCheckResult?> _checkInstalledVersion() async {
  final info = await PackageInfo.fromPlatform();
  return AppUpdateService(Supabase.instance.client).checkVersion(info.version);
}
