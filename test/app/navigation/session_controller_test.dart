import 'dart:async';

import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';

AuthSession _session({
  required DateTime expiresAt,
  DateTime? refreshExpiresAt,
  DateTime? sessionExpiresAt,
  String? sessionId,
}) => AuthSession(
  user: AuthUser(
    id: 'user-fixture',
    name: 'Test User',
    email: 'tester@example.org',
    roles: const ['USER'],
  ),
  issuedAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
  expiresAt: expiresAt,
  refreshExpiresAt: refreshExpiresAt ?? expiresAt.add(const Duration(days: 7)),
  sessionExpiresAt: sessionExpiresAt ?? expiresAt.add(const Duration(days: 30)),
  sessionId: sessionId,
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

  testWidgets('requests one renewal when the expiry timer fires', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final start = DateTime.now().toUtc();
    final clock = tester.binding.clock;
    final initial = clock.now();
    final controller = SessionController(
      repository,
      now: () => start.add(clock.now().difference(initial)),
    );
    addTearDown(controller.dispose);
    repository.emit(
      _session(expiresAt: start.add(const Duration(seconds: 30))),
    );
    await tester.pump();
    expect(controller.isAuthenticated, isTrue);

    final renewing = <bool>[];
    controller.addListener(() => renewing.add(controller.isRenewing));
    await tester.pump(const Duration(seconds: 29));
    expect(repository.renewals, 0);
    expect(renewing, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(repository.renewals, 1);
    expect(repository.logouts, 0);
    expect(renewing, [true, false]);
    expect(controller.session, isNull);
    expect(repository.currentSession, isNull);
    expect(controller.isAuthenticated, isFalse);
  });

  test(
    'stays authenticated when the renewal publishes a replacement',
    () async {
      final repository = FakeAuthRepository();
      final controller = SessionController(repository);
      addTearDown(controller.dispose);

      final replacement = _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      );
      repository.renewalSession = replacement;
      repository.emit(
        _session(
          expiresAt: DateTime.now().toUtc().add(
            const Duration(milliseconds: 30),
          ),
        ),
      );
      await pumpEventQueue();

      // The expiry timer fires while the access is over but the session is
      // renewable: the controller stays authenticated throughout.
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(repository.renewals, 1);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.session, replacement);
    },
  );

  test('holds the expired session while the renewal is in flight', () async {
    final repository = FakeAuthRepository();
    final controller = SessionController(repository);
    addTearDown(controller.dispose);

    final gate = Completer<void>();
    repository.renewGate = gate;
    final replacement = _session(
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
    );
    repository.renewalSession = replacement;
    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(milliseconds: 30)),
      ),
    );
    await pumpEventQueue();

    // The access expired and the renewal is pending: the session is still
    // usable, so routing keeps the user signed in.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(repository.renewals, 1);
    expect(controller.isAuthenticated, isTrue);

    gate.complete();
    await pumpEventQueue();
    expect(controller.isAuthenticated, isTrue);
    expect(controller.session, replacement);
  });

  test('revalidate on foreground renews an expired access', () async {
    final repository = FakeAuthRepository();
    var offset = Duration.zero;
    final controller = SessionController(
      repository,
      now: () => DateTime.now().add(offset),
    );
    addTearDown(controller.dispose);

    repository.emit(
      _session(
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      ),
    );
    await pumpEventQueue();
    expect(controller.isAuthenticated, isTrue);

    // Timers were suspended while backgrounded: the foreground recheck
    // finds the access expired and asks for one renewal.
    offset = const Duration(hours: 1);
    controller.revalidate();
    await pumpEventQueue();

    expect(repository.renewals, 1);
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

    repository.logoutOutcome = LogoutOutcome.unconfirmed;
    final outcome = await controller.signOut();
    await pumpEventQueue();

    expect(outcome, LogoutOutcome.unconfirmed);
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
