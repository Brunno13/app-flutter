import 'dart:io';

import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../helpers/load_objectbox_library.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:objectbox/objectbox.dart';

void main() {
  test('keeps theme state isolated between environments', () async {
    final staging = GetIt.asNewInstance();
    final production = GetIt.asNewInstance();
    addTearDown(() => staging.reset());
    addTearDown(() => production.reset());
    await configureDependencies(staging, environment: AppEnvironment.staging);
    await configureDependencies(
      production,
      environment: AppEnvironment.production,
    );
    staging<ThemeViewModel>().setDarkMode(true);
    expect(production<ThemeViewModel>().themeMode, ThemeMode.light);
    expect(staging<ThemeViewModel>().themeMode, ThemeMode.dark);
  });

  for (final environment in AppEnvironment.values) {
    test(
      'registers $environment in an isolated dependency container',
      () async {
        final container = GetIt.asNewInstance();

        addTearDown(() => container.reset());

        expect(identical(container, GetIt.instance), isFalse);

        await configureDependencies(container, environment: environment);

        expect(container.isRegistered<ThemeViewModel>(), isTrue);

        final first = container<ThemeViewModel>();
        final second = container<ThemeViewModel>();

        expect(identical(first, second), isTrue);

        expect(container<AppEnvironment>(), environment);

        final config = container<AppConfig>();
        expect(config.environment, environment);
        expect(
          config.apiBaseUrl,
          AppConfig.fromDefines(environment).apiBaseUrl,
        );

        expect(
          container.isRegistered<HttpTransport>(),
          config.apiBaseUrl != null,
        );

        await container.allReady();
      },
    );
  }

  test(
    'registers the ObjectBox store lazily when a directory is provided',
    () async {
      final container = GetIt.asNewInstance();
      final directory = await Directory.systemTemp.createTemp(
        'di_objectbox_test',
      );
      addTearDown(() async {
        await container.reset();
        await directory.delete(recursive: true);
      });

      await configureDependencies(
        container,
        environment: AppEnvironment.production,
        objectBoxDirectory: directory.path,
      );

      expect(container.isRegistered<Store>(), isTrue);
      expect(container.checkLazySingletonInstanceExists<Store>(), isFalse);
      loadObjectBoxLibraryForTests();
      final first = container<NotesViewModel>();
      final second = container<NotesViewModel>();
      expect(first, isNot(same(second)));
      final store = container<Store>();
      expect(container<Store>(), same(store));
      expect(container<NotesRepository>(), same(container<NotesRepository>()));
      await first.addNote(title: 'saved', body: '');
      first.dispose();
      second.dispose();
      await container.reset();
      expect(store.isClosed(), isTrue);
      await configureDependencies(
        container,
        environment: AppEnvironment.production,
        objectBoxDirectory: directory.path,
      );
      expect(container<Store>(), isNot(same(store)));
      expect(
        (await container<NotesRepository>().watchNotes().first).single.title,
        'saved',
      );
    },
  );

  test(
    'registers the HTTP transport only when an endpoint is configured',
    () async {
      final withoutEndpoint = GetIt.asNewInstance();
      addTearDown(() => withoutEndpoint.reset());

      await configureDependencies(
        withoutEndpoint,
        environment: AppEnvironment.production,
        apiBaseUrl: '',
      );

      expect(withoutEndpoint.isRegistered<HttpTransport>(), isFalse);
      expect(withoutEndpoint.isRegistered<SecureStorage>(), isTrue);
      expect(withoutEndpoint.isRegistered<FlutterSecureStorage>(), isTrue);

      final storage = withoutEndpoint<SecureStorage>();
      expect(withoutEndpoint<SecureStorage>(), same(storage));

      final withEndpoint = GetIt.asNewInstance();
      addTearDown(() => withEndpoint.reset());

      await configureDependencies(
        withEndpoint,
        environment: AppEnvironment.production,
        apiBaseUrl: 'https://api.example.com',
      );

      expect(withEndpoint.isRegistered<HttpTransport>(), isTrue);
      final transport = withEndpoint<HttpTransport>();
      expect(withEndpoint<HttpTransport>(), same(transport));

      // Container disposal releases the transport through its dispose hook.
      await withEndpoint.reset();
      await expectLater(
        transport.send(HttpRequest(method: HttpMethod.get, path: '/probe')),
        throwsStateError,
      );
    },
  );

  test(
    'registers the auth adapter only when an endpoint is configured',
    () async {
      final withoutEndpoint = GetIt.asNewInstance();
      addTearDown(() => withoutEndpoint.reset());

      await configureDependencies(
        withoutEndpoint,
        environment: AppEnvironment.production,
        apiBaseUrl: '',
      );

      expect(withoutEndpoint.isRegistered<AuthRepository>(), isFalse);

      final withEndpoint = GetIt.asNewInstance();
      addTearDown(() => withEndpoint.reset());

      await configureDependencies(
        withEndpoint,
        environment: AppEnvironment.production,
        apiBaseUrl: 'https://api.example.com',
      );

      expect(withEndpoint.isRegistered<AuthRepository>(), isTrue);
      final repository = withEndpoint<AuthRepository>();
      expect(withEndpoint<AuthRepository>(), same(repository));
      expect(repository, isA<QuarkusAuthRepository>());

      // The sign-in ViewModel factory resolves the adapter through the
      // generated registration.
      final viewModel = withEndpoint<AuthViewModel>();
      expect(viewModel, isA<AuthViewModel>());
      viewModel.dispose();

      // Container disposal releases the adapter's session broadcast:
      // watchers observe the stream completing after the snapshot instead
      // of hanging on an open controller. (The teardown reset below is a
      // no-op afterwards; GetIt reset is idempotent.)
      await withEndpoint.reset();
      await expectLater(
        repository.watchSession().toList(),
        completion(<AuthSession?>[null]),
      );
    },
  );
}
