import 'http_request.dart';
import 'http_response.dart';
import 'network_failure.dart';

/// Outbound HTTP port.
///
/// Pure Dart: implementations live in Data (a Dio adapter) and must never
/// leak client types, the configured URL, headers or failed-response bodies
/// through this contract. Failures surface as [NetworkFailure] values.
///
/// Implementations are owned by the composition root as singletons, disposed
/// with the container, and serve one Dart isolate.
abstract interface class HttpTransport {
  /// Sends [request] and returns the successful (2xx) response.
  ///
  /// Throws [NetworkFailure] for timeouts, cancellation, unreachable servers,
  /// TLS failures and non-2xx statuses. Invalid requests throw
  /// [ArgumentError]; calls after [dispose] throw [StateError].
  Future<HttpResponse> send(HttpRequest request);

  /// Releases client resources. Idempotent; later [send] calls fail.
  void dispose();
}
