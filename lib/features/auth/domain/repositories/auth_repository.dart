import '../models/auth_session.dart';

/// Outcome of restoring a persisted session at startup.
///
/// The app starts unauthenticated in every outcome; only [restored] holds a
/// confirmed session. [unconfirmed] keeps any usable candidate private so
/// a later start can retry, while [needsLogin] means the record is gone or
/// unusable.
enum RestoreOutcome {
  /// The server confirmed the persisted identity; the session is current.
  restored,

  /// No usable record: missing, corrupted or beyond the renewal window.
  /// A new login is required.
  needsLogin,

  /// The record could not be checked (storage read or the identity query
  /// was unavailable). Identity stays unconfirmed and no automatic retry
  /// is scheduled.
  unconfirmed,
}

/// A remote result does not imply that local storage was erased.
enum Revocation { confirmed, unconfirmed, notApplicable }

/// Blocked records remain in secure storage behind a persistent marker.
enum LocalCleanup { cleared, blocked, failed }

class LogoutOutcome {
  const LogoutOutcome(this.remote, this.local, {this.profileCleared = true});

  final Revocation remote;
  final LocalCleanup local;
  final bool profileCleared;

  @override
  bool operator ==(Object other) =>
      other is LogoutOutcome &&
      other.remote == remote &&
      other.local == local &&
      other.profileCleared == profileCleared;

  @override
  int get hashCode => Object.hash(remote, local, profileCleared);

  static const revoked = LogoutOutcome(
    Revocation.confirmed,
    LocalCleanup.cleared,
  );
  static const unconfirmed = LogoutOutcome(
    Revocation.unconfirmed,
    LocalCleanup.cleared,
  );
}

/// Authentication contract against the published session API.
///
/// Pure Dart: implementations live in the Data layer and must never leak
/// the client, the endpoint, raw headers or server messages through this
/// contract. Failures surface as AuthFailure values (see the errors
/// directory). The credentials never appear in this interface: callers
/// observe the session state and the adapter owns the credential pair.
abstract interface class AuthRepository {
  /// Latest session snapshot. Check its validity before accessing local
  /// data.
  AuthSession? get currentSession;

  /// Emits the current session and every subsequent change.
  ///
  /// A `null` emission means anonymous. Each new listener receives the
  /// current value before the changes, so a late subscriber never misses
  /// the state it subscribes to.
  Stream<AuthSession?> watchSession();

  /// Authenticates with [email] and [password] exactly as provided.
  ///
  /// On success the full session record is persisted through secure
  /// storage before the session becomes current. Blank credentials — empty
  /// or whitespace-only — are rejected locally without contacting the
  /// server. Every predicted outcome throws an AuthFailure.
  Future<AuthSession> login({required String email, required String password});

  /// Restores the persisted session at startup. Idempotent when already
  /// active in memory. This is not a remote revalidation operation.
  ///
  /// Verifies the stored identity against the server: with a valid access
  /// it confirms the session; with an expired access and an eligible
  /// renewal it exchanges once and then confirms. Divergence invalidates
  /// the state, an unavailable check keeps the identity unconfirmed. The
  /// outcome never throws.
  Future<RestoreOutcome> restore();

  /// Requests one renewal of the current session.
  ///
  /// Concurrent requests share a single exchange. Returns the renewed
  /// session, or `null` when the session ended (renewal not eligible,
  /// rejected or lost): the local state is then cleared and a new login
  /// is required. The single-use token is never resent.
  Future<AuthSession?> renew();

  /// Closes memory immediately and attempts both cleanup and revocation.
  /// Only a 204 confirms remote revocation. Never retry with a saved token.
  Future<LogoutOutcome> logout();
}
