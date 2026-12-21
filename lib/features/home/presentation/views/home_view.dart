import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';

class HomeView extends StatelessWidget {
  const HomeView({required this.userName, super.key});

  final String userName;

  @override
  Widget build(BuildContext context) => AppContent(
    builder: (context, _) => Text(
      AppLocalizations.of(context)!.homeGreeting(userName),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall,
    ),
  );
}
