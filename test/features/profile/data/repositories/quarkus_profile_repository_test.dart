import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/profile/data/mappers/profile_response_mapper.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache.dart';
import 'package:app_flutter/features/profile/data/repositories/profile_call_credentials.dart';
import 'package:app_flutter/features/profile/data/repositories/quarkus_profile_repository.dart';
import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/loopback_server.dart';

/// Minimal [auth.AuthRepository] for the profile adapter: the adapter only
/// ever reads [currentSession] and spends [renew] on a 401.
class _StubAuthRepository implements auth.AuthRepository {
  _StubAuthRepository(this.currentSession);

  @override
  auth.AuthSession? currentSession;

  /// Bearer token the stub credentials read, rotated by [renew].
  String token = 'token-1';

  int renewals = 0;
  auth.AuthSession? renewalSession;
  Completer<void>? renewGate;

  @override
  Stream<auth.AuthSession?> watchSession() => const Stream.empty();

  @override
  Future<auth.AuthSession> login({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<auth.RestoreOutcome> restoreLocal() async =>
      auth.RestoreOutcome.needsLogin;

  @override
  Future<auth.RestoreOutcome> restore() async => auth.RestoreOutcome.needsLogin;

  @override
  Future<auth.RenewalOutcome> renew() async {
    renewals++;
    final gate = renewGate;
    if (gate != null) await gate.future;
    final renewed = renewalSession;
    if (renewed != null) {
      currentSession = renewed;
      token = 'token-2';
    }
    return renewed == null
        ? auth.RenewalOutcome.ended
        : auth.RenewalOutcome.renewed;
  }

  @override
  Future<auth.LogoutOutcome> logout() async => auth.LogoutOutcome.revoked;
}

/// Composition-root style credential bridge over the stub auth repository.
class _StubCredentials implements ProfileCallCredentials {
  _StubCredentials(this._auth);

  final _StubAuthRepository _auth;

  @override
  String? get accessToken => _auth.token;

  @override
  String? get userId => _auth.currentSession?.user.id;
}

class _StubProfileCache implements ProfileCache {
  _StubProfileCache({
    this.profile,
    this.avatarBytes,
    this.avatarSizeBytes,
    this.avatarUpdatedAt,
  });

  Profile? profile;
  Uint8List? avatarBytes;
  int? avatarSizeBytes;
  DateTime? avatarUpdatedAt;

  @override
  Profile? loadProfile(String userId) => profile;

  @override
  ProfileSnapshot? loadSnapshot(String userId) {
    final p = profile;
    if (p == null) return null;
    final meta = p.avatar;
    final cached = loadAvatar(userId);
    final matches =
        meta != null &&
        cached != null &&
        cached.sizeBytes == meta.sizeBytes &&
        cached.updatedAt.millisecondsSinceEpoch ==
            meta.updatedAt.millisecondsSinceEpoch;
    return ProfileSnapshot(
      profile: p,
      avatarBytes: matches ? cached.bytes : null,
    );
  }

  @override
  Stream<ProfileSnapshot?> watch(String userId) =>
      Stream<ProfileSnapshot?>.value(loadSnapshot(userId));

  @override
  void saveProfile(Profile value, {Uint8List? avatarBytes}) => profile = value;

  @override
  CachedAvatar? loadAvatar(String userId) {
    final bytes = avatarBytes;
    final sizeBytes = avatarSizeBytes;
    final updatedAt = avatarUpdatedAt;
    if (bytes == null || sizeBytes == null || updatedAt == null) return null;
    return CachedAvatar(
      bytes: bytes,
      sizeBytes: sizeBytes,
      updatedAt: updatedAt,
    );
  }

  @override
  void saveAvatar({
    required String userId,
    required Uint8List bytes,
    required AvatarMetadata metadata,
  }) {
    avatarBytes = bytes;
    avatarSizeBytes = metadata.sizeBytes;
    avatarUpdatedAt = metadata.updatedAt;
  }

  @override
  void clearAvatar(String userId) {
    avatarBytes = null;
    avatarSizeBytes = null;
    avatarUpdatedAt = null;
  }

  @override
  void markNoAvatar(String userId) {}

  @override
  void clear() {
    profile = null;
    clearAvatar('');
  }
}

class _FailingSaveProfileCache extends _StubProfileCache {
  _FailingSaveProfileCache({
    super.profile,
    super.avatarBytes,
    super.avatarSizeBytes,
    super.avatarUpdatedAt,
  });

  @override
  void saveProfile(Profile value, {Uint8List? avatarBytes}) =>
      throw StateError('cache write failed');
}

auth.AuthSession _session(String userId, {String? sessionId = 'session-1'}) {
  final now = DateTime.now().toUtc();
  return auth.AuthSession(
    user: auth.AuthUser(
      id: userId,
      name: 'Test User',
      email: 'tester@example.org',
      roles: const ['USER'],
    ),
    issuedAt: now,
    expiresAt: now.add(const Duration(minutes: 15)),
    refreshExpiresAt: now.add(const Duration(days: 7)),
    sessionExpiresAt: now.add(const Duration(days: 30)),
    sessionId: sessionId,
  );
}

const _testUserId = '11111111-1111-4111-8111-111111111111';
const _otherUserId = '22222222-2222-4222-8222-222222222222';

const _profileJson =
    '{"id":"$_testUserId","name":"Test User","email":"tester@example.org","avatar":null}';

const _profileWithAvatarJson =
    '{"id":"$_testUserId","name":"Test User","email":"tester@example.org",'
    '"avatar":{"contentType":"image/png","sizeBytes":48120,"width":512,'
    '"height":512,"updatedAt":"2026-12-21T22:00:00.123Z"}}';

/// A PNG signature followed by opaque bytes; the adapter treats the
/// download payload as opaque and the server owns the deep validation.
final _pngFixture = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  1,
  2,
  3,
]);

void main() {
  late LoopbackServer server;
  late _StubAuthRepository auth;
  late _StubCredentials credentials;
  late DioHttpTransport transport;
  late QuarkusProfileRepository repository;
  var status = 200;
  var responseBody = _profileJson;
  List<int>? responseBytes;
  var responseContentType = 'application/json';
  Completer<void>? responseGate;

  setUp(() async {
    status = 200;
    responseBody = _profileJson;
    responseBytes = null;
    responseContentType = 'application/json';
    responseGate = null;
    server = await LoopbackServer.start(
      handler: (request) async {
        final gate = responseGate;
        if (gate != null) await gate.future;
        final response = request.response..statusCode = status;
        response.headers.set('content-type', responseContentType);
        if (responseBytes != null) {
          response.add(responseBytes!);
        } else {
          response.write(responseBody);
        }
        await response.close();
      },
    );
    auth = _StubAuthRepository(_session(_testUserId));
    credentials = _StubCredentials(auth);
    transport = DioHttpTransport(baseUrl: Uri.parse(server.origin));
    repository = QuarkusProfileRepository(
      transport,
      auth,
      credentials,
      timeout: const Duration(seconds: 5),
    );
    addTearDown(transport.dispose);
    addTearDown(server.stop);
  });

  /// Captures the [ProfileFailure] raised by the next [fetchProfile].
  Future<ProfileFailure> captureFetchFailure() async {
    try {
      await repository.fetchProfile();
      throw StateError('expected a profile failure');
    } on ProfileFailure catch (error) {
      return error;
    }
  }

  group('fetchProfile', () {
    test('maps the confirmed payload and sends the session headers', () async {
      final profile = await repository.fetchProfile();

      expect(profile.id, _testUserId);
      expect(profile.name, 'Test User');
      expect(profile.email, 'tester@example.org');
      expect(profile.avatar, isNull);

      final recorded = server.requests.single;
      expect(recorded.method, 'GET');
      expect(recorded.uri.path, '/profile/me');
      expect(recorded.headers.value('authorization'), 'Bearer token-1');
      expect(recorded.headers.value('accept'), 'application/json');
      expect(recorded.headers.value('cache-control'), 'no-store');
      expect(recorded.headers.value('pragma'), 'no-cache');
    });

    test('maps avatar metadata onto the domain model', () async {
      responseBody = _profileWithAvatarJson;

      final profile = await repository.fetchProfile();

      final avatar = profile.avatar;
      expect(avatar, isNotNull);
      expect(avatar!.contentType, 'image/png');
      expect(avatar.sizeBytes, 48120);
      expect(avatar.width, 512);
      expect(avatar.height, 512);
      expect(avatar.updatedAt, DateTime.utc(2026, 12, 21, 22, 0, 0, 123));
    });

    test('accepts nanosecond UTC instants emitted by the Java API', () async {
      responseBody = _profileWithAvatarJson.replaceFirst(
        '2026-12-21T22:00:00.123Z',
        '2026-12-22T11:23:32.181219748Z',
      );

      final profile = await repository.fetchProfile();

      expect(
        profile.avatar!.updatedAt,
        DateTime.utc(2026, 12, 22, 11, 23, 32, 181, 219),
      );
    });

    test('rejects a payload of another holder', () async {
      responseBody = _profileJson.replaceFirst(_testUserId, _otherUserId);

      await expectLater(
        repository.fetchProfile(),
        throwsA(isA<CancelledFailure>()),
      );
    });

    test('rejects malformed payloads', () async {
      for (final body in [
        'not json',
        '{}',
        '{"id":"","name":"Test User","email":"a@b.c","avatar":null}',
        '{"id":"not-a-uuid","name":"Test User","email":"a@b.c","avatar":null}',
        '{"id":"$_testUserId","name":" ","email":"a@b.c","avatar":null}',
        '{"id":"$_testUserId","name":"${'x' * 101}","email":"a@b.c","avatar":null}',
        _profileWithAvatarJson.replaceFirst('"image/png"', '"image/jpeg"'),
        _profileWithAvatarJson.replaceFirst('48120', '3000000'),
        _profileWithAvatarJson.replaceFirst('"width":512', '"width":0'),
        _profileWithAvatarJson.replaceFirst(
          '2026-12-21T22:00:00.123Z',
          '2026-13-01T00:00:00Z',
        ),
        _profileWithAvatarJson.replaceFirst(
          '2026-12-21T22:00:00.123Z',
          '2026-02-30T00:00:00Z',
        ),
      ]) {
        responseBody = body;
        await expectLater(
          repository.fetchProfile(),
          throwsA(isA<UnexpectedResponseFailure>()),
          reason: body,
        );
      }
    });

    test('maps the documented failure statuses', () async {
      status = 404;
      expect(await captureFetchFailure(), isA<AccountMissingFailure>());
      status = 409;
      expect(await captureFetchFailure(), isA<ConflictFailure>());
      status = 503;
      expect(await captureFetchFailure(), isA<StorageUnavailableFailure>());
      status = 500;
      expect(await captureFetchFailure(), isA<ServiceUnavailableFailure>());
      status = 418;
      expect(await captureFetchFailure(), isA<UnexpectedResponseFailure>());
    });

    test('renews once and retries a read after a 401', () async {
      status = 401;
      final renewGate = Completer<void>();
      auth.renewGate = renewGate;
      auth.renewalSession = _session(_testUserId);

      final pending = repository.fetchProfile();
      // Wait until the first response was answered and the renewal is in
      // flight, then let the successor token serve the retry.
      while (auth.renewals == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      status = 200;
      renewGate.complete();

      final profile = await pending;

      expect(profile.name, 'Test User');
      expect(auth.renewals, 1);
      expect(server.requests.length, 2);
      expect(
        server.requests.first.headers.value('authorization'),
        'Bearer token-1',
      );
      expect(
        server.requests.last.headers.value('authorization'),
        'Bearer token-2',
      );
    });

    test('surfaces the failure when the renewal is unavailable', () async {
      status = 401;
      auth.renewalSession = null;

      await expectLater(
        repository.fetchProfile(),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(auth.renewals, 1);
      expect(server.requests.length, 1);
    });

    test('fails immediately without renewal when server returns 401 SESSION_REVOKED', () async {
      status = 401;
      responseBody = '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED","detail":"Session is no longer active"}';

      await expectLater(
        repository.fetchProfile(),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(auth.renewals, 0);
      expect(server.requests.length, 1);
    });

    test('discards a late response after the session changed', () async {
      final gate = Completer<void>();
      responseGate = gate;
      final pending = repository.fetchProfile();
      while (server.requests.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      // The account changed while the read was in flight.
      auth.currentSession = _session(_otherUserId, sessionId: 'session-2');
      gate.complete();

      await expectLater(pending, throwsA(isA<CancelledFailure>()));
    });
  });

  group('updateName', () {
    test(
      'sends the trimmed name as JSON and maps the confirmed write',
      () async {
        final profile = await repository.updateName('  New Name  ');

        expect(profile.name, 'Test User');
        final recorded = server.requests.single;
        expect(recorded.method, 'PUT');
        expect(recorded.uri.path, '/profile/me');
        expect(recorded.headers.value('content-type'), 'application/json');
        expect(jsonDecode(recorded.body), {'name': 'New Name'});
      },
    );

    test('rejects a malformed name without spending a request', () async {
      await expectLater(
        repository.updateName('   '),
        throwsA(isA<InvalidNameFailure>()),
      );
      await expectLater(
        repository.updateName('x' * (ProfileRepository.maxNameLength + 1)),
        throwsA(isA<InvalidNameFailure>()),
      );
      expect(server.requests, isEmpty);
    });

    test('maps a rejected write and never repeats it automatically', () async {
      status = 400;

      await expectLater(
        repository.updateName('New Name'),
        throwsA(isA<InvalidNameFailure>()),
      );
      expect(server.requests.length, 1);

      status = 401;
      auth.renewalSession = _session(_testUserId);
      await expectLater(
        repository.updateName('New Name'),
        throwsA(isA<SessionRenewedRetryFailure>()),
      );
      // One serialized renewal was spent, but the write never repeated.
      expect(auth.renewals, 1);
      expect(server.requests.length, 2);

      auth.renewalSession = null;
      await expectLater(
        repository.updateName('New Name'),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(auth.renewals, 2);
      expect(server.requests.length, 3);
    });
  });

  group('uploadAvatar', () {
    test('frames the PNG as the single file part and maps the write', () async {
      responseBody = _profileWithAvatarJson;

      final profile = await repository.uploadAvatar(_pngFixture);

      expect(profile.avatar, isNotNull);
      final recorded = server.requests.single;
      expect(recorded.method, 'PUT');
      expect(recorded.uri.path, '/profile/me/avatar');
      final contentType = recorded.headers.value('content-type')!;
      expect(
        contentType,
        startsWith('multipart/form-data; boundary=----FlutterAvatar'),
      );
      final boundary = contentType.split('boundary=').last;
      final text = String.fromCharCodes(recorded.bodyBytes);
      expect(text, contains('--$boundary\r\n'));
      expect(
        text,
        contains(
          'Content-Disposition: form-data; name="file"; filename="avatar.png"',
        ),
      );
      expect(text, contains('Content-Type: image/png\r\n'));
      expect(recorded.bodyBytes, containsAll(_pngFixture));
      // RFC 2046 §5.1.1 requires CRLF before the closing boundary delimiter.
      expect(text, endsWith('\r\n--$boundary--\r\n'));
      final bodyStart = text.indexOf('\r\n\r\n') + 4;
      final bodyEnd = text.length - '\r\n--$boundary--\r\n'.length;
      expect(recorded.bodyBytes.sublist(bodyStart, bodyEnd), _pngFixture);
    });

    test('rejects an empty or oversized payload without a request', () async {
      await expectLater(
        repository.uploadAvatar(Uint8List(0)),
        throwsA(isA<InvalidImageFailure>()),
      );
      await expectLater(
        repository.uploadAvatar(
          Uint8List(ProfileResponseMapper.maxAvatarSizeBytes + 1),
        ),
        throwsA(isA<ImageTooLargeFailure>()),
      );
      expect(server.requests, isEmpty);
    });

    test('maps the documented upload failures', () async {
      status = 413;
      await expectLater(
        repository.uploadAvatar(_pngFixture),
        throwsA(isA<ImageTooLargeFailure>()),
      );

      status = 400;
      await expectLater(
        repository.uploadAvatar(_pngFixture),
        throwsA(isA<InvalidImageFailure>()),
      );

      status = 503;
      await expectLater(
        repository.uploadAvatar(_pngFixture),
        throwsA(isA<StorageUnavailableFailure>()),
      );
    });
  });

  group('downloadAvatar', () {
    test('returns the authenticated bytes and requests the PNG type', () async {
      responseBytes = _pngFixture;
      responseContentType = 'image/png';

      final bytes = await repository.downloadAvatar();

      expect(bytes, _pngFixture);
      final recorded = server.requests.single;
      expect(recorded.method, 'GET');
      expect(recorded.uri.path, '/profile/me/avatar');
      expect(recorded.headers.value('accept'), 'image/png');
      expect(recorded.headers.value('authorization'), 'Bearer token-1');
    });

    test('treats a 404 as absence of photo', () async {
      status = 404;

      expect(await repository.downloadAvatar(), isNull);
    });

    test('rejects a payload that is not a PNG', () async {
      responseBytes = Uint8List.fromList(utf8.encode('not a png at all'));
      responseContentType = 'image/png';

      await expectLater(
        repository.downloadAvatar(),
        throwsA(isA<UnexpectedResponseFailure>()),
      );
    });

    test('rejects a mismatched or missing content type', () async {
      responseBytes = _pngFixture;
      responseContentType = 'text/html';

      await expectLater(
        repository.downloadAvatar(),
        throwsA(isA<UnexpectedResponseFailure>()),
      );

      responseContentType = '';
      await expectLater(
        repository.downloadAvatar(),
        throwsA(isA<UnexpectedResponseFailure>()),
      );
    });

    test('rejects an oversized download payload', () async {
      responseBytes = Uint8List.fromList([
        ..._pngFixture,
        ...List<int>.filled(
          ProfileResponseMapper.maxAvatarSizeBytes - _pngFixture.length + 1,
          0,
        ),
      ]);
      responseContentType = 'image/png';

      await expectLater(
        repository.downloadAvatar(),
        throwsA(isA<UnexpectedResponseFailure>()),
      );
    });

    test(
      'reuses cached avatar when updatedAt matches in milliseconds',
      () async {
        final cache = _StubProfileCache(
          profile: Profile(
            id: _testUserId,
            name: 'Test User',
            email: 'tester@example.org',
            avatar: AvatarMetadata(
              contentType: 'image/png',
              sizeBytes: _pngFixture.length,
              width: 1,
              height: 1,
              updatedAt: DateTime.utc(2026, 12, 22, 11, 23, 32, 181, 219),
            ),
          ),
          avatarBytes: _pngFixture,
          avatarSizeBytes: _pngFixture.length,
          // Simulates ObjectBox millisecond truncation.
          avatarUpdatedAt: DateTime.utc(2026, 12, 22, 11, 23, 32, 181),
        );
        final cachedRepo = QuarkusProfileRepository(
          transport,
          auth,
          credentials,
          cache: cache,
        );

        final bytes = await cachedRepo.downloadAvatar();

        expect(bytes, _pngFixture);
        expect(server.requests, isEmpty);
      },
    );

    test(
      'bypasses stale cached avatar when saving fresh profile metadata fails',
      () async {
        final cache = _FailingSaveProfileCache(
          profile: Profile(
            id: _testUserId,
            name: 'Test User',
            email: 'tester@example.org',
            avatar: AvatarMetadata(
              contentType: 'image/png',
              sizeBytes: _pngFixture.length,
              width: 1,
              height: 1,
              updatedAt: DateTime.utc(2026, 12, 21, 22, 0, 0, 123),
            ),
          ),
          avatarBytes: _pngFixture,
          avatarSizeBytes: _pngFixture.length,
          avatarUpdatedAt: DateTime.utc(2026, 12, 21, 22, 0, 0, 123),
        );
        final cachedRepo = QuarkusProfileRepository(
          transport,
          auth,
          credentials,
          cache: cache,
        );
        responseBody = _profileWithAvatarJson;
        await expectLater(
          cachedRepo.fetchProfile(),
          throwsA(isA<ProfileSyncFailure>()),
        );

        responseBytes = _pngFixture;
        responseContentType = 'image/png';
        await cachedRepo.downloadAvatar();

        expect(server.requests.length, 2);
      },
    );
  });

  group('deleteAvatar', () {
    test('completes on the confirmed no-content response', () async {
      status = 204;
      responseBody = '';

      await repository.deleteAvatar();

      final recorded = server.requests.single;
      expect(recorded.method, 'DELETE');
      expect(recorded.uri.path, '/profile/me/avatar');
      expect(recorded.headers.value('authorization'), 'Bearer token-1');
    });

    test('maps a missing account and never repeats the write', () async {
      status = 404;

      await expectLater(
        repository.deleteAvatar(),
        throwsA(isA<AccountMissingFailure>()),
      );
      expect(server.requests.length, 1);
    });
  });

  group('session boundaries', () {
    test('refuses to operate without a session', () async {
      auth.currentSession = null;

      await expectLater(
        repository.fetchProfile(),
        throwsA(isA<UnauthorizedFailure>()),
      );
      await expectLater(
        repository.updateName('New Name'),
        throwsA(isA<UnauthorizedFailure>()),
      );
      await expectLater(
        repository.uploadAvatar(_pngFixture),
        throwsA(isA<UnauthorizedFailure>()),
      );
      await expectLater(
        repository.downloadAvatar(),
        throwsA(isA<UnauthorizedFailure>()),
      );
      await expectLater(
        repository.deleteAvatar(),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(server.requests, isEmpty);
    });
  });
}
