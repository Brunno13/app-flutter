import 'package:app_flutter/app/navigation/app_router.dart';
import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:go_router/go_router.dart';

class App extends StatefulWidget {
  const App({required this.themeViewModel, super.key});

  final ThemeViewModel themeViewModel;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  GoRouter? _router;

  Widget _buildHome(BuildContext context) {
    return Observer(
      builder: (_) => HomeView(
        isDarkMode: widget.themeViewModel.themeMode == ThemeMode.dark,
        onDarkModeChanged: widget.themeViewModel.setDarkMode,
      ),
    );
  }

  @override
  void dispose() {
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router ??= createAppRouter(homeBuilder: _buildHome);

    return Observer(
      builder: (_) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: widget.themeViewModel.themeMode,
        routerConfig: router,
      ),
    );
  }
}
