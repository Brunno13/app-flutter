import 'package:objectbox/objectbox.dart';

/// ObjectBox row of the biometric unlock preference. Holds the deployment
/// scope, the account identity and the choice only — never tokens,
/// passwords or biometric material, as the task requires.
@Entity()
class BiometricUnlockPreferenceEntity {
  @Id()
  int id;
  String scope;
  String userId;
  bool enabled;

  BiometricUnlockPreferenceEntity({
    this.id = 0,
    required this.scope,
    required this.userId,
    required this.enabled,
  });
}
