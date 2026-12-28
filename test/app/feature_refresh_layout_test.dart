import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final isMenu in [false, true]) {
    testWidgets(
      'iOS keeps the ${isMenu ? 'Menu' : 'Home'} header fixed during pull-to-refresh',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(402, 874));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var refreshes = 0;
        Future<void> refresh() async {
          refreshes++;
        }

        const groups = [
          MenuGroup(
            id: 'daily',
            title: 'Dia a dia',
            order: 1,
            items: [
              MenuItem(
                featureId: 'tasks',
                icon: 'tasks',
                title: 'Tarefas agendadas',
                description: 'Lembretes e rotina diária',
                order: 1,
              ),
            ],
          ),
        ];
        final view = isMenu
            ? MenuView(
                catalog: MenuCatalog(
                  generatedAt: DateTime.utc(2026, 12, 28),
                  groups: groups,
                ),
                filteredGroups: groups,
                isLoading: false,
                failure: null,
                searchQuery: '',
                onSearchChanged: (_) {},
                onClearSearch: () {},
                onRetry: () {},
                onRefresh: refresh,
              )
            : HomeView(
                userName: 'Agente de Teste',
                now: DateTime(2026, 12, 28),
                feed: HomeFeed(
                  generatedAt: DateTime.utc(2026, 12, 28),
                  widgets: const [
                    HomeWidget(
                      featureId: 'tasks',
                      icon: 'tasks',
                      title: 'Tarefas agendadas',
                      order: 1,
                      status: HomeWidgetStatus.ok,
                      schemaVersion: 1,
                      badgeCount: 3,
                      summary: {'todayCount': 3},
                    ),
                  ],
                ),
                onRefresh: refresh,
              );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
            locale: const Locale('pt'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.only(top: 62),
                child: view,
              ),
              bottomNavigationBar: const SizedBox(height: 64),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final viewport = find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(SingleChildScrollView),
        );
        final title = find.text(isMenu ? 'Menu' : 'Olá, Agente de Teste');
        final headerControl = isMenu
            ? find.byType(TextField)
            : find.text('RESUMO');
        final titleBefore = tester.getRect(title);
        final controlBefore = tester.getRect(headerControl);
        final lastLine = find.text(
          isMenu
              ? 'Lembretes e rotina diária'
              : 'Nenhuma prévia disponível para este resumo.',
        );
        final startingLine = tester.getRect(lastLine);
        final start = Offset(
          tester.getCenter(viewport).dx,
          tester.getRect(viewport).top + 38,
        );
        final gesture = await tester.startGesture(start);
        await gesture.moveBy(const Offset(0, 25));
        await gesture.moveBy(const Offset(0, 180));
        await tester.pump();

        final pulledLine = tester.getRect(lastLine);
        final bounds = tester.getRect(viewport);
        expect(pulledLine.top, greaterThan(startingLine.top));
        expect(tester.getRect(title), titleBefore);
        expect(tester.getRect(headerControl), controlBefore);
        expect(
          pulledLine.bottom,
          lessThanOrEqualTo(bounds.bottom),
          reason: 'The short list must render its last line while the drag is held.',
        );
        await gesture.up();
        await tester.pumpAndSettle();
        expect(refreshes, 1);
      },
    );
  }
}
