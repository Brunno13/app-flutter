/// Active device session returned by `GET /auth/sessions`.
///
/// Pure Dart domain model: carries no HTTP, JSON or storage concerns.
class ActiveSession {
  const ActiveSession({
    required this.id,
    required this.current,
    required this.userAgent,
    required this.ipAddress,
    required this.createdAt,
    required this.lastUsedAt,
    required this.expiresAt,
  });

  /// Canonical textual UUID of the session.
  final String id;

  /// True when this session matches the Bearer credential of the request.
  final bool current;

  /// Sanitized user-agent string, or null for legacy sessions.
  final String? userAgent;

  /// Peer IP address reported by the server, or null when unavailable.
  final String? ipAddress;

  /// UTC creation instant.
  final DateTime createdAt;

  /// UTC last-activity instant (used to order sessions newest first).
  final DateTime lastUsedAt;

  /// UTC absolute expiry instant.
  final DateTime expiresAt;
}
