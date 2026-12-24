import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/app_password_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppPasswordField obscures by default and toggles visibility', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AppPasswordField(
            labelText: 'Password',
            showPasswordTooltip: 'Show password',
            hidePasswordTooltip: 'Hide password',
          ),
        ),
      ),
    );

    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).obscureText, isTrue);
    expect(tester.widget<TextField>(field).enableSuggestions, isFalse);
    expect(tester.widget<TextField>(field).autocorrect, isFalse);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(field).obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(tester.widget<TextField>(field).obscureText, isTrue);
  });

  testWidgets('AppPasswordField disables toggle button when disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AppPasswordField(
            enabled: false,
            labelText: 'Password',
            showPasswordTooltip: 'Show password',
            hidePasswordTooltip: 'Hide password',
          ),
        ),
      ),
    );

    final button = tester.widget<IconButton>(find.byType(IconButton));
    expect(button.onPressed, isNull);
  });
}
