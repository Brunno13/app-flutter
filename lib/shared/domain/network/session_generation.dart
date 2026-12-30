/// A rotation changes the credential but preserves the account and session.
final class SessionGeneration {
  const SessionGeneration._(this.userId, this.sessionId);
  final String userId;
  final String? sessionId;

  static SessionGeneration? capture(
    String? userId,
    String? sessionId,
    String? credentialHolder,
  ) {
    if (userId == null || credentialHolder != userId) return null;
    return SessionGeneration._(userId, sessionId);
  }

  bool matches(SessionGeneration? current) =>
      userId == current?.userId && sessionId == current?.sessionId;
}
