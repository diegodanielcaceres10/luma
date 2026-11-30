import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Gateway errors and 540, Supabase's code for a paused project.
const _unavailableStatuses = {502, 503, 504, 540};

/// Whether [error] means Supabase itself can't be reached, as opposed to a
/// problem limited to the request that failed.
bool isBackendUnreachable(Object error) {
  if (error is TimeoutException) return true;
  if (error is! FunctionException) return false;
  if (error.status != 0) return _unavailableStatuses.contains(error.status);

  // Status 0: no response. The session is refreshed while the request is
  // sent, so a session the server rejected also ends up here.
  final cause = error.details;
  if (cause is! AuthException) return true;
  return cause is AuthRetryableFetchException ||
      _unavailableStatuses.contains(int.tryParse(cause.statusCode ?? ''));
}
