import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luma/app/bootstrap/backend_availability.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('a timeout means the backend is unreachable', () {
    expect(isBackendUnreachable(TimeoutException('too slow')), isTrue);
  });

  test('a request without response means the backend is unreachable', () {
    expect(
      isBackendUnreachable(const FunctionException(status: 0)),
      isTrue,
    );
  });

  for (final status in [502, 503, 504, 540]) {
    test('status $status means the backend is unreachable', () {
      expect(
        isBackendUnreachable(FunctionException(status: status)),
        isTrue,
      );
    });
  }

  for (final status in [400, 401, 404, 500, 546]) {
    test('status $status only affects the function', () {
      expect(
        isBackendUnreachable(FunctionException(status: status)),
        isFalse,
      );
    });
  }

  // The session is refreshed while the request is sent, so its failures also
  // arrive with status 0.
  test('a retryable session refresh failure means unreachable', () {
    expect(
      isBackendUnreachable(
        FunctionException(status: 0, details: AuthRetryableFetchException()),
      ),
      isTrue,
    );
  });

  test('a rejected session does not mean unreachable', () {
    expect(
      isBackendUnreachable(
        const FunctionException(
          status: 0,
          details: AuthException('Invalid Refresh Token', statusCode: '400'),
        ),
      ),
      isFalse,
    );
  });

  test('a paused project during session refresh means unreachable', () {
    expect(
      isBackendUnreachable(
        const FunctionException(
          status: 0,
          details: AuthException('Project paused', statusCode: '540'),
        ),
      ),
      isTrue,
    );
  });

  test('other errors do not mean unreachable', () {
    expect(isBackendUnreachable(const FormatException('bad body')), isFalse);
    expect(isBackendUnreachable(ArgumentError('unknown status')), isFalse);
  });
}
