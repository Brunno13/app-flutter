import 'dart:async';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';

void main() {
  test('forwards the typed fields to the view state', () {
    final viewModel = AuthViewModel(FakeAuthRepository());
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');

    expect(viewModel.email, 'tester@example.org');
    expect(viewModel.password, 'secret');
    expect(viewModel.canSubmit, isTrue);
    expect(viewModel.isSubmitting, isFalse);
    expect(viewModel.failure, isNull);
  });

  test('submit reaches the repository and clears the password', () async {
    final repository = FakeAuthRepository();
    final viewModel = AuthViewModel(repository);
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    await viewModel.submit();
    await pumpEventQueue();

    expect(repository.logins, [
      (email: 'tester@example.org', password: 'secret'),
    ]);
    expect(viewModel.password, '');
    expect(viewModel.failure, isNull);
    expect(viewModel.isSubmitting, isFalse);
    expect(viewModel.canSubmit, isTrue);
  });

  test('submit keeps the failure and the password for a retry', () async {
    final repository = FakeAuthRepository()
      ..nextFailure = const InvalidCredentialsFailure();
    final viewModel = AuthViewModel(repository);
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    await viewModel.submit();
    await pumpEventQueue();

    expect(viewModel.failure, const InvalidCredentialsFailure());
    expect(viewModel.password, 'secret');
    expect(viewModel.isSubmitting, isFalse);
    expect(viewModel.canSubmit, isTrue);
  });

  test('submit stays single-flight while the request is in flight', () async {
    final repository = FakeAuthRepository();
    final gate = Completer<void>();
    repository.loginGate = gate;
    final viewModel = AuthViewModel(repository);
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    final first = viewModel.submit();
    await pumpEventQueue();

    expect(viewModel.isSubmitting, isTrue);
    expect(viewModel.canSubmit, isFalse);

    final second = viewModel.submit();
    gate.complete();
    await first;
    await second;
    await pumpEventQueue();

    expect(repository.logins, hasLength(1));
    expect(viewModel.isSubmitting, isFalse);
  });

  test(
    'a rate limit with Retry-After blocks attempts until the wait ends',
    () async {
      final repository = FakeAuthRepository()
        ..nextFailure = const RateLimitedFailure(Duration(milliseconds: 40));
      final viewModel = AuthViewModel(repository);
      addTearDown(viewModel.dispose);

      viewModel.setEmail('tester@example.org');
      viewModel.setPassword('secret');
      await viewModel.submit();
      await pumpEventQueue();

      expect(
        viewModel.failure,
        const RateLimitedFailure(Duration(milliseconds: 40)),
      );
      expect(viewModel.isRateLimited, isTrue);
      expect(viewModel.canSubmit, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      await pumpEventQueue();

      expect(viewModel.failure, isNull);
      expect(viewModel.isRateLimited, isFalse);
      expect(viewModel.canSubmit, isTrue);
    },
  );

  test('a rate limit without Retry-After keeps attempts enabled', () async {
    final repository = FakeAuthRepository()
      ..nextFailure = const RateLimitedFailure(null);
    final viewModel = AuthViewModel(repository);
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    await viewModel.submit();
    await pumpEventQueue();

    expect(viewModel.failure, const RateLimitedFailure(null));
    expect(viewModel.isRateLimited, isFalse);
    expect(viewModel.canSubmit, isTrue);
  });

  test('debug output carries no typed credentials', () {
    final viewModel = AuthViewModel(FakeAuthRepository());
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('super-secret');

    // The generated ViewModel toString must never carry the credential or
    // the typed identifier; only non-sensitive state is printable.
    final text = viewModel.toString();
    expect(text, isNot(contains('super-secret')));
    expect(text, isNot(contains('tester@example.org')));
  });

  test('a zero-second wait does not block attempts', () async {
    final repository = FakeAuthRepository()
      ..nextFailure = const RateLimitedFailure(Duration.zero);
    final viewModel = AuthViewModel(repository);
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    await viewModel.submit();
    await pumpEventQueue();

    // Retry-After 0 means retry now: the failure shows, but the wait must
    // never latch the form shut.
    expect(viewModel.failure, const RateLimitedFailure(Duration.zero));
    expect(viewModel.isRateLimited, isFalse);
    expect(viewModel.canSubmit, isTrue);
  });

  test('submit is a no-op while a rate-limit wait is active', () async {
    final repository = FakeAuthRepository()
      ..nextFailure = const RateLimitedFailure(Duration(seconds: 30));
    final viewModel = AuthViewModel(repository);
    addTearDown(viewModel.dispose);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    await viewModel.submit();
    await pumpEventQueue();
    expect(repository.logins, hasLength(1));

    // Every entry point respects the wait, not only the disabled button.
    await viewModel.submit();
    await pumpEventQueue();

    expect(repository.logins, hasLength(1));
    expect(viewModel.failure, const RateLimitedFailure(Duration(seconds: 30)));
    expect(viewModel.canSubmit, isFalse);
  });

  test('dispose cancels the rate-limit timer', () async {
    final repository = FakeAuthRepository()
      ..nextFailure = const RateLimitedFailure(Duration(milliseconds: 30));
    final viewModel = AuthViewModel(repository);

    viewModel.setEmail('tester@example.org');
    viewModel.setPassword('secret');
    await viewModel.submit();
    await pumpEventQueue();
    expect(viewModel.failure, isNotNull);

    viewModel.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    // The user-visible guarantee: disposal freezes the state and the timer
    // callback can never mutate a disposed ViewModel. The cancel() itself
    // is resource hygiene; its effect is not observable through the API.
    expect(viewModel.failure, isA<RateLimitedFailure>());
  });
}
