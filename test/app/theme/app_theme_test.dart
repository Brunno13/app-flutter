import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_avatar_services.dart';
import '../../helpers/fake_auth_repository.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('$platform compact navigation, system brightness and logout', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final view = tester.view;
      view.devicePixelRatio = 1;
      view.physicalSize = const Size(390, 844);
      view.padding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(view.reset);
      final dispatcher = tester.platformDispatcher;
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      final repo = FakeAuthRepository()
        ..logoutOutcome = LogoutOutcome.unconfirmed;
      final session = SessionController(repo);
      addTearDown(session.dispose);
      final model = ThemeViewModel();
      await tester.pumpWidget(
        App(
          themeViewModel: model,
          session: session,
          createAuthViewModel: () => AuthViewModel(repo),
          createProfileViewModel: createFakeProfileViewModel,
        ),
      );
      await tester.pumpAndSettle();
      Brightness brightness(Type type) =>
          Theme.of(tester.element(find.byType(type))).brightness;
      expect(brightness(LoginView), Brightness.light);
      await repo.login(email: 'tester@example.org', password: 'fixture');
      await tester.pumpAndSettle();
      final bar = find.byType(DsBottomNavigation);
      expect(tester.getSize(bar).height, greaterThanOrEqualTo(60));
      expect(tester.getCenter(find.text('Home')).dx, 65.0);
      expect(tester.getCenter(find.text('Menu')).dx, 195.0);
      expect(tester.getCenter(find.text('Profile')).dx, 325.0);
      expect(
        tester.getBottomLeft(find.text('Profile')).dy,
        lessThanOrEqualTo(828),
      );
      Future<void> tap(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('Profile');
      expect(tester.widget<DsBottomNavigation>(bar).selectedIndex, 2);
      expect(brightness(ProfileView), Brightness.light);
      expect(
        tester.getBottomLeft(find.text('Sign Out')).dy,
        lessThan(tester.getTopLeft(bar).dy),
      );
      await tap('Dark');
      dispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(brightness(ProfileView), Brightness.dark);
      expect(
        tester.widget<ProfileView>(find.byType(ProfileView)).themeMode,
        ThemeMode.dark,
      );
      await tap('Auto');
      expect(brightness(ProfileView), Brightness.light);
      expect(
        tester.widget<ProfileView>(find.byType(ProfileView)).themeMode,
        ThemeMode.system,
      );
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(brightness(ProfileView), Brightness.dark);
      await tap('Home');
      expect(tester.widget<DsBottomNavigation>(bar).selectedIndex, 0);
      await tap('Profile');
      expect(model.themeMode, ThemeMode.system);
      expect(
        tester.widget<ProfileView>(find.byType(ProfileView)).themeMode,
        ThemeMode.system,
      );
      await tap('Light');
      expect(brightness(ProfileView), Brightness.light);
      expect(
        tester.widget<ProfileView>(find.byType(ProfileView)).themeMode,
        ThemeMode.light,
      );
      view.physicalSize = const Size(320, 568);
      dispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await tap('Dark');
      expect(brightness(ProfileView), Brightness.dark);
      await tap('Sign Out');
      final confirmButton = find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Sign Out'),
      );
      await tester.ensureVisible(confirmButton);
      await tester.pumpAndSettle();
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();
      expect(brightness(LoginView), Brightness.light);
      expect(model.themeMode, ThemeMode.light);
      expect(bar, findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
