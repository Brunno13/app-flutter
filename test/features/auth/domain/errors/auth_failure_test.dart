import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every failure has a stable detail-free toString', () {
    expect(
      const InvalidCredentialsFailure().toString(),
      'InvalidCredentialsFailure',
    );
    expect(const InvalidRequestFailure().toString(), 'InvalidRequestFailure');
    expect(
      const PermissionDeniedFailure().toString(),
      'PermissionDeniedFailure',
    );
    expect(const RateLimitedFailure(null).toString(), 'RateLimitedFailure');
    expect(
      const RateLimitedFailure(Duration(seconds: 30)).toString(),
      'RateLimitedFailure(retryAfter: 0:00:30.000000)',
    );
    expect(
      const ServiceUnavailableFailure().toString(),
      'ServiceUnavailableFailure',
    );
    expect(
      const ConnectionFailedFailure().toString(),
      'ConnectionFailedFailure',
    );
    expect(const TimedOutFailure().toString(), 'TimedOutFailure');
    expect(const CancelledFailure().toString(), 'CancelledFailure');
    expect(const SecureStorageFailure().toString(), 'SecureStorageFailure');
    expect(
      const UnexpectedResponseFailure().toString(),
      'UnexpectedResponseFailure',
    );
  });

  test('RateLimitedFailure carries the optional wait', () {
    expect(const RateLimitedFailure(null).retryAfter, isNull);
    expect(
      const RateLimitedFailure(Duration(seconds: 5)).retryAfter,
      const Duration(seconds: 5),
    );
  });

  test('every failure is an exception without carried details', () {
    const failures = <AuthFailure>[
      InvalidCredentialsFailure(),
      InvalidRequestFailure(),
      PermissionDeniedFailure(),
      RateLimitedFailure(null),
      ServiceUnavailableFailure(),
      ConnectionFailedFailure(),
      SecureStorageFailure(),
      TimedOutFailure(),
      CancelledFailure(),
      UnexpectedResponseFailure(),
    ];
    for (final failure in failures) {
      expect(failure, isA<Exception>());
      expect(failure.toString(), isNot(contains('http')));
    }
    expect(
      failures.map((failure) => failure.runtimeType).toSet(),
      hasLength(10),
    );
  });
}
