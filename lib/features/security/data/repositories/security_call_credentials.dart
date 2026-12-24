/// Bearer credential and holder identity for security account calls.
///
/// Data-layer port implemented by the composition root over the auth
/// adapter, mirroring `ProfileCallCredentials`. Tokens stay inside Data
/// and are never cached or logged.
abstract interface class SecurityCallCredentials {
  /// The access token of the current session, or null while anonymous.
  String? get accessToken;

  /// Holder identity (textual UUID) of the current session, or null while
  /// anonymous.
  String? get userId;
}
