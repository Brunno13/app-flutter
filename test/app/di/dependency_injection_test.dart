import 'dart:io';

import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_cache.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/features/profile/data/repositories/quarkus_profile_repository.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/security/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../helpers/load_objectbox_library.dart';
import '../../helpers/loopback_server.dart';
import '../../helpers/memory_secure_storage.dart';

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
    staging<ThemeViewModel>().setMode(ThemeMode.dark);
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
        apiBaseUrl: '',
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
        apiBaseUrl: '',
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

  test(
    'registers the profile services only when an endpoint is configured',
    () async {
      final withoutEndpoint = GetIt.asNewInstance();
      addTearDown(() => withoutEndpoint.reset());

      await configureDependencies(
        withoutEndpoint,
        environment: AppEnvironment.production,
        apiBaseUrl: '',
      );

      // The display-name bridge is composition state, not a network
      // dependency: it exists with or without an endpoint.
      expect(withoutEndpoint.isRegistered<AccountDisplayName>(), isTrue);
      expect(
        identical(
          withoutEndpoint<AccountDisplayName>(),
          withoutEndpoint<ProfileDisplayNameSink>(),
        ),
        isTrue,
      );
      expect(withoutEndpoint.isRegistered<ProfileRepository>(), isFalse);
      expect(withoutEndpoint.isRegistered<AvatarImagePicker>(), isFalse);
      expect(withoutEndpoint.isRegistered<AvatarImageConverter>(), isFalse);

      final withEndpoint = GetIt.asNewInstance();
      addTearDown(() => withEndpoint.reset());

      await configureDependencies(
        withEndpoint,
        environment: AppEnvironment.production,
        apiBaseUrl: 'https://api.example.com',
      );

      expect(withEndpoint.isRegistered<ProfileRepository>(), isTrue);
      final repository = withEndpoint<ProfileRepository>();
      expect(withEndpoint<ProfileRepository>(), same(repository));
      expect(repository, isA<QuarkusProfileRepository>());
      expect(withEndpoint.isRegistered<AvatarImagePicker>(), isTrue);
      expect(withEndpoint.isRegistered<AvatarImageConverter>(), isTrue);

      // The profile view-model factory resolves the whole slice.
      final viewModel = withEndpoint<ProfileViewModel>();
      expect(viewModel, isA<ProfileViewModel>());
      viewModel.dispose();
    },
  );

  test('isolates notes across sessions, endpoints and offline use', () async {
    loadObjectBoxLibraryForTests();
    final directory = await Directory.systemTemp.createTemp('notes_scope');
    final container = GetIt.asNewInstance();
    addTearDown(() async {
      await container.reset();
      await directory.delete(recursive: true);
    });
    var id = 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55';
    // A 40-character opaque value for the refresh token contract.
    final opaqueValue = List.filled(40, 'r').join();
    var count = 0;
    final absolute = DateTime.now()
        .toUtc()
        .add(const Duration(days: 30))
        .toIso8601String();
    final server = await LoopbackServer.start(
      handler: (request) async {
        if (request.uri.path.endsWith('/auth/session')) {
          request.response.write('''{
           "user":{"id":"$id","email":"tester@example.org","name":"Test","roles":["USER"]},
           "sessionId":"22222222-2222-4222-8222-22222222222$count","expiresAt":"$absolute"
          }''');
          await request.response.close();
          return;
        }
        if (request.uri.path.endsWith('/auth/login')) count++;
        final now = DateTime.now().toUtc();
        request.response.write('''{
        "accessToken":"fixture","tokenType":"Bearer","expiresIn":900,
        "refreshToken": "$opaqueValue",
        "refreshTokenExpiresAt":"${now.add(const Duration(days: 7)).toIso8601String()}",
        "sessionExpiresAt":"$absolute",
        "user":{"id":"$id","email":"tester@example.org","name":"Test","roles":["USER"]}
      }''');
        await request.response.close();
      },
    );
    addTearDown(server.stop);
    // The persisted session record needs the secure storage port; host
    // tests never reach the platform plugin channels.
    final storage = MemorySecureStorage();

    Future<void> open(String url) async {
      await container.reset();
      await configureDependencies(
        container,
        environment: AppEnvironment.staging,
        objectBoxDirectory: directory.path,
        apiBaseUrl: url,
        secureStorage: storage,
      );
    }

    Future<NotesRepository> signIn() async {
      await container<AuthRepository>().login(
        email: 'tester@example.org',
        password: 'fixture',
      );
      return container<NotesRepository>();
    }

    // The same scope the composition wired into the auth adapter: the
    // staging environment and the endpoint passed to open().
    LoginProfileCache profileCache(String url) => LoginProfileCache(
      container<Store>(),
      environment: AppEnvironment.staging.name,
      baseUrl: Uri.parse(url),
    );

    await open('');
    final offline = await container<NotesRepository>().addNote(
      title: 'offline',
      body: '',
    );
    await open(server.origin);
    expect(() => container<NotesRepository>(), throwsA(NotesFailure.storage));
    final a = await signIn();
    // A confirmed login caches the display data of the account.
    expect(profileCache(server.origin).load(id)!.userId, id);
    expect(await a.watchNotes().first, isEmpty);
    final note = await a.addNote(title: 'A', body: '');
    await a.updateNote(note.copyWith(title: 'edited'));
    await container<AuthRepository>().logout();
    // The sign-out erases the cached display data.
    expect(profileCache(server.origin).load(id), isNull);
    await expectLater(a.watchNotes().first, throwsA(NotesFailure.storage));
    await expectLater(
      a.addNote(title: 'stale', body: ''),
      throwsA(NotesFailure.storage),
    );

    final firstId = id;
    id = 'a2b4538e-fdb5-4a53-95b0-aa19e064ad55';
    final b = await signIn();
    // The account switch replaces the cached display data.
    expect(profileCache(server.origin).load(id)!.userId, id);
    expect(await b.watchNotes().first, isEmpty);
    await expectLater(b.updateNote(note), throwsA(NotesFailure.notFound));
    await b.deleteNote(note.id);
    await b.addNote(title: 'B', body: '');
    await container<AuthRepository>().logout();
    id = firstId;
    final again = await signIn();
    expect(profileCache(server.origin).load(id)!.userId, firstId);
    expect((await again.watchNotes().first).single.title, 'edited');
    await expectLater(a.deleteNote(note.id), throwsA(NotesFailure.storage));
    // Another endpoint keeps its own cache scope.
    await open('${server.origin}/other');
    expect(profileCache('${server.origin}/other').load(id), isNull);
    expect(await (await signIn()).watchNotes().first, isEmpty);
    expect(profileCache('${server.origin}/other').load(id)!.userId, firstId);
    // The endpoint switch leaves the original scope untouched.
    expect(profileCache(server.origin).load(id)!.userId, firstId);
    await open('');
    expect(await container<NotesRepository>().watchNotes().first, [offline]);
  });

  test('a broken ObjectBox store never blocks the auth adapter', () async {
    loadObjectBoxLibraryForTests();
    final directory = await Directory.systemTemp.createTemp('broken_store');
    addTearDown(() => directory.delete(recursive: true));
    // A path under a regular file cannot host the store directory.
    final blocker = File('${directory.path}/blocker');
    await blocker.writeAsString('not a directory');

    final container = GetIt.asNewInstance();
    addTearDown(() => container.reset());
    await configureDependencies(
      container,
      environment: AppEnvironment.production,
      objectBoxDirectory: '${blocker.path}/objectbox',
      apiBaseUrl: 'https://api.example.com',
      secureStorage: MemorySecureStorage(),
    );

    // The composition still resolves the adapter: the display cache
    // degrades away instead of blocking sign-in.
    expect(container<AuthRepository>(), isA<QuarkusAuthRepository>());
  });

  test('wires AppLanguage centrally from initialAcceptLanguage through HttpTransport, MenuRepository and HomeRepository', () async {
    final opaqueValue = List.filled(40, 'r').join();
    final absolute = DateTime.now()
        .toUtc()
        .add(const Duration(days: 30))
        .toIso8601String();
    final userId = 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55';
    final observed = <MapEntry<String, List<String>?>>[];

    final server = await LoopbackServer.start(
      handler: (request) async {
        observed.add(
          MapEntry(request.uri.path, request.headers['accept-language']),
        );
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/auth/login') {
          final now = DateTime.now().toUtc();
          request.response.write('''{
              "accessToken":"fixture-token","tokenType":"Bearer","expiresIn":900,
              "refreshToken":"$opaqueValue",
              "refreshTokenExpiresAt":"${now.add(const Duration(days: 7)).toIso8601String()}",
              "sessionExpiresAt":"$absolute",
              "user":{"id":"$userId","email":"tester@example.org","name":"Test","roles":["USER"]}
            }''');
        } else if (request.uri.path == '/auth/session') {
          request.response.write('''{
              "user":{"id":"$userId","email":"tester@example.org","name":"Test","roles":["USER"]},
              "sessionId":"22222222-2222-4222-8222-222222222221","expiresAt":"$absolute"
            }''');
        } else if (request.uri.path == '/app/menu') {
          request.response.write(
            '{"generatedAt":"2026-12-29T12:00:00Z","groups":[]}',
          );
        } else if (request.uri.path == '/app/home') {
          request.response.write(
            '{"generatedAt":"2026-12-29T12:00:00Z","widgets":[]}',
          );
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      },
    );
    addTearDown(server.stop);

    final container = GetIt.asNewInstance();
    addTearDown(container.reset);
    await configureDependencies(
      container,
      environment: AppEnvironment.staging,
      apiBaseUrl: server.origin,
      secureStorage: MemorySecureStorage(),
      initialAcceptLanguage: 'pt-BR',
    );

    final appLanguage = container<AppLanguage>();
    expect(appLanguage.tag, 'pt-BR');

    // Initial login carries pt-BR before any widget builds.
    await container<AuthRepository>().login(
      email: 'tester@example.org',
      password: 'fixture',
    );
    await container<MenuRepository>().loadMenu();
    await container<HomeRepository>().loadHome();

    // Cached reads in the same language do not hit the server again.
    final countBeforeCacheHit = observed.length;
    await container<MenuRepository>().loadMenu();
    await container<HomeRepository>().loadHome();
    expect(observed.length, countBeforeCacheHit);

    for (final call in observed) {
      expect(call.value, ['pt-BR'], reason: 'path=${call.key}');
    }

    // Live language change updates the transport header and bypasses stale
    // Menu/Home caches.
    expect(appLanguage.update('en'), isTrue);
    observed.clear();
    await container<MenuRepository>().loadMenu();
    await container<HomeRepository>().loadHome();

    expect(observed.map((c) => c.key), ['/app/menu', '/app/home']);
    for (final call in observed) {
      expect(call.value, ['en'], reason: 'path=${call.key}');
    }
  });
}
