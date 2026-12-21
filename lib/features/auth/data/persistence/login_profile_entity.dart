import 'package:objectbox/objectbox.dart';

/// ObjectBox entity caching the display data of the signed-in account.
///
/// Storage detail owned by the auth Data layer: only the fields the screens
/// need to greet and identify the account are stored, scoped to one
/// environment and API base URL. Secrets never enter this entity — the
/// knowledge base forbids tokens and passwords in ObjectBox, and the
/// credential pair stays in secure storage.
@Entity()
class LoginProfileEntity {
  @Id()
  int id = 0;

  /// Isolation scope: environment and normalized API base URL.
  String scope = '';

  /// Server-side identifier (textual UUID) of the cached account.
  String userId = '';

  String name = '';
  String email = '';

  LoginProfileEntity({
    this.id = 0,
    this.scope = '',
    this.userId = '',
    this.name = '',
    this.email = '',
  });
}
