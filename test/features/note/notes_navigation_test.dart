import 'dart:io';

import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/load_objectbox_library.dart';

void main() {
  loadObjectBoxLibraryForTests();

  testWidgets('Home opens real notes, observes writes and reloads on return', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('notes_navigation');
    final container = GetIt.asNewInstance();
    addTearDown(() async {
      await container.reset();
      directory.deleteSync(recursive: true);
    });
    await configureDependencies(
      container,
      environment: AppEnvironment.staging,
      objectBoxDirectory: directory.path,
    );
    final models = <NotesViewModel>[];
    await tester.pumpWidget(
      App(
        themeViewModel: container<ThemeViewModel>(),
        createNotesViewModel: () {
          final model = container<NotesViewModel>();
          models.add(model);
          return model;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(models, isEmpty);
    Future<void> open() async {
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
    }

    // ObjectBox notifications arrive on a native port outside the fake clock.
    Future<void> waitForText(String text) async {
      for (var i = 0; i < 100 && find.text(text).evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(find.text(text), findsOneWidget);
    }

    await open();
    await tester.tap(find.byType(FloatingActionButton));
    await waitForText('Note 1');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await open();
    expect(models, hasLength(2));
    await waitForText('Note 1');
    await tester.tap(find.byIcon(Icons.delete_outline));
    await waitForText('No notes yet');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(models.first.notes, hasLength(1));
    expect(models.last.notes, isEmpty);
  });
}
