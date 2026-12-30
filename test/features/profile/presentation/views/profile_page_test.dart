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

  Widget page({required ProfileViewModel viewModel}) => localizedApp(
    home: Scaffold(
      body: ProfilePage(
        viewModel: viewModel,
        themeMode: ThemeMode.light,
        onThemeChanged: (_) {},
        onSignOut: () {},
        onEditProfile: () {},
        onSecurity: () {},
      ),
    ),
  );

  ProfileViewModel buildViewModel() =>
      ProfileViewModel(repository, picker, converter, sink);

  testWidgets('loads the profile through the shared view-model', (
    tester,
  ) async {
    await tester.pumpWidget(page(viewModel: buildViewModel()));
    await tester.pumpAndSettle();

    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('tester@example.org'), findsOneWidget);
    expect(repository.fetches, 1);
  });

  testWidgets('the edit card forwards the navigation action', (tester) async {
    var opens = 0;
    await tester.pumpWidget(
      localizedApp(
        home: Scaffold(
          body: ProfilePage(
            viewModel: buildViewModel(),
            themeMode: ThemeMode.light,
            onThemeChanged: (_) {},
            onSignOut: () {},
            onEditProfile: () => opens++,
            onSecurity: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profile Data'));
    await tester.pumpAndSettle();

    expect(opens, 1);
  });

  testWidgets('the sync card forwards the navigation action and badge', (
    tester,
  ) async {
    var opens = 0;
    await tester.pumpWidget(
      localizedApp(
        home: Scaffold(
          body: ProfilePage(
            viewModel: buildViewModel(),
            themeMode: ThemeMode.light,
            onThemeChanged: (_) {},
            onSignOut: () {},
            onEditProfile: () {},
            onSecurity: () {},
            onSync: () => opens++,
            pendingSyncModulesCount: 2,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 pending'), findsOneWidget);
    await tester.tap(find.text('Sync'));
    await tester.pumpAndSettle();

    expect(opens, 1);
  });

  testWidgets('the security card forwards the navigation action', (
    tester,
  ) async {
    var opens = 0;
    await tester.pumpWidget(
      localizedApp(
        home: Scaffold(
          body: ProfilePage(
            viewModel: buildViewModel(),
            themeMode: ThemeMode.light,
            onThemeChanged: (_) {},
            onSignOut: () {},
            onEditProfile: () {},
            onSecurity: () => opens++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Security & Sessions'));
    await tester.pumpAndSettle();

    expect(opens, 1);
  });

  testWidgets('a failed read stays silent on the profile screen', (
    tester,
  ) async {
    repository.nextFailure = const ServiceUnavailableFailure();
    await tester.pumpWidget(page(viewModel: buildViewModel()));
    await tester.pumpAndSettle();

    // Every guidance lives on the edit profile screen; the profile screen
    // falls back silently with the default avatar and blank name.
    expect(find.text('Test User'), findsNothing);
    expect(find.text('Service unavailable'), findsNothing);
    expect(
      find.text(
        'The service is not responding right now. Check your connection and try again.',
      ),
      findsNothing,
    );
    expect(find.text('Try again'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
  });

  testWidgets('loads a newly injected view-model on update', (tester) async {
    final first = buildViewModel();
    await tester.pumpWidget(page(viewModel: first));
    await tester.pumpAndSettle();
    expect(repository.fetches, 1);

    final second = buildViewModel();
    await tester.pumpWidget(page(viewModel: second));
    await tester.pumpAndSettle();
    expect(repository.fetches, 2);
  });

  test(
    'confirmExternalSync unlocks editing and clears offline failure',
    () async {
      repository.nextFailure = const ConnectionFailedFailure();
      final model = buildViewModel();
      addTearDown(model.dispose);

      await model.load();
      expect(model.isServerConfirmed, isFalse);
      expect(model.failure, isA<ConnectionFailedFailure>());

      // Simulate AppConfigSyncModule refreshing ProfileRepository externally.
      repository.nextFailure = null;
      await repository.fetchProfile();
      model.confirmExternalSync();

      expect(model.isServerConfirmed, isTrue);
      expect(model.failure, isNull);
      expect(model.avatarLoadFailed, isFalse);
      expect(model.displayName, 'Test User');
    },
  );
}
