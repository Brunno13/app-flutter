import '../models/auth_session.dart';

/// Authentication contract against the published login API.
///
/// Pure Dart: implementations live in the Data layer and must never leak
/// the client, the endpoint, raw headers or server messages through this
/// contract. Failures surface as AuthFailure values (see the errors
/// directory). The access credential never appears in this interface:
/// callers observe the session state and the adapter owns the credential.
abstract interface class AuthRepository {
  /// Latest session snapshot. Check its validity before accessing local data.
  AuthSession? get currentSession;

  /// Emits the current session and every subsequent change.
  ///
  /// A `null` emission means anonymous. Each new listener receives the
  /// current value before the changes, so a late subscriber never misses
  /// the state it subscribes to.
  Stream<AuthSession?> watchSession();

  /// Authenticates with [email] and [password] exactly as provided.
  ///
  /// On success the session becomes current and is emitted. Blank
  /// credentials — empty or whitespace-only — are rejected locally
  /// without contacting the server. Every predicted outcome throws an
  /// AuthFailure.
  Future<AuthSession> login({required String email, required String password});

  /// Ends the local session and clears the credential from memory.
  ///
  /// The published API offers no server-side revocation: a previously
  /// issued JWT may stay valid until it expires.
  Future<void> logout();
}
