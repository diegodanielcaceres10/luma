import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luma/features/auth/data/repositories/auth_repository.dart';
import 'package:luma/features/auth/presentation/view_models/auth_view_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../helpers/fakes.dart';

class _FakeAuthRepository implements AuthRepository {
  final events = StreamController<AuthState>.broadcast();

  @override
  bool isAuthenticated = true;

  @override
  Stream<AuthState> get authStateChanges => events.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  late _FakeAuthRepository repository;
  late FakeErrorReporter reporter;
  late AuthViewModel viewModel;

  setUp(() {
    repository = _FakeAuthRepository();
    reporter = FakeErrorReporter();
    viewModel = AuthViewModel(repository, reporter: () async => reporter);
  });

  tearDown(() async {
    viewModel.dispose();
    await repository.events.close();
  });

  Future<void> emitError(Object error) async {
    repository.events.addError(error, StackTrace.current);
    await pumpEventQueue();
  }

  test('a session refresh without network is not reported', () async {
    await emitError(AuthRetryableFetchException(message: 'Failed host lookup'));

    expect(reporter.reports, isEmpty);
    expect(viewModel.isAuthenticated, isTrue);
  });

  test('other stream errors are reported as non fatal', () async {
    await emitError(const AuthException('Broken for user@example.com'));

    final report = reporter.reports.single;
    expect(report.fatal, isFalse);
    expect(report.reason, 'Auth state stream');
    expect(report.error.toString(), contains('AuthException'));
    expect(report.error.toString(), isNot(contains('user@example.com')));
  });

  test('keeps following the session after a stream error', () async {
    await emitError(AuthRetryableFetchException());

    repository.isAuthenticated = false;
    repository.events.add(const AuthState(AuthChangeEvent.signedOut, null));
    await pumpEventQueue();

    expect(viewModel.isAuthenticated, isFalse);
  });

  test('a failing reporter does not raise another error', () async {
    final failing = AuthViewModel(
      repository,
      reporter: () async => throw StateError('no Crashlytics'),
    );
    addTearDown(failing.dispose);

    await emitError(const AuthException('Broken'));
  });
}
