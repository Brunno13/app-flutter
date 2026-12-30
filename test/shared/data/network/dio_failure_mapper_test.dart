import 'dart:io';

import 'package:app_flutter/shared/data/network/dio_failure_mapper.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException dioError(DioExceptionType type, {Response<dynamic>? response}) =>
    DioException(
      requestOptions: RequestOptions(path: '/probe'),
      type: type,
      response: response,
    );

void main() {
  test(
    'maps every timeout phase to TimeoutFailure with pre-transmission flag',
    () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        final failure = mapDioFailure(dioError(type));
        expect(failure, isA<TimeoutFailure>(), reason: '$type');
        expect(failure.toString(), 'TimeoutFailure');
        expect(
          failure.isPreTransmission,
          type == DioExceptionType.connectionTimeout,
          reason: '$type',
        );
      }
      expect(const UnavailableFailure().isPreTransmission, isFalse);
      expect(const HttpFailure(500).isPreTransmission, isFalse);
      expect(const CancelledFailure().isPreTransmission, isFalse);
      expect(const UnknownFailure().isPreTransmission, isFalse);
    },
  );

  test('only verified connect failures permit restoring a one-use body', () {
    NetworkFailure mapped(DioExceptionType type, Object error) => mapDioFailure(
      DioException(
        requestOptions: RequestOptions(path: '/probe'),
        type: type,
        error: error,
      ),
    );
    const connection = DioExceptionType.connectionError;
    expect(
      mapped(
        connection,
        const SocketException('Failed host lookup'),
      ).isPreTransmission,
      isTrue,
    );
    expect(
      mapped(
        connection,
        const HttpException('Lost response'),
      ).isPreTransmission,
      isFalse,
    );
    expect(
      mapped(
        DioExceptionType.unknown,
        const HandshakeException(),
      ).isPreTransmission,
      isTrue,
    );
    expect(
      mapDioFailure(dioError(DioExceptionType.badCertificate))
          .isPreTransmission,
      isFalse,
    );
    expect(mapDioFailure(dioError(connection)).isPreTransmission, isFalse);
  });

  test('maps cancellation to CancelledFailure', () {
    final failure = mapDioFailure(dioError(DioExceptionType.cancel));
    expect(failure, isA<CancelledFailure>());
    expect(failure.toString(), 'CancelledFailure');
  });

  test('maps connection and TLS failures to UnavailableFailure', () {
    // TLS verification failures fail closed as unavailable; the client never
    // downgrades transport security.
    for (final type in [
      DioExceptionType.connectionError,
      DioExceptionType.badCertificate,
    ]) {
      final failure = mapDioFailure(dioError(type));
      expect(failure, isA<UnavailableFailure>(), reason: '$type');
      expect(failure.toString(), 'UnavailableFailure');
    }
  });

  test('maps bad responses to HttpFailure with the status code', () {
    Response<dynamic> withStatus(int status) => Response<dynamic>(
      requestOptions: RequestOptions(path: '/probe'),
      statusCode: status,
      data: 'server detail that must not leak',
    );

    final client = mapDioFailure(
      dioError(DioExceptionType.badResponse, response: withStatus(404)),
    ) as HttpFailure;
    expect(client.statusCode, 404);
    expect(client.isClientError, isTrue);
    expect(client.isServerError, isFalse);
    expect(client.toString(), 'HttpFailure(statusCode: 404)');
    expect(client.toString(), isNot(contains('server detail')));

    final server = mapDioFailure(
      dioError(DioExceptionType.badResponse, response: withStatus(503)),
    ) as HttpFailure;
    expect(server.statusCode, 503);
    expect(server.isClientError, isFalse);
    expect(server.isServerError, isTrue);
  });

  test('maps bad responses without a response to UnknownFailure', () {
    final failure = mapDioFailure(dioError(DioExceptionType.badResponse));
    expect(failure, isA<UnknownFailure>());
    expect(failure.toString(), 'UnknownFailure');
  });

  test('maps Retry-After of bad responses to a typed duration', () {
    Response<dynamic> withRetryAfter(List<String>? values) => Response<dynamic>(
      requestOptions: RequestOptions(path: '/probe'),
      statusCode: 429,
      headers: Headers.fromMap({'retry-after': ?values}),
      data: 'server detail that must not leak',
    );

    final withWait = mapDioFailure(
      dioError(DioExceptionType.badResponse, response: withRetryAfter(['30'])),
    ) as HttpFailure;
    expect(withWait.statusCode, 429);
    expect(withWait.retryAfter, const Duration(seconds: 30));
    expect(withWait.toString(), contains('retryAfter'));
    expect(withWait.toString(), isNot(contains('server detail')));

    final withoutHeader = mapDioFailure(
      dioError(DioExceptionType.badResponse, response: withRetryAfter(null)),
    ) as HttpFailure;
    expect(withoutHeader.retryAfter, isNull);
    expect(withoutHeader.toString(), 'HttpFailure(statusCode: 429)');

    // Invalid formats, HTTP dates and duplicated values stay unknown.
    for (final values in [
      ['soon'],
      ['1.5'],
      ['-5'],
      ['Wed, 21 Oct 2026 07:28:00 GMT'],
      ['30', '60'],
    ]) {
      final failure = mapDioFailure(
        dioError(
          DioExceptionType.badResponse,
          response: withRetryAfter(values),
        ),
      ) as HttpFailure;
      expect(failure.retryAfter, isNull, reason: '$values');
    }
  });

  test('maps unknown errors to UnknownFailure', () {
    final failure = mapDioFailure(dioError(DioExceptionType.unknown));
    expect(failure, isA<UnknownFailure>());
  });

  test('extracts validated SESSION_REVOKED code without leaking detail', () {
    final jsonBytes = '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED","detail":"Session is no longer active"}'
        .codeUnits;
    final fromBytes = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/profile/me'),
          statusCode: 401,
          data: jsonBytes,
        ),
      ),
    ) as HttpFailure;
    expect(fromBytes.statusCode, 401);
    expect(fromBytes.errorCode, HttpFailure.sessionRevokedCode);
    expect(fromBytes.isSessionRevoked, isTrue);
    expect(
      fromBytes.toString(),
      'HttpFailure(statusCode: 401, errorCode: SESSION_REVOKED)',
    );
    expect(fromBytes.toString(), isNot(contains('no longer active')));

    // Also works for Map and String payloads.
    final fromMap = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/profile/me'),
          statusCode: 401,
          data: {'code': 'SESSION_REVOKED', 'detail': 'secret'},
        ),
      ),
    ) as HttpFailure;
    expect(fromMap.isSessionRevoked, isTrue);

    final fromString = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/profile/me'),
          statusCode: 401,
          data: '{"code":"SESSION_REVOKED"}',
        ),
      ),
    ) as HttpFailure;
    expect(fromString.isSessionRevoked, isTrue);
  });

  test('tolerates empty, malformed or untrusted error codes on 401', () {
    for (final data in <Object?>[
      null,
      '',
      'plain text error',
      <int>[0xff, 0xfe],
      '{"code":"lowercase-or-detail"}',
      '{"code":"${'A' * 65}"}',
      '[1,2,3]',
    ]) {
      final failure = mapDioFailure(
        dioError(
          DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/profile/me'),
            statusCode: 401,
            data: data,
          ),
        ),
      ) as HttpFailure;
      expect(failure.statusCode, 401);
      expect(failure.errorCode, isNull, reason: '$data');
      expect(failure.isSessionRevoked, isFalse);
    }

    // Valid non-revocation code does not flip isSessionRevoked or leak in toString().
    final other = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/profile/me'),
          statusCode: 401,
          data: '{"code":"TOKEN_EXPIRED"}',
        ),
      ),
    ) as HttpFailure;
    expect(other.errorCode, 'TOKEN_EXPIRED');
    expect(other.isSessionRevoked, isFalse);
    expect(other.toString(), 'HttpFailure(statusCode: 401)');

    // Oversized 401 payloads (> 8 KiB) are skipped defensively.
    final padding = 'x' * 9000;
    final oversized = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/profile/me'),
          statusCode: 401,
          data: '{"code":"SESSION_REVOKED","detail":"$padding"}'.codeUnits,
        ),
      ),
    ) as HttpFailure;
    expect(oversized.errorCode, isNull);
    expect(oversized.isSessionRevoked, isFalse);
  });

  test('extracts typed codes on 403 and 429 with Retry-After', () {
    final disabled = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/app/home/tasks'),
          statusCode: 403,
          data: '{"code":"FEATURE_DISABLED","detail":"internal"}',
        ),
      ),
    ) as HttpFailure;
    expect(disabled.isFeatureDisabled, isTrue);
    expect(disabled.isFeatureAccessDenied, isFalse);
    expect(
      disabled.toString(),
      'HttpFailure(statusCode: 403, errorCode: FEATURE_DISABLED)',
    );

    final denied = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/app/home/tasks'),
          statusCode: 403,
          data: {'code': 'FEATURE_ACCESS_DENIED'},
        ),
      ),
    ) as HttpFailure;
    expect(denied.isFeatureAccessDenied, isTrue);
    expect(denied.isFeatureDisabled, isFalse);
    expect(
      denied.toString(),
      'HttpFailure(statusCode: 403, errorCode: FEATURE_ACCESS_DENIED)',
    );

    final limited = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/app/menu'),
          statusCode: 429,
          headers: Headers.fromMap({
            'retry-after': ['55'],
          }),
          data: '{"code":"RATE_LIMIT_EXCEEDED","detail":"Too many requests"}',
        ),
      ),
    ) as HttpFailure;
    expect(limited.isRateLimitExceeded, isTrue);
    expect(limited.retryAfter, const Duration(seconds: 55));
    expect(limited.toString(), contains('RATE_LIMIT_EXCEEDED'));
    expect(limited.toString(), isNot(contains('Too many requests')));

    // Non 401/403/429 responses skip code extraction.
    final notFound = mapDioFailure(
      dioError(
        DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/app/home/tasks'),
          statusCode: 404,
          data: '{"code":"NOT_FOUND"}',
        ),
      ),
    ) as HttpFailure;
    expect(notFound.errorCode, isNull);
  });
}
