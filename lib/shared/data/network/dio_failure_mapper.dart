import 'dart:convert';
import 'dart:io' show HandshakeException, SocketException;

import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:dio/dio.dart';

import 'retry_after.dart';

final RegExp _errorCodePattern = RegExp(r'^[A-Z0-9_]{1,64}$');
const int _maxErrorBodyBytes = 8192;

/// Maps a Dio failure onto the domain [NetworkFailure] contract.
///
/// The mapping is total and carries no URLs, headers or bodies; the only
/// server-derived values are the validated `Retry-After` duration and a
/// strict uppercase machine-readable `code` (e.g. `SESSION_REVOKED`) on
/// failed JSON responses, surfaced as typed options. TLS verification
/// failures become [UnavailableFailure] so callers fail closed instead of
/// downgrading transport security.
NetworkFailure mapDioFailure(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
      return const TimeoutFailure(beforeSend: true);
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const TimeoutFailure();
    case DioExceptionType.cancel:
      return const CancelledFailure();
    case DioExceptionType.connectionError:
      // Dio IO wraps openUrl socket failures and a lost response before
      // headers in the same category. Only the former precedes the upload.
      return UnavailableFailure(beforeSend: error.error is SocketException);
    // A certificate callback can also run after the response arrives.
    case DioExceptionType.badCertificate:
      return const UnavailableFailure();
    case DioExceptionType.badResponse:
      final statusCode = error.response?.statusCode;
      if (statusCode == null) return const UnknownFailure();
      final shouldExtractCode =
          statusCode == 401 || statusCode == 403 || statusCode == 429;
      return HttpFailure(
        statusCode,
        retryAfter: parseRetryAfter(error.response?.headers['retry-after']),
        errorCode: shouldExtractCode ? _extractErrorCode(error.response) : null,
      );
    case DioExceptionType.unknown:
      // The native adapter wraps TLS negotiation failures as unknown.
      if (error.error is HandshakeException) {
        return const UnavailableFailure(beforeSend: true);
      }
      return const UnknownFailure();
  }
}

/// Defensively extracts the machine-readable `code` field from a JSON error
/// payload, tolerating empty, binary, plain-text or malformed bodies.
String? _extractErrorCode(Response<dynamic>? response) {
  final raw = response?.data;
  if (raw == null) return null;
  try {
    final Object? decoded;
    if (raw is Map<Object?, Object?>) {
      decoded = raw;
    } else if (raw is String) {
      if (raw.isEmpty || raw.length > _maxErrorBodyBytes) return null;
      decoded = jsonDecode(raw);
    } else if (raw is List<int>) {
      if (raw.isEmpty || raw.length > _maxErrorBodyBytes) return null;
      decoded = jsonDecode(utf8.decode(raw, allowMalformed: false));
    } else {
      return null;
    }
    if (decoded is! Map<Object?, Object?>) return null;
    final code = decoded['code'];
    if (code is! String || !_errorCodePattern.hasMatch(code)) return null;
    return code;
  } on Object {
    return null;
  }
}
