import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/static_edit_profile_view.dart';

void main() {
  testWidgets('renders the confirmed state and the edit actions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(localizedApp(home: staticEditProfileView()));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile Data'), findsOneWidget);
    expect(find.text('Profile Photo'), findsOneWidget);
    expect(find.text('Change Photo'), findsOneWidget);
    expect(find.text('Personal Data'), findsOneWidget);
    expect(find.text('Save Name'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Test User');
    expect(field.maxLength, ProfileRepository.maxNameLength);
    expect(find.byType(DsAvatar), findsOneWidget);
    final avatar = tester.widget<DsAvatar>(find.byType(DsAvatar));
    expect(avatar.size, DsAvatarSize.xxl);
    expect(tester.getSize(find.byType(DsAvatar)), const Size(96, 96));
    expect(
      find.text('Saves when chosen · JPG or PNG up to 2 MB'),
      findsOneWidget,
    );
    final photoCardFinder = find.ancestor(
      of: find.byType(DsAvatar),
      matching: find.byType(DsCard),
    );
    expect(tester.getTopLeft(photoCardFinder).dx, 16);
    expect(tester.getTopRight(photoCardFinder).dx, 374);
    expect(
      tester.getTopLeft(find.byType(DsSectionHeader).first).dy -
          tester.getBottomLeft(find.byType(DsAppBar)).dy,
      20,
    );
    final photoCard = tester.widget<DsCard>(photoCardFinder);
    expect(
      photoCard.padding,
      const EdgeInsets.symmetric(
        vertical: DsSpacing.s5,
        horizontal: DsSpacing.s4,
      ),
    );
    expect(find.text('TU'), findsOneWidget);
    expect(find.text('9/100'), findsNothing);
  });

  group('interactions', () {
    testWidgets('the Change Photo outline button forwards the photo action', (
      tester,
    ) async {
      var changes = 0;
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(onChangePhoto: () => changes++),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change Photo'));
      await tester.pumpAndSettle();

      expect(changes, 1);
    });

    testWidgets('save is disabled until the trimmed name changes', (
      tester,
    ) async {
      var saves = 0;
      final controller = TextEditingController(text: 'Test User');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(
            nameController: controller,
            onSaveChanges: () => saves++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Save Name'),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), '  Test User  ');
      await tester.pump();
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

      expect(saves, 1);
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
        'can scroll to save with the compact keyboard on ${platform.name}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 540);
          tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
          tester.platformDispatcher.textScaleFactorTestValue = 1.5;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          final controller = TextEditingController(text: 'Test User');
          addTearDown(controller.dispose);
          var saves = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark.copyWith(platform: platform),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: staticEditProfileView(
                nameController: controller,
                onSaveChanges: () => saves++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final name = find.byType(TextField);
          await tester.ensureVisible(name);
          await tester.enterText(name, 'Updated Test User');
          tester.view.viewInsets = const FakeViewPadding(bottom: 240);
          tester.view.padding = const FakeViewPadding(top: 24);
          await tester.pumpAndSettle();

          final save = find.widgetWithText(DsButton, 'Save Name');
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();

          expect(save.hitTestable(), findsOneWidget);
          expect(tester.getBottomLeft(save).dy, lessThanOrEqualTo(300));
          await tester.tap(save);
          expect(saves, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('the buttons are inert while busy and saving shows progress', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Renamed User');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(
            nameController: controller,
            isBusy: true,
            isSavingName: true,
          ),
        ),
      );
      await tester.pump();

      final save = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Saving…'),
      );
      expect(save.onPressed, isNull);
      final change = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Change Photo'),
      );
      expect(change.onPressed, isNull);
    });

    testWidgets('shows progress overlay while updating the photo', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(isBusy: true, isUpdatingPhoto: true),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsAtLeastNWidgets(1));
    });

    testWidgets('shows the saved confirmation message when enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(home: staticEditProfileView(showSavedConfirmation: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Name updated successfully.'), findsOneWidget);
    });

    testWidgets('reveals the character counter near the max length', (
      tester,
    ) async {
      final longName = 'A' * 85;
      final controller = TextEditingController(text: longName);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        localizedApp(home: staticEditProfileView(nameController: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('85/100'), findsOneWidget);
    });
  });

  group('layout and theme', () {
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
            child: staticEditProfileView(onChangePhoto: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Edit Profile Data'), findsOneWidget);
      expect(find.text('Change Photo'), findsOneWidget);
      expect(find.text('Personal Data'), findsOneWidget);
      expect(find.text('Save Name'), findsOneWidget);
    });
  });

  group('read states', () {
    testWidgets('the loading state renders progress guidance', (tester) async {
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(noProfile: true, isLoading: true),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading profile…'), findsOneWidget);
      expect(find.text('Save Name'), findsNothing);
    });

    testWidgets('a failed read shows guidance and retry only without profile', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(
            noProfile: true,
            failure: const ServiceUnavailableFailure(),
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Service unavailable'), findsOneWidget);
      expect(
        find.text(
          'The service is not responding right now. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(DsAlert),
          matching: find.text('Try again'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(retries, 1);

      // With a confirmed profile a non-service failure keeps guidance without
      // the retry action.
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(
            failure: const ConflictFailure(),
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Your profile was updated elsewhere. Review the latest data and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
      expect(retries, 1);

      // Service unavailable alert with a confirmed profile appears between
      // Profile Photo heading and the photo card, with Try again and X inside.
      var dismissed = 0;
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(
            failure: const ServiceUnavailableFailure(),
            canRetryAvatar: true,
            onRetry: () => retries++,
            onDismissFailure: () => dismissed++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Save Name'), findsOneWidget);
      final photoHeaderRect = tester.getRect(find.text('Profile Photo'));
      final alertRect = tester.getRect(find.byType(DsAlert));
      final photoCardRect = tester.getRect(
        find.ancestor(of: find.byType(DsAvatar), matching: find.byType(DsCard)),
      );
      expect(alertRect.top, greaterThan(photoHeaderRect.bottom));
      expect(alertRect.bottom, lessThan(photoCardRect.top));

      await tester.tap(
        find.descendant(
          of: find.byType(DsAlert),
          matching: find.text('Try again'),
        ),
      );
      await tester.pumpAndSettle();
      expect(retries, 2);

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(dismissed, 1);
    });

    testWidgets('a name validation error stays scoped to the field', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(failure: const InvalidNameFailure()),
        ),
      );
      await tester.pumpAndSettle();

      final input = tester.widget<DsTextInput>(find.byType(DsTextInput));
      expect(input.errorText, 'Enter a name with 1 to 100 characters.');
      expect(
        find.text('Enter a name with 1 to 100 characters.'),
        findsOneWidget,
      );
    });
  });

  group('describeProfileFailure', () {
    testWidgets('maps every failure onto the localized guidance', (
      tester,
    ) async {
      AppLocalizations? l10n;
      await tester.pumpWidget(
        localizedApp(
          home: Builder(
            builder: (context) {
              l10n = AppLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final localizations = l10n!;

      expect(describeProfileFailure(localizations, null), '');
      expect(
        describeProfileFailure(localizations, const InvalidNameFailure()),
        localizations.profileNameInvalid,
      );
      expect(
        describeProfileFailure(localizations, const InvalidImageFailure()),
        localizations.profileImageInvalid,
      );
      expect(
        describeProfileFailure(localizations, const ImageTooLargeFailure()),
        localizations.profileImageTooLarge,
      );
      expect(
        describeProfileFailure(localizations, const ConflictFailure()),
        localizations.profileConflict,
      );
      expect(
        describeProfileFailure(localizations, const UnauthorizedFailure()),
        localizations.profileSessionExpired,
      );
      expect(
        describeProfileFailure(
          localizations,
          const SessionRenewedRetryFailure(),
        ),
        localizations.profileSessionRenewedRetry,
      );
      expect(
        describeProfileFailure(localizations, const AccountMissingFailure()),
        localizations.profileAccountMissing,
      );
      expect(
        describeProfileFailure(
          localizations,
          const StorageUnavailableFailure(),
        ),
        localizations.profileStorageUnavailable,
      );
      expect(
        describeProfileFailure(
          localizations,
          const ServiceUnavailableFailure(),
        ),
        localizations.serviceUnavailableMessage,
      );
      expect(
        describeProfileFailure(localizations, const ConnectionFailedFailure()),
        localizations.serviceUnavailableMessage,
      );
      expect(
        describeProfileFailure(localizations, const TimedOutFailure()),
        localizations.serviceUnavailableMessage,
      );
      expect(
        describeProfileFailure(localizations, const CancelledFailure()),
        localizations.profileCancelled,
      );
      expect(
        describeProfileFailure(
          localizations,
          const UnexpectedResponseFailure(),
        ),
        localizations.profileUnexpected,
      );
      for (final message in [
        localizations.profileNameInvalid,
        localizations.profileImageInvalid,
        localizations.profileImageTooLarge,
        localizations.profileConflict,
        localizations.profileSessionExpired,
        localizations.profileSessionRenewedRetry,
        localizations.profileAccountMissing,
        localizations.profileStorageUnavailable,
        localizations.profileServiceUnavailable,
        localizations.profileConnectionFailed,
        localizations.profileTimedOut,
        localizations.profileCancelled,
        localizations.profileUnexpected,
      ]) {
        expect(message, isNotEmpty);
      }
    });
  });
}
