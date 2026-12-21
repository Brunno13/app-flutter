import 'package:objectbox/objectbox.dart';

@Entity()
class ThemePreferenceEntity {
  @Id()
  int id;
  String scope;
  String userId;
  String choice;

  ThemePreferenceEntity({
    this.id = 0,
    required this.scope,
    required this.userId,
    required this.choice,
  });
}
