import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_avatar_services.dart';
import '../../../../helpers/fake_profile_repository.dart';
import '../../../../helpers/localized_app.dart';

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
  late FakeAvatarImagePicker picker;
  late FakeAvatarImageConverter converter;
  late RecordingDisplayNameSink sink;

  setUp(() {
    repository = FakeProfileRepository();
    picker = FakeAvatarImagePicker();
    converter = FakeAvatarImageConverter();
    sink = RecordingDisplayNameSink();
  });

  Widget page({
    required ProfileViewModel Function() create,
    ThemeMode themeMode = ThemeMode.light,
  }) => localizedApp(
    home: Scaffold(
      body: ProfilePage(
        createViewModel: create,
        themeMode: themeMode,
        onThemeChanged: (_) {},
        onSignOut: () {},
      ),
    ),
  );

  ProfileViewModel buildViewModel() =>
      ProfileViewModel(repository, picker, converter, sink);

  testWidgets('creates the view-model once and loads the profile', (
    tester,
  ) async {
    var creations = 0;
    await tester.pumpWidget(
      page(
        create: () {
          creations++;
          return buildViewModel();
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(creations, 1);
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('tester@example.org'), findsOneWidget);
  });

  testWidgets('disposes the view-model when the route leaves', (tester) async {
    final spy = _SpyProfileViewModel(repository, picker, converter, sink);
    await tester.pumpWidget(page(create: () => spy));
    await tester.pumpAndSettle();
    expect(spy.disposed, isFalse);

    await tester.pumpWidget(localizedApp(home: const SizedBox.shrink()));
    await tester.pumpAndSettle();

    expect(spy.disposed, isTrue);
  });

  group('name dialog', () {
    testWidgets('saves the confirmed write and closes', (tester) async {
      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();
      expect(find.text('Edit name'), findsOneWidget);
      expect(find.text('Name'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  Renamed User  ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.updatedNames, ['Renamed User']);
      expect(find.text('Edit name'), findsNothing);
      expect(find.text('Renamed User'), findsOneWidget);
      expect(sink.accepted, contains('Renamed User'));
    });

    testWidgets('stays open when the server rejects the write', (tester) async {
      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();

      // Arm the failure only after the profile has loaded, so the initial
      // fetch is not the call that consumes it and the name write is.
      repository.nextFailure = const InvalidNameFailure();

      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Renamed User');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Edit name'), findsOneWidget);
      // The field error is scoped to the dialog; the page behind also
      // surfaces the same failure as a banner, so an unscoped find would
      // match both.
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Enter a name with 1 to 100 characters.'),
        ),
        findsOneWidget,
      );
      // The confirmed name is untouched.
      expect(find.text('Test User'), findsOneWidget);

      // Cancel closes the dialog without spending another request.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Edit name'), findsNothing);
      expect(repository.nameUpdates, 1);

      // Reopening the dialog must not display the previous failure.
      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Enter a name with 1 to 100 characters.'),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('shows non-name failures inside the dialog', (tester) async {
      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();

      repository.nextFailure = const ServiceUnavailableFailure();
      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Renamed User');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(
            'The service is temporarily unavailable. Try again later.',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('refreshes the dialog text on a conflict', (tester) async {
      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();

      repository.nextFailure = const ConflictFailure();
      await tester.tap(find.text('Edit Profile Data'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Draft Name');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(
            'Your profile was updated elsewhere. Review the latest data and try again.',
          ),
        ),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, 'Test User');
    });
  });

  group('photo sheet', () {
    testWidgets('offers camera and gallery; removal only with a photo', (
      tester,
    ) async {
      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Take photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing);
    });

    testWidgets('a gallery selection is forwarded to the picker', (
      tester,
    ) async {
      // A cancelled selection is silent and never spends an upload, so this
      // pins the sheet-to-view-model wiring without rendering photo bytes
      // (the native codec never completes under the fake-async binding).
      picker.nextSelection = null;

      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(picker.pickedOrigins, [AvatarImageOrigin.gallery]);
      expect(repository.avatarUploads, 0);
      expect(find.text('Remove photo'), findsNothing); // sheet closed
    });

    testWidgets('removes the photo when a photo is confirmed', (tester) async {
      // The confirmed metadata drives the removal UI even when the bytes
      // download fails transiently, avoiding a native decode in fake-async.
      repository.profile = _profileWithPhoto();
      repository.downloadFailure = const ServiceUnavailableFailure();

      await tester.pumpWidget(page(create: buildViewModel));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Remove photo'), findsOneWidget);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();

      expect(repository.avatarDeletions, 1);
      expect(find.text('Remove photo'), findsNothing); // sheet closed
    });
  });
}

Profile _profileWithPhoto() => Profile(
  id: 'user-fixture',
  name: 'Test User',
  email: 'tester@example.org',
  avatar: AvatarMetadata(
    contentType: 'image/png',
    sizeBytes: 100,
    width: 64,
    height: 64,
    updatedAt: DateTime.utc(2026, 12, 21),
  ),
);
