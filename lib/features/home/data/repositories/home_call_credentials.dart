/// Per-call credential bridge wired in the composition root so the home
/// repository reads the active access token without exposing it through
/// repository contracts.
abstract interface class HomeCallCredentials {
  String? get accessToken;
  String? get userId;
}
