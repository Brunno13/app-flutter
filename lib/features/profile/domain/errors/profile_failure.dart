/// Profile failures exposed to callers without server details.
///
/// The hierarchy is sealed so callers must handle every case. Server
/// messages, raw headers and response bodies never travel through these
/// types; the UI is oriented by the failure kind alone.
sealed class ProfileFailure implements Exception {
  const ProfileFailure();
}

/// The name was rejected (HTTP 400), including values rejected locally
/// before reaching the server: empty after trimming or longer than 100
/// characters.
final class InvalidNameFailure extends ProfileFailure {
  const InvalidNameFailure();

  @override
  String toString() => 'InvalidNameFailure';
}

/// The image was rejected (HTTP 400, "Invalid avatar image") or could not
/// be converted into a valid static PNG before the upload.
final class InvalidImageFailure extends ProfileFailure {
  const InvalidImageFailure();

  @override
  String toString() => 'InvalidImageFailure';
}

/// The image exceeded the allowed limits (HTTP 413): more than 2 MiB of
/// image or more than 3 MiB of framed request. The previous photo stays.
final class ImageTooLargeFailure extends ProfileFailure {
  const ImageTooLargeFailure();

  @override
  String toString() => 'ImageTooLargeFailure';
}

/// A concurrent write changed the profile (HTTP 409). The caller reloads
/// the profile and lets the user try again.
final class ConflictFailure extends ProfileFailure {
  const ConflictFailure();

  @override
  String toString() => 'ConflictFailure';
}

/// The access token was rejected (HTTP 401) even after one serialized
/// renewal: the session needs a new sign-in. Writes are never repeated
/// automatically after this failure.
final class UnauthorizedFailure extends ProfileFailure {
  const UnauthorizedFailure();

  @override
  String toString() => 'UnauthorizedFailure';
}

/// A write received HTTP 401 and the session was renewed successfully, but
/// the write was not repeated automatically. The user can retry safely.
final class SessionRenewedRetryFailure extends ProfileFailure {
  const SessionRenewedRetryFailure();

  @override
  String toString() => 'SessionRenewedRetryFailure';
}

/// The server no longer knows the account (HTTP 404 on the profile
/// routes): the session identity no longer matches the server state.
final class AccountMissingFailure extends ProfileFailure {
  const AccountMissingFailure();

  @override
  String toString() => 'AccountMissingFailure';
}

/// The avatar storage is disabled or unavailable (HTTP 503). Name editing
/// stays available and the local placeholder remains; the session is not
/// blocked by this failure.
final class StorageUnavailableFailure extends ProfileFailure {
  const StorageUnavailableFailure();

  @override
  String toString() => 'StorageUnavailableFailure';
}

/// The server failed to process the operation (HTTP 500). The confirmed
/// photo and name stay displayed.
final class ServiceUnavailableFailure extends ProfileFailure {
  const ServiceUnavailableFailure();

  @override
  String toString() => 'ServiceUnavailableFailure';
}

/// The server could not be reached: no connectivity, refused connection,
/// DNS failure or TLS verification failure. Transport security is never
/// downgraded, so certificate failures land here.
final class ConnectionFailedFailure extends ProfileFailure {
  const ConnectionFailedFailure();

  @override
  String toString() => 'ConnectionFailedFailure';
}

/// The request exceeded its time budget.
final class TimedOutFailure extends ProfileFailure {
  const TimedOutFailure();

  @override
  String toString() => 'TimedOutFailure';
}

/// The request was cancelled, including a response that arrived after the
/// session or the account generation changed.
final class CancelledFailure extends ProfileFailure {
  const CancelledFailure();

  @override
  String toString() => 'CancelledFailure';
}

/// Any other outcome: a malformed payload, an unexpected status or an
/// unknown transport failure. No underlying details are carried.
final class UnexpectedResponseFailure extends ProfileFailure {
  const UnexpectedResponseFailure();

  @override
  String toString() => 'UnexpectedResponseFailure';
}

/// The server replied, but the local snapshot could not be synchronized.
/// Recovery must reload the profile without repeating the mutation.
final class ProfileSyncFailure extends ProfileFailure {
  const ProfileSyncFailure();
}

/// Returns `true` when [failure] indicates the backend service did not respond.
bool isProfileServiceUnavailableFailure(ProfileFailure? failure) =>
    failure is ServiceUnavailableFailure ||
    failure is ConnectionFailedFailure ||
    failure is TimedOutFailure;
