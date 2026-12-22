/// Receives server-confirmed display updates for the signed-in account.
///
/// The composition root implements this port over a listenable owned by
/// the app layer, so every screen greets with the latest confirmed name.
/// Pure Dart: the profile feature never imports the app layer, and the
/// sink never receives credentials — only the display name.
abstract interface class ProfileDisplayNameSink {
  /// Announces the server-confirmed display name of the current account.
  void accept(String name);
}
