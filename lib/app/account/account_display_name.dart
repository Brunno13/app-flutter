import 'package:app_flutter/features/profile/profile.dart';
import 'package:flutter/foundation.dart';

/// Display-name bridge owned by the application.
///
/// The profile view-model announces every confirmed name through the
/// [ProfileDisplayNameSink] port; the home screen listens to this instance
/// and shows the confirmed name instead of the name frozen in the session.
/// Session boundaries seed the bridge with the session user name, so a new
/// account never shows the previous account's name. The bridge carries
/// display data only — never credentials, photos or tokens.
class AccountDisplayName extends ChangeNotifier
    implements ProfileDisplayNameSink {
  String? _name;

  /// The most recent confirmed display name, or null before the first
  /// confirmation of the current account.
  String? get name => _name;

  /// Announces a confirmed display name (port implementation).
  @override
  void accept(String name) => syncFrom(name);

  /// Seeds or updates the display name; `null` clears it at a session
  /// boundary. Listeners are notified only on an actual change.
  void syncFrom(String? name) {
    if (_name == name) return;
    _name = name;
    notifyListeners();
  }
}
