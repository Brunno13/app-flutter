import 'dart:io' show HandshakeException;

import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:dio/dio.dart';

import 'retry_after.dart';

/// Maps a Dio failure onto the domain [NetworkFailure] contract.
///
/// The mapping is total and carries no URLs, headers or bodies; the only
/// server-derived value is the validated Retry-After duration of a failed
/// response, surfaced as a typed option. TLS verification failures become
/// [UnavailableFailure] so callers fail closed instead of downgrading
/// transport security.
NetworkFailure mapDioFailure(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const TimeoutFailure();
    case DioExceptionType.cancel:
      return const CancelledFailure();
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
      return const UnavailableFailure();
    case DioExceptionType.badResponse:
      final statusCode = error.response?.statusCode;
      if (statusCode == null) return const UnknownFailure();
      return HttpFailure(
        statusCode,
        retryAfter: parseRetryAfter(error.response?.headers['retry-after']),
      );
    case DioExceptionType.unknown:
      // The native adapter wraps TLS negotiation failures as unknown.
      if (error.error is HandshakeException) return const UnavailableFailure();
      return const UnknownFailure();
  }
}
