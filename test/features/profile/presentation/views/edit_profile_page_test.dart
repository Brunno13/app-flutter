import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_avatar_services.dart';
import '../../../../helpers/fake_profile_repository.dart';
import '../../../../helpers/localized_app.dart';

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

  ProfileViewModel buildViewModel() =>
      ProfileViewModel(repository, picker, converter, sink);

  Widget page({ProfileViewModel? viewModel}) => localizedApp(
    home: EditProfilePage(viewModel: viewModel ?? buildViewModel()),
  );

  testWidgets('seeds the name field and saves the confirmed write', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Test User');

    await tester.enterText(find.byType(TextField), '  Renamed User  ');
    await tester.pump();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(repository.updatedNames, ['Renamed User']);
    expect(sink.accepted, contains('Renamed User'));
    // The field shows the trimmed confirmed name and confirmation message.
    final saved = tester.widget<TextField>(find.byType(TextField));
    expect(saved.controller?.text, 'Renamed User');
    expect(find.text('Profile updated.'), findsOneWidget);

    // Editing again clears the confirmation message.
    await tester.enterText(find.byType(TextField), 'Another Name');
    await tester.pump();
    expect(find.text('Profile updated.'), findsNothing);
  });

  testWidgets('clears stale validation errors when reopening edit profile', (
    tester,
  ) async {
    final viewModel = buildViewModel();
    await tester.pumpWidget(page(viewModel: viewModel));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name with 1 to 100 characters.'), findsOneWidget);

    // Simulate popping and reopening the edit screen with the shared model.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(page(viewModel: viewModel));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name with 1 to 100 characters.'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Test User');
  });

  testWidgets('offers retry when only the avatar download fails', (
    tester,
  ) async {
    repository.profile = _profileWithPhoto();
    repository.downloadFailure = const ServiceUnavailableFailure();
    final viewModel = buildViewModel();
    await viewModel.load();
    expect(viewModel.avatarLoadFailed, isTrue);

    await tester.pumpWidget(page(viewModel: viewModel));
    await tester.pumpAndSettle();

    expect(
      find.text('The service is temporarily unavailable. Try again later.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);

    repository.downloadFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsNothing);
    expect(repository.fetches, 2);
  });

  testWidgets('keeps the draft when the server rejects the write', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    repository.nextFailure = const ServiceUnavailableFailure();
    await tester.enterText(find.byType(TextField), 'Renamed User');
    await tester.pump();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    // The failure guidance shows on this screen and the draft stays open.
    expect(
      find.text('The service is temporarily unavailable. Try again later.'),
      findsOneWidget,
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Renamed User');
    expect(repository.nameUpdates, 1);
  });

  testWidgets('scopes the name validation error to the field', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    // Local validation must not spend a request.
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(
      field.decoration?.errorText,
      'Enter a name with 1 to 100 characters.',
    );
    expect(find.text('Enter a name with 1 to 100 characters.'), findsOneWidget);
    expect(repository.nameUpdates, 0);

    // Typing again clears the validation error.
    await tester.enterText(find.byType(TextField), 'Valid Name');
    await tester.pump();
    expect(find.text('Enter a name with 1 to 100 characters.'), findsNothing);
  });

  testWidgets('refreshes the field text on a conflict', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    repository.nextFailure = const ConflictFailure();
    await tester.enterText(find.byType(TextField), 'Draft Name');
    await tester.pump();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Your profile was updated elsewhere. Review the latest data and try again.',
      ),
      findsOneWidget,
    );
    // The confirmed reload replaces the draft, like the previous dialog.
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Test User');
  });

  testWidgets('loads and seeds the field for a deep link', (tester) async {
    // A fresh view-model has no confirmed profile: the page triggers the
    // read and seeds the field when it settles.
    final viewModel = buildViewModel();
    expect(viewModel.profile, isNull);
    await tester.pumpWidget(page(viewModel: viewModel));
    await tester.pumpAndSettle();

    expect(repository.fetches, 1);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Test User');
  });

  group('photo sheet', () {
    testWidgets('offers camera and gallery; removal only with a photo', (
      tester,
    ) async {
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change Photo'));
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

      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change Photo'));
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

      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change Photo'));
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
