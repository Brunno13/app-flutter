import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/static_profile_view.dart';

void main() {
  for (final size in [const Size(448, 960), const Size(320, 540)]) {
    testWidgets('profile actions and account fit $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var signOuts = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(body: staticProfileView(onSignOut: () => signOuts++)),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Test User',
        'tester@example.org',
        'Edit Profile Data',
        'Security & Sessions',
        'App Theme',
        'Choose how the app looks',
        'Light',
        'Dark',
        'Auto',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Offline Mode'), findsNothing);
      expect(find.byType(DsAvatar), findsOneWidget);

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.byType(DsDialog), findsOneWidget);
      expect(find.text('Sign out?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(DsDialog),
          matching: find.text('Sign Out'),
        ),
      );
      await tester.pumpAndSettle();
      expect(signOuts, 1);
    });
  }

  group('interactions', () {
    testWidgets('the edit card opens the edit profile screen', (tester) async {
      var opens = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(body: staticProfileView(onEditProfile: () => opens++)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();

      expect(opens, 1);
    });

    testWidgets('cancelling the sign-out dialog keeps the session', (
      tester,
    ) async {
      var signOuts = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(body: staticProfileView(onSignOut: () => signOuts++)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(signOuts, 0);
      expect(find.byType(DsDialog), findsNothing);
    });

    testWidgets('the initials placeholder shows while no photo is confirmed', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(home: Scaffold(body: staticProfileView())),
      );
      await tester.pumpAndSettle();

      final avatar = tester.widget<DsAvatar>(find.byType(DsAvatar));
      expect(avatar.imageBytes, isNull);
      expect(find.text('TU'), findsOneWidget);
    });
  });

  group('silent fallbacks', () {
    testWidgets('an unreadable profile renders blank without guidance', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(home: Scaffold(body: staticProfileView(noProfile: true))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Test User'), findsNothing);
      expect(find.text('tester@example.org'), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(''), findsWidgets);
      final avatar = tester.widget<DsAvatar>(find.byType(DsAvatar));
      expect(avatar.imageBytes, isNull);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
    });

    testWidgets('shows structural DsSkeleton while initial profile loads', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: ProfileView(
              profile: null,
              avatarBytes: null,
              avatarRevision: 0,
              isLoading: true,
              themeMode: ThemeMode.system,
              onThemeChanged: (_) {},
              onSignOut: () {},
              onEditProfile: () {},
              onSecurity: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(DsSkeleton), findsWidgets);
      expect(find.byType(DsAvatar), findsNothing);
    });
  });
}
