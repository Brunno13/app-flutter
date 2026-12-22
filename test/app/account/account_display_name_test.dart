import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_avatar_services.dart';
import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_profile_repository.dart';

/// Moves the controller clock so an access expiry can be triggered.
class TestClock {
  Duration offset = Duration.zero;
}

void main() {
  group('AccountDisplayName', () {
    test('starts empty and notifies listeners only on change', () {
      final bridge = AccountDisplayName();
      var notifications = 0;
      bridge.addListener(() => notifications++);

      expect(bridge.name, isNull);
      bridge.syncFrom('Test User');
      expect(bridge.name, 'Test User');
      expect(notifications, 1);

      // The same value never re-notifies.
      bridge.syncFrom('Test User');
      expect(notifications, 1);

      // A session boundary clears the name.
      bridge.syncFrom(null);
      expect(bridge.name, isNull);
      expect(notifications, 2);
    });

    test('accept implements the announcement port', () {
      final bridge = AccountDisplayName();
      bridge.accept('Confirmed Name');
      expect(bridge.name, 'Confirmed Name');
    });
  });

  group('home/profile name bridge', () {
    Future<({FakeAuthRepository auth, SessionController controller})>
    pumpSignedInApp(
      WidgetTester tester, {
      required AccountDisplayName bridge,
      required TestClock clock,
    }) async {
      final auth = FakeAuthRepository();
      final controller = SessionController(
        auth,
        now: () => DateTime.now().add(clock.offset),
      );
      addTearDown(controller.dispose);
      final profileRepository = FakeProfileRepository();
      await tester.pumpWidget(
        App(
          themeViewModel: ThemeViewModel(),
          session: controller,
          createAuthViewModel: () => AuthViewModel(auth),
          createProfileViewModel: () => ProfileViewModel(
            profileRepository,
            FakeAvatarImagePicker(),
            FakeAvatarImageConverter(),
            bridge,
          ),
          accountDisplayName: bridge,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'tester@example.org',
      );
      await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();
      expect(auth.logins, isNotEmpty);
      return (auth: auth, controller: controller);
    }

    /// Confirms a new display name through the edit profile screen.
    Future<void> confirmName(WidgetTester tester, String name) async {
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), name);
      await tester.pump();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      // The confirmed write is visible on the edit screen itself.
      expect(find.text(name), findsOneWidget);
      // The edit screen stays open until the back action.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the session name until the profile confirms a new one', (
      tester,
    ) async {
      final bridge = AccountDisplayName();
      final clock = TestClock();
      final session = await pumpSignedInApp(
        tester,
        bridge: bridge,
        clock: clock,
      );

      // The session seeds the bridge with the account user name.
      expect(bridge.name, 'Test User');
      expect(find.text('Welcome, Test User!'), findsOneWidget);

      await confirmName(tester, 'Confirmed Name');

      // The home screen shows the confirmed name, not the session one.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome, Confirmed Name!'), findsOneWidget);
      expect(find.text('Welcome, Test User!'), findsNothing);

      // Signing out clears the session and cancels the expiry timer.
      await session.controller.signOut();
      await tester.pumpAndSettle();
    });

    testWidgets('a same-user renewal never overwrites the confirmed name', (
      tester,
    ) async {
      final bridge = AccountDisplayName();
      final clock = TestClock();
      final session = await pumpSignedInApp(
        tester,
        bridge: bridge,
        clock: clock,
      );
      expect(bridge.name, 'Test User');

      await confirmName(tester, 'Confirmed Name');
      expect(bridge.name, 'Confirmed Name');

      // Expire the access token and renew the same account. The renewed
      // session must stay active at the shifted clock, or the controller
      // would keep renewing in a loop.
      clock.offset = const Duration(minutes: 16);
      final original = session.auth.currentSession!;
      session.auth.renewalSession = AuthSession(
        user: original.user,
        issuedAt: original.issuedAt,
        expiresAt: original.expiresAt.add(clock.offset),
        sessionExpiresAt: original.sessionExpiresAt,
        refreshExpiresAt: original.refreshExpiresAt,
      );
      session.controller.revalidate();
      await tester.pumpAndSettle();
      expect(session.auth.renewals, 1);

      // The boundary seeding only fires on account changes, so the
      // confirmed name survives the renewal.
      expect(bridge.name, 'Confirmed Name');
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome, Confirmed Name!'), findsOneWidget);

      await session.controller.signOut();
      await tester.pumpAndSettle();
    });
  });
}
