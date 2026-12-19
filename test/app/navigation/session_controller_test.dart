import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';

AuthSession _session({required DateTime expiresAt}) => AuthSession(
  user: AuthUser(
    id: 'user-fixture',
    name: 'Test User',
    email: 'tester@example.org',
    roles: const ['USER'],
  ),
  issuedAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
  expiresAt: expiresAt,
);

void main() {
  test('reports anonymous until the session arrives', () async {
    final repository = FakeAuthRepository();
    final controller = SessionController(repository);
    addTearDown(controller.dispose);

    expect(controller.session, isNull);
    expect(controller.isAuthenticated, isFalse);

    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      ),
    );
    await pumpEventQueue();

    expect(controller.session?.user.email, 'tester@example.org');
    expect(controller.isAuthenticated, isTrue);
  });

  test('notifies listeners when the expiry timer fires', () async {
    final repository = FakeAuthRepository();
    final controller = SessionController(repository);
    addTearDown(controller.dispose);

    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(milliseconds: 30)),
      ),
    );
    await pumpEventQueue();
    expect(controller.isAuthenticated, isTrue);

    var notifications = 0;
    controller.addListener(() => notifications++);
    await Future<void>.delayed(const Duration(milliseconds: 60));

    // The expiry timer fired exactly once and the controller now reports
    // anonymous; the repository keeps the session until the next login or
    // logout.
    expect(notifications, 1);
    expect(controller.session, isNotNull);
    expect(controller.isAuthenticated, isFalse);
  });

  test('signOut ends the session through the repository', () async {
    final repository = FakeAuthRepository();
    final controller = SessionController(repository);
    addTearDown(controller.dispose);

    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      ),
    );
    await pumpEventQueue();
    expect(controller.isAuthenticated, isTrue);

    await controller.signOut();
    await pumpEventQueue();

    expect(repository.logouts, 1);
    expect(controller.session, isNull);
    expect(controller.isAuthenticated, isFalse);
  });

  test('a replacement session restarts the expiry timer', () async {
    final repository = FakeAuthRepository();
    final controller = SessionController(repository);
    addTearDown(controller.dispose);

    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(milliseconds: 30)),
      ),
    );
    await pumpEventQueue();

    // A newer, longer session replaces the previous one before its timer
    // fires; the controller stays authenticated.
    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      ),
    );
    await pumpEventQueue();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(controller.isAuthenticated, isTrue);
  });

  test('dispose cancels the subscription and the expiry timer', () async {
    final repository = FakeAuthRepository();
    final controller = SessionController(repository);

    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(milliseconds: 30)),
      ),
    );
    await pumpEventQueue();
    controller.dispose();

    // A surviving timer would notify a disposed controller and fail the
    // test with the framework assertion.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    repository.emit(null);
    await pumpEventQueue();

    expect(controller.session, isNotNull);
  });
}
