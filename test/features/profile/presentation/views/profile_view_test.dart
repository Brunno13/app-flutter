import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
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
        'Sync',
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
      final avatarFinder = find.byType(DsAvatar);
      expect(avatarFinder, findsOneWidget);
      expect(tester.widget<DsAvatar>(avatarFinder).size, DsAvatarSize.xxl);
      expect(tester.getSize(avatarFinder), const Size(96, 96));

      final themeCard = find.ancestor(
        of: find.text('App Theme'),
        matching: find.byType(DsCard),
      );
      final signOutButton = find.widgetWithText(DsButton, 'Sign Out');
      expect(
        tester.getTopLeft(signOutButton).dy -
            tester.getBottomLeft(themeCard).dy,
        closeTo(DsSpacing.s5 + DsSpacing.s2, 0.01),
      );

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

    testWidgets('the security row stays below sync and forwards tap', (
      tester,
    ) async {
      var syncOpens = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(body: staticProfileView(onSync: () => syncOpens++)),
        ),
      );
      await tester.pumpAndSettle();

      final editTop = tester.getTopLeft(find.text('Edit Profile Data')).dy;
      final syncTop = tester.getTopLeft(find.text('Sync')).dy;
      final securityTop = tester
          .getTopLeft(find.text('Security & Sessions'))
          .dy;
      expect(editTop, lessThan(syncTop));
      expect(syncTop, lessThan(securityTop));

      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();
      expect(syncOpens, 1);
    });

    testWidgets('sync badge hides at 0, uses singular at 1 and plural at 2+', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('pt'),
          home: Scaffold(body: staticProfileView(pendingSyncModulesCount: 0)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DsBadge), findsNothing);

      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('pt'),
          home: Scaffold(body: staticProfileView(pendingSyncModulesCount: 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 pendente'), findsOneWidget);
      expect(find.byType(DsBadge), findsOneWidget);

      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('pt'),
          home: Scaffold(body: staticProfileView(pendingSyncModulesCount: 2)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 pendentes'), findsOneWidget);
    });

    testWidgets('sign-out dialog warns when pending sync changes exist', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('pt'),
          home: Scaffold(body: staticProfileView(pendingSyncModulesCount: 0)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sair'));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Você precisará entrar novamente com seu e-mail e senha para acessar sua conta.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('pt'),
          home: Scaffold(body: staticProfileView(pendingSyncModulesCount: 2)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sair'));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Existem alterações salvas apenas neste dispositivo que ainda não foram sincronizadas. Se você sair agora, esses dados poderão ser perdidos.',
        ),
        findsOneWidget,
      );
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
      expect(find.bySemanticsLabel('Loading profile…'), findsOneWidget);

      final skeletons = tester
          .widgetList<DsSkeleton>(find.byType(DsSkeleton))
          .toList();
      final avatarSkeleton = skeletons.first;
      expect(avatarSkeleton.variant, DsSkeletonVariant.rect);
      expect(avatarSkeleton.width, DsSizes.avatarXxl);
      expect(avatarSkeleton.height, DsSizes.avatarXxl);
      expect(
        skeletons.where((s) => s.variant == DsSkeletonVariant.row).length,
        3,
      );
      expect(find.byType(DsDivider), findsNWidgets(2));
      expect(
        skeletons.where((s) => s.variant == DsSkeletonVariant.card).length,
        1,
      );
      final buttonSkeleton = skeletons.last;
      expect(buttonSkeleton.variant, DsSkeletonVariant.rect);
      expect(buttonSkeleton.height, DsSizes.controlMd);
    });
  });

  group('layout and theme', () {
    testWidgets('uses a 16dp screen margin and the shared navigation rows', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        localizedApp(home: Scaffold(body: staticProfileView())),
      );

      final card = find.byType(DsCard).first;
      expect(tester.getTopLeft(card).dx, 16);
      expect(tester.getTopRight(card).dx, 374);
      expect(tester.getTopLeft(find.byType(DsAvatar)).dy, 28);
      final row = find.widgetWithText(DsListItem, 'Edit Profile Data');
      expect(
        tester
            .getSize(
              find.descendant(
                of: row,
                matching: find.byIcon(Icons.chevron_right_rounded),
              ),
            )
            .width,
        DsSizes.iconXs,
      );
    });

    testWidgets('fits compact screen, large text and dark theme', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 540),
              textScaler: TextScaler.linear(1.5),
            ),
            child: Scaffold(body: staticProfileView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(DsAvatar), findsOneWidget);
      expect(find.text('Test User'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);
    });

    testWidgets('loading skeleton fits compact screen and dark theme', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ProfileView(
              profile: null,
              avatarBytes: null,
              avatarRevision: 0,
              isLoading: true,
              themeMode: ThemeMode.dark,
              onThemeChanged: (_) {},
              onSignOut: () {},
              onEditProfile: () {},
              onSecurity: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(DsSkeleton), findsWidgets);
      expect(find.bySemanticsLabel('Loading profile…'), findsOneWidget);
    });
  });
}
