import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: mode,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  test(
    'dsFeatureIconForSlug maps all 8 canonical slugs plus neutral fallback',
    () {
      expect(dsFeatureIconForSlug('tasks'), Icons.check_box_outlined);
      expect(dsFeatureIconForSlug('calendar'), Icons.calendar_today_outlined);
      expect(dsFeatureIconForSlug('inbox'), Icons.inbox_outlined);
      expect(dsFeatureIconForSlug('folder'), Icons.folder_outlined);
      expect(dsFeatureIconForSlug('chart'), Icons.bar_chart_rounded);
      expect(dsFeatureIconForSlug('bell'), Icons.notifications_outlined);
      expect(dsFeatureIconForSlug('clock'), Icons.schedule_outlined);
      expect(dsFeatureIconForSlug('help'), Icons.help_outline_rounded);
      expect(
        dsFeatureIconForSlug('unknown-future-slug'),
        Icons.widgets_outlined,
      );
      expect(dsFeatureIconForSlug(null), Icons.widgets_outlined);
    },
  );

  testWidgets(
    'DsFeatureWidgetCard renders standard, loading and error states',
    (tester) async {
      var actions = 0;
      var retries = 0;

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                DsFeatureWidgetCard(
                  title: 'Tasks',
                  icon: dsFeatureIconForSlug('tasks'),
                  actionLabel: 'View all',
                  onAction: () => actions++,
                  body: const Text('3 due today'),
                ),
                const DsFeatureWidgetCard(
                  title: 'Requests',
                  state: DsFeatureWidgetState.loading,
                ),
                DsFeatureWidgetCard(
                  title: 'Reports',
                  icon: dsFeatureIconForSlug('chart'),
                  state: DsFeatureWidgetState.error,
                  errorMessage: 'Unavailable',
                  retryLabel: 'Retry',
                  onRetry: () => retries++,
                ),
                const DsNavMenuIcon(color: Colors.blue),
              ],
            ),
          ),
          mode: ThemeMode.dark,
        ),
      );

      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('3 due today'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.byType(DsNavMenuIcon), findsOneWidget);

      await tester.tap(find.text('View all'));
      await tester.tap(find.text('Retry'));
      expect(actions, 1);
      expect(retries, 1);
    },
  );

  testWidgets(
    'widget card actions fit a compact screen and have accessible targets',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final font = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter-Medium.ttf'));
      await tester.runAsync(font.load);
      const label = 'Ver todas as tarefas agendadas hoje';
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.all(16),
              child: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: Column(
                  children: [
                    DsFeatureWidgetCard(
                      title: 'Tarefas',
                      actionLabel: label,
                      onAction: () {},
                    ),
                    DsFeatureWidgetCard(
                      title: 'Agenda',
                      state: DsFeatureWidgetState.error,
                      errorMessage: 'Não foi possível atualizar este resumo.',
                      retryLabel: 'Tentar',
                      onRetry: () {},
                    ),
                  ],
                ),
              ),
            ),
            mode: mode,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final action in [label, 'Tentar']) {
          final target = find.ancestor(
            of: find.text(action),
            matching: find.byType(InkWell),
          );
          expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
          expect(tester.getSize(target).width, greaterThanOrEqualTo(44));
        }
      }
    },
  );

  testWidgets('DsFeatureWidgetCard disables retry tap while isRetrying', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      _wrap(
        DsFeatureWidgetCard(
          title: 'Reports',
          state: DsFeatureWidgetState.error,
          errorMessage: 'Unavailable',
          retryLabel: 'Retry',
          isRetrying: true,
          onRetry: () => retries++,
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 0);
  });
}
