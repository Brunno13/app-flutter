import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';

void main() {
  for (final size in [const Size(448, 960), const Size(320, 540)]) {
    testWidgets('profile actions and account fit $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var signOuts = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: ProfileView(
              name: 'Test User',
              email: 'tester@example.org',
              themeMode: ThemeMode.light,
              onThemeChanged: (_) {},
              onSignOut: () => signOuts++,
            ),
          ),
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
}
