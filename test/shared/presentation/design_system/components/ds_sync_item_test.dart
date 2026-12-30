import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: mode,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('renders featured, pending, syncing, error and offline states', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        DsSyncItem(
          title: 'Configurações do app',
          scope: 'Menu, perfil e preferências',
          featured: true,
          featuredLabel: 'Principal',
          pendingLabel: 'Pendente',
          errorLabel: 'Falha ao sincronizar',
          syncingLabel: 'Sincronizando...',
          timestamp: 'Sincronizado: 30/12/2026 · 12:40',
          status: DsSyncItemStatus.pending,
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.text('Menu, perfil e preferências'), findsOneWidget);
    await tester.tap(find.byType(DsSyncItem));
    expect(taps, 1);

    // Syncing disables tap and shows spinner + inline label.
    await tester.pumpWidget(
      _wrap(
        DsSyncItem(
          title: 'Configurações do app',
          featured: true,
          featuredLabel: 'Principal',
          syncingLabel: 'Sincronizando...',
          timestamp: 'Sincronizado: 30/12/2026 · 12:40',
          status: DsSyncItemStatus.syncing,
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.text('Sincronizando...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(DsSyncItem));
    expect(taps, 1);

    // Offline pending keeps badge and blocks taps.
    await tester.pumpWidget(
      _wrap(
        DsSyncItem(
          title: 'Tarefas agendadas',
          iconSlug: 'tasks',
          pendingLabel: 'Pendente',
          timestamp: 'Sincronizado: 30/12/2026 · 11:15',
          status: DsSyncItemStatus.offlinePending,
          onTap: () => taps++,
        ),
        mode: ThemeMode.dark,
      ),
    );
    expect(find.text('Pendente'), findsOneWidget);
    await tester.tap(find.byType(DsSyncItem));
    expect(taps, 1);

    // Error shows error badge alongside featured badge and retry hint.
    await tester.pumpWidget(
      _wrap(
        DsSyncItem(
          title: 'Configurações do app',
          featured: true,
          featuredLabel: 'Principal',
          errorLabel: 'Falha ao sincronizar',
          timestamp: 'Toque para tentar novamente.',
          status: DsSyncItemStatus.error,
          onTap: () => taps++,
        ),
        mode: ThemeMode.dark,
      ),
    );
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Falha ao sincronizar'), findsOneWidget);
    expect(find.text('Toque para tentar novamente.'), findsOneWidget);
    await tester.tap(find.byType(DsSyncItem));
    expect(taps, 2);
  });

  testWidgets('fits compact 320x540 viewport at 1.5x text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 540),
            textScaler: TextScaler.linear(1.5),
          ),
          child: const Scaffold(
            body: DsSyncItem(
              title: 'Configurações do app',
              scope: 'Menu, perfil e preferências',
              featured: true,
              featuredLabel: 'Principal',
              errorLabel: 'Falha ao sincronizar',
              timestamp: 'Toque para tentar novamente.',
              status: DsSyncItemStatus.error,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
