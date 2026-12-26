import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Shared email format validation pattern for local auth example forms.
final RegExp authEmailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Minimal frameless back button positioned in the top-left SafeArea for
/// secondary auth screens (`Create Account` and `Reset Password`) per Doop.
class AuthBackHeader extends StatelessWidget {
  const AuthBackHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: DsSpacing.s2, top: DsSpacing.s1),
        child: DsIconButton(
          icon: Icons.chevron_left,
          semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
          size: DsIconButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}
