import 'package:app_flutter/shared/domain/network/renewal_outcome.dart';

import '../models/auth_session.dart';

/// Local hydration and remote confirmation are separate operations.
/// An unconfirmed remote check can leave an eligible local session active.
enum RestoreOutcome {
  /// Local hydration succeeded, or the requested remote check succeeded.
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

  /// Hydrates a persisted session from local secure storage without network
  /// I/O so the app can render immediately and operate offline with locally
  /// stored non-sensitive data.
  ///
  /// Returns [RestoreOutcome.restored] when a structurally valid record
  /// inside its renewal window (`isRenewableAt(now)`) was published locally,
  /// [RestoreOutcome.needsLogin] when missing, corrupted or expired beyond
  /// the renewal window, or [RestoreOutcome.unconfirmed] when secure storage
  /// itself could not be read.
  Future<RestoreOutcome> restoreLocal();

  /// Restores or confirms the persisted session against the server.
  /// Idempotent when already remotely confirmed and active in memory.
  ///
  /// Verifies the stored identity against the server: with a valid access
  /// it confirms the session; with an expired access and an eligible
  /// renewal it exchanges once and then confirms. Pre-transmission network
  /// failures keep the local record (and any locally hydrated session)
  /// intact and return [RestoreOutcome.unconfirmed]; server rejections,
  /// identity divergence or uncertain post-transmission refresh failures
  /// discard the session and return [RestoreOutcome.needsLogin]. The
  /// outcome never throws.
  Future<RestoreOutcome> restore();

  /// Concurrent callers join the same operation. Offline means the record
  /// remains eligible. A superseded caller must leave the new session alone.
  Future<RenewalOutcome> renew();

  /// Closes memory immediately and attempts both cleanup and revocation.
  /// Only a 204 confirms remote revocation. Never retry with a saved token.
  Future<LogoutOutcome> logout();
}
