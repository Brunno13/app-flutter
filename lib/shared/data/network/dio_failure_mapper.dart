import 'dart:io' show HandshakeException;

import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:dio/dio.dart';

/// Maps a Dio failure onto the domain [NetworkFailure] contract.
///
/// The mapping is total and carries no URLs, headers or bodies: TLS
/// verification failures become [UnavailableFailure] so callers fail closed
/// instead of downgrading transport security.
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
      return statusCode == null
          ? const UnknownFailure()
          : HttpFailure(statusCode);
    case DioExceptionType.unknown:
      // The native adapter wraps TLS negotiation failures as unknown.
      if (error.error is HandshakeException) return const UnavailableFailure();
      return const UnknownFailure();
  }
}
