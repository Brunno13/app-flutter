import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Explicit error page for locations that match no public route.
class RouteErrorView extends StatelessWidget {
  const RouteErrorView({required this.homePath, super.key});

  final String homePath;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.routeNotFoundTitle)),
      body: AppContent(
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppMessage(l10n.routeNotFoundMessage),
            FilledButton(
              onPressed: () => context.go(homePath),
              child: Text(l10n.routeNotFoundGoHome),
            ),
          ],
        ),
      ),
    );
  }
}
