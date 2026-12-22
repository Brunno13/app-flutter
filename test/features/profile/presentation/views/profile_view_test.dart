import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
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
    testWidgets('the edit card forwards the edit action', (tester) async {
      var edits = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(body: staticProfileView(onEditName: () => edits++)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();

      expect(edits, 1);
    });

    testWidgets('the photo badge forwards the change action', (tester) async {
      var changes = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: staticProfileView(onChangePhoto: () => changes++),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.pumpAndSettle();

      expect(changes, 1);
    });

    testWidgets('the badge and the card are inert while busy', (tester) async {
      var edits = 0;
      var changes = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: staticProfileView(
              isBusy: true,
              onEditName: () => edits++,
              onChangePhoto: () => changes++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();

      expect(edits, 0);
      expect(changes, 0);
    });

    testWidgets('the loading state renders progress guidance', (tester) async {
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: staticProfileView(noProfile: true, isLoading: true),
          ),
        ),
      );
      // The progress indicator animates forever; a single pump is enough to
      // build the state without pumping the infinite animation to death.
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading profile…'), findsOneWidget);
      expect(find.text('Test User'), findsNothing);
    });

    testWidgets('a failure shows guidance and retry only without profile', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: staticProfileView(
              noProfile: true,
              failure: const ServiceUnavailableFailure(),
              onRetry: () => retries++,
            ),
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
          home: Scaffold(
            body: staticProfileView(
              failure: const ConflictFailure(),
              onRetry: () => retries++,
            ),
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
