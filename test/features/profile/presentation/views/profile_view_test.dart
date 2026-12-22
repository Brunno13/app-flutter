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
        'Offline Mode',
        'Save data on device',
        'LIGHT',
        'DARK',
        'AUTO',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.byType(CircleAvatar), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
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

    testWidgets('the placeholder shows while no photo is confirmed', (
      tester,
    ) async {
      // Decoding image bytes in a widget test requires the native codec,
      // which the fake-async test binding never delivers; the rendered
      // photo path is therefore covered at the view-model and converter
      // level, and this test pins the no-photo presentation.
      await tester.pumpWidget(
        localizedApp(home: Scaffold(body: staticProfileView())),
      );
      await tester.pumpAndSettle();

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isNull);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });
  });

  group('silent fallbacks', () {
    testWidgets('an unreadable profile renders blank without guidance', (
      tester,
    ) async {
      // The screen no longer owns failure guidance: an unreadable profile
      // falls back to the default avatar and blank name slots, with no
      // error message, retry action or progress indicator here.
      await tester.pumpWidget(
        localizedApp(home: Scaffold(body: staticProfileView(noProfile: true))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Test User'), findsNothing);
      expect(find.text('tester@example.org'), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      // The name and email slots render blank instead of guidance.
      expect(find.text(''), findsWidgets);
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isNull);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });
  });
}
