import 'package:flutter/material.dart';

class HomeView extends StatelessWidget {
  const HomeView({required this.userName, super.key});

  final String userName;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Text(
          'Welcome, $userName!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    ),
  );
}
