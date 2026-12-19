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
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'This page is unavailable.',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go(homePath),
                child: const Text('Go home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
