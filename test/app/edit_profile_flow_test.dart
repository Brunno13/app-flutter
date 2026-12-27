import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_avatar_services.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_profile_repository.dart';

/// A view-model spy that records [dispose] calls.
class _SpyProfileViewModel extends ProfileViewModel {
  _SpyProfileViewModel(
    super.repository,
    super.picker,
    super.converter,
    super.sink,
  );

  bool disposed = false;

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

void main() {
  late FakeProfileRepository repository;

  setUp(() {
    repository = FakeProfileRepository();
  });

  Future<SessionController> pumpSignedInApp(
    WidgetTester tester, {
    required AccountDisplayName bridge,
    required ProfileViewModel Function() createProfileViewModel,
  }) async {
    final auth = FakeAuthRepository();
    final controller = SessionController(auth);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      App(
        themeViewModel: ThemeViewModel(),
        session: controller,
        createAuthViewModel: () => AuthViewModel(auth),
        createProfileViewModel: createProfileViewModel,
        accountDisplayName: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();
    expect(auth.logins, isNotEmpty);
    return controller;
  }

  ProfileViewModel buildViewModel(AccountDisplayName bridge) =>
      ProfileViewModel(
        repository,
        FakeAvatarImagePicker(),
        FakeAvatarImageConverter(),
        bridge,
      );

  testWidgets('a confirmed name edit syncs the profile and home screens', (
    tester,
  ) async {
    final bridge = AccountDisplayName();
    final session = await pumpSignedInApp(
      tester,
      bridge: bridge,
      createProfileViewModel: () => buildViewModel(bridge),
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Test User'), findsOneWidget);

    // The profile card opens the dedicated edit screen.
    await tester.tap(find.text('Edit Profile Data'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile Data'), findsOneWidget);
    expect(find.text('Personal Data'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Save Name'),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byType(TextField), 'Renamed User');
    await tester.pump();
    await tester.tap(find.text('Save Name'));
    await tester.pumpAndSettle();
    expect(repository.updatedNames, ['Renamed User']);
    expect(find.text('Name updated successfully.'), findsOneWidget);

    // The edit screen stays open until the back action...
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // ...and the shared view-model already carries the confirmed name.
    expect(find.text('Renamed User'), findsOneWidget);

    // The display-name bridge announced the write to the home screen.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Renamed User!'), findsOneWidget);

    // Signing out cancels the session expiry timer before the test ends.
    await session.signOut();
    await tester.pumpAndSettle();
  });

  testWidgets('the profile and edit screens share one view-model per session', (
    tester,
  ) async {
    final bridge = AccountDisplayName();
    var creations = 0;
    final session = await pumpSignedInApp(
      tester,
      bridge: bridge,
      createProfileViewModel: () {
        creations++;
        return buildViewModel(bridge);
      },
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(creations, 1);

    // Signing out cancels the session expiry timer before the test ends.
    await session.signOut();
    await tester.pumpAndSettle();
  });

  testWidgets('the shared view-model is released at the session boundary', (
    tester,
  ) async {
    final bridge = AccountDisplayName();
    final spy = _SpyProfileViewModel(
      repository,
      FakeAvatarImagePicker(),
      FakeAvatarImageConverter(),
      bridge,
    );
    await pumpSignedInApp(
      tester,
      bridge: bridge,
      createProfileViewModel: () => spy,
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(spy.disposed, isFalse);

    // Signing out crosses the account boundary: the composition root
    // releases the shared view-model together with the display bridge.
    await tester.ensureVisible(find.text('Sign Out'));
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('Sign Out')),
    );
    await tester.pumpAndSettle();
    expect(spy.disposed, isTrue);
  });
}
