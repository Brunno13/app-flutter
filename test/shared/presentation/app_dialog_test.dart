import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('showAppNoticeDialog renders success in $themeMode', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppNoticeDialog(
                  context,
                  tone: AppDialogTone.success,
                  title: 'Password updated',
                  message: 'Other devices have been signed out.',
                  confirmLabel: 'OK',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(AppDialog), findsOneWidget);
      expect(find.text('Password updated'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
    });
  }

  testWidgets('showAppConfirmDialog returns true on confirm and false cancel', (
    tester,
  ) async {
    bool? lastResult;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                lastResult = await showAppConfirmDialog(
                  context,
                  tone: AppDialogTone.destructive,
                  title: 'Revoke session?',
                  message: 'This device will need to sign in again.',
                  confirmLabel: 'Confirm',
                  cancelLabel: 'Cancel',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(lastResult, isFalse);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(lastResult, isTrue);
  });

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'AppDialog does not overflow on compact 320x540 with 1.5x text scale in $themeMode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 540));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 540),
                textScaler: TextScaler.linear(1.5),
              ),
              child: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showAppConfirmDialog(
                      context,
                      tone: AppDialogTone.destructive,
                      title: 'Revoke all other sessions?',
                      message: 'All other devices will be signed out and will need to sign in again.',
                      confirmLabel: 'Confirm',
                      cancelLabel: 'Cancel',
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AppDialog), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
