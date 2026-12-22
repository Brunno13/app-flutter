import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/static_edit_profile_view.dart';

void main() {
  testWidgets('renders the confirmed state and the edit actions', (
    tester,
  ) async {
    await tester.pumpWidget(localizedApp(home: staticEditProfileView()));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Update Profile'), findsOneWidget);
    expect(find.text('Change Photo'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Test User');
    expect(field.maxLength, ProfileRepository.maxNameLength);
    expect(find.byType(AppAvatar), findsOneWidget);
    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.text('9/100'), findsNothing);
  });

  group('interactions', () {
    testWidgets('the photo pill overlaps the avatar with a 48dp touch target', (
      tester,
    ) async {
      var changes = 0;
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(onChangePhoto: () => changes++),
        ),
      );
      await tester.pumpAndSettle();

      final avatarRect = tester.getRect(find.byType(CircleAvatar));
      final pillRect = tester.getRect(find.text('Change Photo'));
      expect(pillRect.center.dx, closeTo(avatarRect.center.dx, 2));
      expect(pillRect.top, lessThan(avatarRect.bottom));
      expect(pillRect.bottom, greaterThan(avatarRect.bottom));

      final inkWell = tester.getRect(
        find.ancestor(
          of: find.text('Change Photo'),
          matching: find.byType(InkWell),
        ),
      );
      expect(inkWell.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(inkWell.width, greaterThanOrEqualTo(kMinInteractiveDimension));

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
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save Changes'),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), '  Test User  ');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save Changes'),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), 'Renamed User');
      await tester.pump();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(saves, 1);
    });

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
      await tester.pumpAndSettle();

      final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Saving…'),
      );
      expect(save.onPressed, isNull);
      final change = tester.widget<InkWell>(
        find.ancestor(
          of: find.text('Change Photo'),
          matching: find.byType(InkWell),
        ),
      );
      expect(change.onTap, isNull);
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

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows the saved confirmation message when enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        localizedApp(home: staticEditProfileView(showSavedConfirmation: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profile updated.'), findsOneWidget);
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
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Change Photo'), findsOneWidget);
      expect(find.text('Update Profile'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
    });
  });

  group('read states', () {
    testWidgets('the loading state renders progress guidance', (tester) async {
      await tester.pumpWidget(
        localizedApp(home: staticEditProfileView(noProfile: true)),
      );
      // The progress indicator animates forever; a single pump is enough to
      // build the state without pumping the infinite animation to death.
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading profile…'), findsOneWidget);
      expect(find.text('Save Changes'), findsNothing);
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

      expect(
        find.text('The service is temporarily unavailable. Try again later.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(retries, 1);

      // With a confirmed profile the guidance stays but the retry leaves.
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

      // An avatar download failure with a confirmed profile keeps the form
      // visible and still offers a retry button.
      await tester.pumpWidget(
        localizedApp(
          home: staticEditProfileView(
            failure: const ServiceUnavailableFailure(),
            canRetryAvatar: true,
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Save Changes'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(retries, 2);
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

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(
        field.decoration?.errorText,
        'Enter a name with 1 to 100 characters.',
      );
      // The guidance appears exactly once: as the field error, never as a
      // second banner below the form.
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
        localizations.profileServiceUnavailable,
      );
      expect(
        describeProfileFailure(localizations, const ConnectionFailedFailure()),
        localizations.profileConnectionFailed,
      );
      expect(
        describeProfileFailure(localizations, const TimedOutFailure()),
        localizations.profileTimedOut,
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
