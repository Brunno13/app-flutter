import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _harness(Widget child, {ThemeMode mode = ThemeMode.light}) =>
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      themeAnimationDuration: Duration.zero,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('DS-2 Group 1 — DsButton', () {
    testWidgets('renders all variants and invokes onPressed when enabled', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final variant in DsButtonVariant.values)
                DsButton(
                  label: variant.name,
                  variant: variant,
                  onPressed: () => taps++,
                ),
            ],
          ),
        ),
      );

      for (final variant in DsButtonVariant.values) {
        await tester.tap(find.text(variant.name));
      }
      expect(taps, DsButtonVariant.values.length);
    });

    testWidgets('blocks taps when disabled or loading and renders spinner', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DsButton(label: 'Disabled', onPressed: null),
              DsButton(
                label: 'Saving',
                isLoading: true,
                fullWidth: true,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Disabled'));
      await tester.tap(find.text('Saving'));
      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('supports sm/md/lg sizes, icons, dark mode and 2x text scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _harness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final size in DsButtonSize.values)
                DsButton(
                  label: 'Action ${size.name}',
                  size: size,
                  leadingIcon: Icons.add,
                  trailingIcon: Icons.chevron_right,
                  onPressed: () {},
                ),
            ],
          ),
          mode: ThemeMode.dark,
        ),
      );

      expect(tester.takeException(), isNull);
      for (final size in DsButtonSize.values) {
        final rect = tester.getSize(
          find.ancestor(
            of: find.text('Action ${size.name}'),
            matching: find.byType(DsButton),
          ),
        );
        expect(rect.height, greaterThanOrEqualTo(48));
      }
    });
  });

  testWidgets('compact dialogs stack actions when labels need more space', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const confirm = 'Encerrar outras sessões';
    var confirmed = false;
    await tester.pumpWidget(
      _harness(
        DsDialog(
          title: 'Encerrar sessões?',
          message: 'Os outros dispositivos precisarão entrar novamente.',
          primaryLabel: confirm,
          onPrimary: () => confirmed = true,
          secondaryLabel: 'Cancelar',
          onSecondary: () {},
          tone: DsDialogTone.destructive,
        ),
        mode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();

    final primary = find.text(confirm);
    expect(
      tester.getCenter(primary).dy,
      greaterThan(tester.getCenter(find.text('Cancelar')).dy),
    );
    expect(
      tester.renderObject<RenderParagraph>(primary).didExceedMaxLines,
      isFalse,
    );
    await tester.tap(primary);
    expect(confirmed, isTrue);
    expect(tester.takeException(), isNull);
  });

  group('DS-2 Group 1 — DsIconButton', () {
    testWidgets(
      'enforces 48dp minimum touch target across sizes and handles selection/loading',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          _harness(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DsIconButton(
                  icon: Icons.add,
                  semanticLabel: 'Add item',
                  size: DsIconButtonSize.sm,
                  variant: DsIconButtonVariant.filled,
                  onPressed: () => taps++,
                ),
                DsIconButton(
                  icon: Icons.favorite_border,
                  semanticLabel: 'Favorite',
                  variant: DsIconButtonVariant.outline,
                  isSelected: true,
                  tooltip: 'Favorite',
                  onPressed: () => taps++,
                ),
                DsIconButton(
                  icon: Icons.delete_outline,
                  semanticLabel: 'Delete',
                  variant: DsIconButtonVariant.destructive,
                  isLoading: true,
                  onPressed: () => taps++,
                ),
                const DsIconButton(
                  icon: Icons.more_vert,
                  semanticLabel: 'More',
                  variant: DsIconButtonVariant.tonal,
                  onPressed: null,
                ),
              ],
            ),
            mode: ThemeMode.dark,
          ),
        );

        final smSize = tester.getSize(find.bySemanticsLabel('Add item'));
        expect(smSize.width, greaterThanOrEqualTo(48));
        expect(smSize.height, greaterThanOrEqualTo(48));

        await tester.tap(find.bySemanticsLabel('Add item'));
        await tester.tap(find.bySemanticsLabel('Favorite'));
        await tester.tap(find.bySemanticsLabel('Delete'));
        await tester.tap(find.bySemanticsLabel('More'));
        expect(taps, 2);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      },
    );
  });

  group(
    'DS-2 Group 1 — DsTextInput, DsPasswordInput, DsSearchInput, DsTextArea',
    () {
      testWidgets(
        'DsTextInput supports label, helper, error icon and clear button',
        (tester) async {
          final controller = TextEditingController(text: 'alex@example.org');
          addTearDown(controller.dispose);
          String? lastValue;

          await tester.pumpWidget(
            _harness(
              Padding(
                padding: const EdgeInsets.all(16),
                child: DsTextInput(
                  label: 'Email',
                  placeholder: 'you@example.org',
                  errorText: 'Invalid email address',
                  leadingIcon: Icons.mail_outline,
                  showClear: true,
                  clearTooltip: 'Clear email',
                  controller: controller,
                  onChanged: (value) => lastValue = value,
                ),
              ),
            ),
          );

          expect(find.text('Email'), findsOneWidget);
          expect(find.text('Invalid email address'), findsOneWidget);
          expect(find.byIcon(Icons.cancel_outlined), findsOneWidget);

          await tester.tap(find.bySemanticsLabel('Clear email'));
          await tester.pump();
          expect(controller.text, isEmpty);
          expect(lastValue, '');
        },
      );

      testWidgets(
        'DsPasswordInput obscures by default and toggles visibility',
        (tester) async {
          final controller = TextEditingController(text: 'secret-value');
          addTearDown(controller.dispose);

          await tester.pumpWidget(
            _harness(
              Padding(
                padding: const EdgeInsets.all(16),
                child: DsPasswordInput(
                  label: 'Password',
                  helperText: 'At least 15 characters',
                  helperTone: DsFieldHelperTone.success,
                  showPasswordTooltip: 'Show password',
                  hidePasswordTooltip: 'Hide password',
                  controller: controller,
                ),
              ),
              mode: ThemeMode.dark,
            ),
          );

          TextField field() => tester.widget<TextField>(find.byType(TextField));
          expect(field().obscureText, isTrue);
          expect(field().enableSuggestions, isFalse);
          expect(field().autocorrect, isFalse);

          await tester.tap(find.bySemanticsLabel('Show password'));
          await tester.pump();
          expect(field().obscureText, isFalse);

          await tester.tap(find.bySemanticsLabel('Hide password'));
          await tester.pump();
          expect(field().obscureText, isTrue);
        },
      );

      testWidgets('DsSearchInput clears query and respects disabled state', (
        tester,
      ) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        var cleared = false;

        await tester.pumpWidget(
          _harness(
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DsSearchInput(
                    placeholder: 'Search sessions',
                    clearTooltip: 'Clear search',
                    controller: controller,
                    onClear: () => cleared = true,
                  ),
                  const SizedBox(height: 12),
                  const DsSearchInput(
                    placeholder: 'Search unavailable',
                    enabled: false,
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField).first, 'iPhone');
        await tester.pump();
        expect(find.bySemanticsLabel('Clear search'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Clear search'));
        await tester.pump();
        expect(controller.text, isEmpty);
        expect(cleared, isTrue);
      });

      testWidgets(
        'DsTextArea renders multi-line box, helper/error and live counter',
        (tester) async {
          final controller = TextEditingController();
          addTearDown(controller.dispose);

          await tester.pumpWidget(
            _harness(
              Padding(
                padding: const EdgeInsets.all(16),
                child: DsTextArea(
                  label: 'Notes',
                  placeholder: 'Add context...',
                  helperText: 'Optional note',
                  maxLength: 280,
                  controller: controller,
                ),
              ),
            ),
          );

          expect(find.text('0 / 280'), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'Hello world');
          await tester.pump();
          expect(find.text('11 / 280'), findsOneWidget);
        },
      );
    },
  );
}
