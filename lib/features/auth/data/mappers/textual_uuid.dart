/// Canonical textual UUID accepted by the session contract.
///
/// The server identifies users and sessions with textual UUIDs; they stay
/// strings everywhere and are never parsed into numeric types.
abstract final class TextualUuid {
  static final RegExp pattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool isValid(String value) => pattern.hasMatch(value);
}
