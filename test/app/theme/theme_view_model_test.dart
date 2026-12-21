import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart';

void main() {
  test('notifies observers only when the theme changes', () {
    final model = ThemeViewModel();
    final changes = <ThemeMode>[];
    addTearDown(reaction<ThemeMode>((_) => model.themeMode, changes.add).call);
    model.setMode(ThemeMode.dark);
    model.setMode(ThemeMode.dark);
    model.setMode(ThemeMode.light);
    expect(changes, [ThemeMode.dark, ThemeMode.light]);
  });

  test('switches between light and dark theme', () {
    final viewModel = ThemeViewModel();

    expect(viewModel.themeMode, ThemeMode.light);

    viewModel.setMode(ThemeMode.dark);
    expect(viewModel.themeMode, ThemeMode.dark);

    viewModel.setMode(ThemeMode.light);
    expect(viewModel.themeMode, ThemeMode.light);
  });
}
