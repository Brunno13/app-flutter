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
  test('maps every timeout phase to TimeoutFailure', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.transformTimeout,
    ]) {
      final failure = mapDioFailure(dioError(type));
      expect(failure, isA<TimeoutFailure>(), reason: '$type');
      expect(failure.toString(), 'TimeoutFailure');
    }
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
}
