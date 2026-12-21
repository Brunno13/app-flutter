import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Explicit error page for locations that match no public route.
class RouteErrorView extends StatelessWidget {
  const RouteErrorView({required this.homePath, super.key});

  final String homePath;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: AppContent(
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppMessage('This page is unavailable.'),
            FilledButton(
              onPressed: () => context.go(homePath),
              child: const Text('Go home'),
            ),
          ],
        ),
      ),
    );
  }
}
