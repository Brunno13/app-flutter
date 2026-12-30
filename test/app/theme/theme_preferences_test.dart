import 'dart:io';

import 'package:app_flutter/app/bootstrap/bootstrap.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/theme/data/objectbox_theme_preferences.dart';
import 'package:app_flutter/app/theme/domain/theme_preferences.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/auth_api.dart';
import '../../helpers/load_objectbox_library.dart';
import '../../helpers/memory_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  loadObjectBoxLibraryForTests();
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('theme_test_');
    addTearDown(() => directory.delete(recursive: true));
  });
  test('isolates deployments and replaces the previous account', () {
    final store = Store(getObjectBoxModel(), directory: directory.path);
    addTearDown(store.close);
    ThemePreferences prefs(String env, String path) =>
        ObjectBoxThemePreferences(
          () => store,
          environment: env,
          baseUrl: Uri.parse('https://example.org/$path'),
        );
    final first = prefs('staging', 'api');
    final second = prefs('production', 'api');
    final third = prefs('staging', 'other');
    first.write('a', ThemeChoice.dark);
    expect(prefs('staging', 'api/').read('a'), ThemeChoice.dark);
    expect(first.read('b'), isNull);
    expect(second.read('a'), isNull);
    expect(third.read('a'), isNull);
    second.write('a', ThemeChoice.light);
    third.write('a', ThemeChoice.auto);
    final model = ThemeViewModel(first)..bindAccount('a', restored: true);
    expect(model.themeMode, ThemeMode.dark);
    model.bindAccount('b');
    expect(model.themeMode, ThemeMode.light);
    model.setMode(ThemeMode.system);
    model.bindAccount('b');
    expect(model.themeMode, ThemeMode.system);
    expect(first.read('a'), isNull);
    expect(first.read('b'), ThemeChoice.auto);
    first.clear();
    expect(first.read('b'), isNull);
    expect(second.read('a'), ThemeChoice.light);
    expect(third.read('a'), ThemeChoice.auto);
  });
  test('preference I/O failures do not block sign-in or a live change', () {
    final prefs = ObjectBoxThemePreferences(
      () => throw StateError('closed'),
      environment: 'test',
      baseUrl: Uri.parse('https://example.org'),
    );
    final model = ThemeViewModel(prefs)..bindAccount('a', restored: true);
    expect(model.themeMode, ThemeMode.light);
    expect(model.setMode(ThemeMode.dark), isFalse);
    expect(model.themeMode, ThemeMode.dark);
    model.bindAccount(null);
    expect(model.themeMode, ThemeMode.light);
  });
  for (final mode in ThemeMode.values) {
    test(
      'restores $mode after confirmation and clears it on offline logout',
      () async {
        final previousOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() => HttpOverrides.global = previousOverrides);
        final api = await FakeAuthApi.start();
        addTearDown(api.stop);
        final storage = MemorySecureStorage();
        final c = GetIt.asNewInstance();
        addTearDown(() => c.reset());
        Future<void> open() => configureDependencies(
          c,
          environment: AppEnvironment.staging,
          apiBaseUrl: api.origin,
          objectBoxDirectory: directory.path,
          secureStorage: storage,
        );
        final prefs = ObjectBoxThemePreferences(
          () => c<Store>(),
          environment: 'staging',
          baseUrl: Uri.parse(api.origin),
        );
        Future<void> login() => c<AuthRepository>().login(
          email: 'tester@example.org',
          password: 'fixture',
        );
        await open();
        prefs.write(userIdFixture, ThemeChoice.dark);
        await login();
        expect(prefs.read(userIdFixture), isNull);
        final model = c<ThemeViewModel>()..bindAccount(userIdFixture);
        expect(model.setMode(mode), isTrue);
        final saved = prefs.read(userIdFixture);
        const expected = {
          ThemeMode.system: ThemeChoice.auto,
          ThemeMode.dark: ThemeChoice.dark,
          ThemeMode.light: ThemeChoice.light,
        };
        expect(saved, expected[mode]!);
        await c<NotesRepository>().addNote(title: 'Keep', body: 'Local');
        await c.reset();
        await open();
        final confirmation = api.sessionFallback;
        api.sessionFallback = const ScriptedResponse(503);
        final pending = await prepareApp(c);
        // Offline-first startup hydrates the account theme immediately from
        // ObjectBox while the server is unavailable.
        expect(pending.themeViewModel.themeMode, mode);
        expect(prefs.read(userIdFixture), saved);
        pending.session!.dispose();
        await c.reset();
        await open();
        api.sessionFallback = confirmation;
        final restored = await prepareApp(c);
        expect(c<AuthRepository>().currentSession, isNotNull);
        expect(restored.themeViewModel.themeMode, mode);
        api.logoutResponse = const ScriptedResponse(503);
        final outcome = await restored.session!.signOut();
        restored.session!.dispose();
        expect(outcome.remote, Revocation.unconfirmed);
        expect(prefs.read(userIdFixture), isNull);
        await c.reset();
        await open();
        expect(prefs.read(userIdFixture), isNull);
        final anonymous = await prepareApp(c);
        expect(anonymous.themeViewModel.themeMode, ThemeMode.light);
        anonymous.session!.dispose();
        await login();
        expect(
          (await c<NotesRepository>().watchNotes().first).single.title,
          'Keep',
        );
      },
    );
  }
}
