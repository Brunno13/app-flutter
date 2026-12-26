import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Minimal, domain-neutral landing screen matching Doop Flow 2 (`App · Início`).
class HomeView extends StatelessWidget {
  const HomeView({required this.userName, super.key});

  final String userName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    return AppContent(
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.homeGreeting(userName),
            textAlign: TextAlign.center,
            style: typography.headlineLg.copyWith(color: colors.textPrimary),
          ),
          SizedBox(height: layout.gapSm),
          Text(
            l10n.homeSubtitle,
            textAlign: TextAlign.center,
            style: typography.bodySm.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
