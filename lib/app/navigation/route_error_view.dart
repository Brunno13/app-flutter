import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Explicit error page for locations that match no public route.
class RouteErrorView extends StatelessWidget {
  const RouteErrorView({required this.homePath, super.key});

  final String homePath;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: DsAppBar(title: l10n.routeNotFoundTitle),
      body: AppContent(
        narrow: true,
        centered: true,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: DsIconBox.hero(
                icon: Icons.explore_off_outlined,
                tone: DsIconBoxTone.neutral,
                muted: true,
              ),
            ),
            const SizedBox(height: DsSpacing.s4),
            Text(
              l10n.routeNotFoundMessage,
              textAlign: TextAlign.center,
              style: typography.bodyMd.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: DsSpacing.s6),
            DsButton(
              label: l10n.routeNotFoundGoHome,
              variant: DsButtonVariant.primary,
              fullWidth: true,
              onPressed: () => context.go(homePath),
            ),
          ],
        ),
      ),
    );
  }
}
