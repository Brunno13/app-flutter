/// Per-call credential bridge wired in the composition root so the menu
/// repository reads the active access token without exposing it through
/// repository contracts.
abstract interface class MenuCallCredentials {
  String? get accessToken;
  String? get userId;
}
