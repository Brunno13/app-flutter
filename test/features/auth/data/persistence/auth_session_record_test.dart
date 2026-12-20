import 'dart:convert';

import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/memory_secure_storage.dart';

const userId = 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55';
const sessionId = '22222222-2222-4222-8222-222222222222';
const accessToken = 'opaque-fi…oken';
const refreshToken = 'fixture-refresh-token-0123456789abcdef';

AuthSessionRecord buildRecord({String? confirmedSessionId}) =>
    AuthSessionRecord(
      user: AuthUser(
        id: userId,
        name: 'Test User',
        email: 'tester@example.org',
        roles: const ['USER'],
      ),
      sessionId: confirmedSessionId,
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessIssuedAt: DateTime.utc(2026, 12, 20, 12),
      accessExpiresAt: DateTime.utc(2026, 12, 20, 12, 15),
      refreshExpiresAt: DateTime.utc(2026, 12, 27, 12),
      sessionExpiresAt: DateTime.utc(2027, 1, 19, 12),
    );

AuthSessionRecordStore storeFor(
  MemorySecureStorage storage, {
  String environment = 'production',
  String baseUrl = 'https://api.example.com',
}) => AuthSessionRecordStore(
  storage,
  environment: environment,
  baseUrl: Uri.parse(baseUrl),
);

void main() {
  group('AuthSessionRecord', () {
    test('round-trips through the strict encoding', () {
      final record = buildRecord(confirmedSessionId: sessionId);
      final decoded = AuthSessionRecord.tryDecode(record.encode());
      expect(decoded, isNotNull);
      expect(decoded!.user.id, userId);
      expect(decoded.sessionId, sessionId);
      expect(decoded.accessToken, accessToken);
      expect(decoded.refreshToken, refreshToken);
      expect(decoded.accessIssuedAt, record.accessIssuedAt);
      expect(decoded.accessExpiresAt, record.accessExpiresAt);
      expect(decoded.refreshExpiresAt, record.refreshExpiresAt);
      expect(decoded.sessionExpiresAt, record.sessionExpiresAt);
      // Millisecond precision survives the encoding.
      final withMillis = AuthSessionRecord(
        user: record.user,
        sessionId: null,
        accessToken: accessToken,
        refreshToken: refreshToken,
        accessIssuedAt: DateTime.utc(2026, 12, 20, 12, 0, 0, 123),
        accessExpiresAt: DateTime.utc(2026, 12, 20, 12, 15, 0, 456),
        refreshExpiresAt: DateTime.utc(2026, 12, 27, 12, 0, 0, 789),
        sessionExpiresAt: DateTime.utc(2027, 1, 19, 12, 0, 0, 999),
      );
      final millis = AuthSessionRecord.tryDecode(withMillis.encode())!;
      expect(millis.accessIssuedAt.millisecond, 123);
      expect(millis.accessExpiresAt.millisecond, 456);
      expect(millis.refreshExpiresAt.millisecond, 789);
      expect(millis.sessionExpiresAt.millisecond, 999);
    });

    test('carries the confirmed session identifier forward', () {
      final record = buildRecord();
      final confirmed = record.withSessionId(sessionId);
      expect(confirmed.sessionId, sessionId);
      // Every other field is preserved.
      expect(confirmed.accessToken, accessToken);
      expect(confirmed.refreshToken, refreshToken);
      expect(confirmed.sessionExpiresAt, record.sessionExpiresAt);
      expect(confirmed.toSession().sessionId, sessionId);
    });

    test('redacts secrets and identifiers in every representation', () {
      final record = buildRecord(confirmedSessionId: sessionId);
      expect(record.toString(), isNot(contains(accessToken)));
      expect(record.toString(), isNot(contains(refreshToken)));
      expect(record.toString(), isNot(contains(userId)));
      expect(record.toString(), isNot(contains(sessionId)));
      expect(record.toSession().toString(), isNot(contains(sessionId)));
    });

    test('rejects any corruption without throwing', () {
      final valid = buildRecord(confirmedSessionId: sessionId).encode();
      final corrupted = <String>[
        '',
        'not json',
        '[]',
        // Wrong format version.
        valid.replaceFirst('"version":1', '"version":2'),
        // A mistyped identity section.
        valid.replaceFirst('"roles":["USER"]', '"roles":"USER"'),
        // Missing sections.
        jsonEncode({
          'version': 1,
          'accessToken': accessToken,
          'refreshToken': refreshToken,
        }),
        // Blank or mistyped tokens.
        valid.replaceFirst('"$accessToken"', '"   "'),
        valid.replaceFirst('"$refreshToken"', '""'),
        valid.replaceFirst('"$refreshToken"', ' ' * 40),
        // Non-UUID identifiers.
        valid.replaceFirst(userId, '7'),
        valid.replaceFirst(sessionId, 'not-a-uuid'),
        // Invalid dates.
        valid.replaceFirst('2026-12-20T12:00:00.000Z', '2026-12-20T12:00:00'),
        valid.replaceFirst('2027-01-19T12:00:00.000Z', '2027-13-19T12:00:00Z'),
        // Deadline invariant broken.
        valid.replaceFirst('2026-12-27T12:00:00.000Z', '2027-01-20T12:00:00Z'),
        // Access window inverted.
        valid.replaceFirst('2026-12-20T12:15:00.000Z', '2026-12-20T12:00:00Z'),
      ];
      for (final value in corrupted) {
        expect(
          AuthSessionRecord.tryDecode(value),
          isNull,
          reason: value.isEmpty ? '(empty)' : value,
        );
      }
      // The valid record still decodes.
      expect(AuthSessionRecord.tryDecode(valid), isNotNull);
    });
  });

  group('AuthSessionRecordStore', () {
    test('persists one coherent record under a single key', () async {
      final storage = MemorySecureStorage();
      final store = storeFor(storage);
      expect(await store.load(), isNull);

      await store.save(buildRecord());
      expect(storage.values, hasLength(1));
      final loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.accessToken, accessToken);
      expect(loaded.refreshToken, refreshToken);

      await store.clear();
      expect(storage.values, isEmpty);
      expect(await store.load(), isNull);
    });

    test('discards a corrupted record on load', () async {
      final storage = MemorySecureStorage();
      final store = storeFor(storage);
      await storage.write(
        'auth-session:production:https://api.example.com',
        '{"corrupted":true}',
      );
      // The corrupted value is deleted instead of being trusted.
      expect(await store.load(), isNull);
      expect(storage.values, isEmpty);
    });

    test('scopes the record per environment and base URL', () async {
      final storage = MemorySecureStorage();
      final production = storeFor(
        storage,
        environment: 'production',
        baseUrl: 'https://api.example.com',
      );
      final staging = storeFor(
        storage,
        environment: 'staging',
        baseUrl: 'https://api.example.com',
      );
      final otherHost = storeFor(
        storage,
        environment: 'production',
        baseUrl: 'https://other.example.com',
      );

      await production.save(buildRecord());
      expect(await staging.load(), isNull);
      expect(await otherHost.load(), isNull);

      await storage.write(
        'auth-session:staging:https://api.example.com',
        '{"other":true}',
      );
      // The production record is untouched by the foreign key.
      expect((await production.load())!.accessToken, accessToken);
      expect(await staging.load(), isNull);
    });

    test('propagates platform failures', () async {
      final storage = MemorySecureStorage();
      final store = storeFor(storage);

      storage.readError = StateError('read failed');
      await expectLater(store.load(), throwsStateError);
      storage.readError = null;

      storage.writeError = StateError('write failed');
      await expectLater(store.save(buildRecord()), throwsStateError);
      storage.writeError = null;

      await store.save(buildRecord());
      storage.deleteError = StateError('delete failed');
      await store.clear();
      expect(await store.load(), isNull);
      storage.writeError = StateError('overwrite failed');
      await expectLater(store.clear(), throwsStateError);
    });
  });
}
