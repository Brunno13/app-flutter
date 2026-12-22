/// Bearer credential and holder identity for profile calls.
///
/// Data-layer port implemented by the composition root over the auth
/// adapter, following the [AuthSessionRecordStore] precedent: a contract
/// that lives in Data and never travels through the pure-Dart Domain. The
/// token is read per call and is never cached by the profile feature,
/// never logged and never reachable through a resolved session; the
/// transport pins the destination, so the credential can only be sent to
/// the configured same-API endpoint.
abstract interface class ProfileCallCredentials {
  /// The access token of the current session, or null while anonymous.
  String? get accessToken;

  /// Holder identity (textual UUID) of the current session, or null while
  /// anonymous.
  String? get userId;
}
