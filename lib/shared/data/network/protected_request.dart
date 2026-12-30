import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart';
import 'package:app_flutter/shared/domain/network/renewal_outcome.dart';

Map<String, String> protectedHeaders(
  String token, {
  String? accept,
  String? contentType,
}) {
  final headers = <String, String>{
    'Accept': accept ?? 'application/json',
    'Cache-Control': 'no-store',
    'Pragma': 'no-cache',
    'Authorization': 'Bearer $token',
  };
  if (contentType != null) headers['Content-Type'] = contentType;
  return headers;
}

/// The session recovered but only the user may repeat this mutation.
final class ManualRetryRequired implements Exception {
  const ManualRetryRequired();
}

/// Send with a per-call credential snapshot. The session owner serializes
/// renewal. A late 401 for a replaced access uses the successor directly.
/// Session, language and request guards remain owned by the caller.
Future<HttpResponse> sendProtected({
  required HttpMethod method,
  required String? Function() accessToken,
  required void Function() checkCurrent,
  required Future<RenewalOutcome> Function() renew,
  required Future<HttpResponse> Function(String token) send,
  Future<void> Function(String token)? beforeRenewal,
}) async {
  checkCurrent();
  final sent = accessToken();
  if (sent == null) throw const HttpFailure(401);
  try {
    return await send(sent);
  } on HttpFailure catch (failure) {
    if (failure.statusCode != 401) rethrow;
    // The transport can already have closed the revoked session.
    if (failure.isSessionRevoked && accessToken() == null) rethrow;
    checkCurrent();
    if (failure.isSessionRevoked) {
      if (accessToken() != sent) throw const CancelledFailure();
      rethrow;
    }
  }

  if (accessToken() == sent && beforeRenewal != null) {
    try {
      await beforeRenewal(sent);
    } on HttpFailure {
      checkCurrent();
      if (accessToken() != sent) throw const CancelledFailure();
      rethrow;
    }
    checkCurrent();
  }
  if (accessToken() == sent) {
    final result = await renew();
    checkCurrent();
    switch (result) {
      case RenewalOutcome.offline:
        throw const UnavailableFailure();
      case RenewalOutcome.ended:
        throw const HttpFailure(401);
      case RenewalOutcome.superseded:
        throw const CancelledFailure();
      case RenewalOutcome.renewed:
        break;
    }
  }
  final successor = accessToken();
  if (successor == null) throw const HttpFailure(401);
  if (method != HttpMethod.get) throw const ManualRetryRequired();
  // Deliberately outside the catch above. Never recurse on a second 401.
  try {
    return await send(successor);
  } on HttpFailure catch (failure) {
    if (failure.isSessionRevoked && accessToken() == null) rethrow;
    checkCurrent();
    if (failure.statusCode == 401 && accessToken() != successor) {
      throw const CancelledFailure();
    }
    rethrow;
  }
}
