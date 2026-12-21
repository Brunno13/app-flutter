import 'package:app_flutter/app/theme/domain/theme_preferences.dart';
import 'package:flutter/material.dart';
import 'package:mobx/mobx.dart';

part 'theme_view_model.g.dart';

class ThemeViewModel = ThemeViewModelBase with _$ThemeViewModel;

abstract class ThemeViewModelBase with Store {
  ThemeViewModelBase([this._preferences]);

  final ThemePreferences? _preferences;
  String? _account;

  @observable
  ThemeMode themeMode = ThemeMode.light;

  /// Only bootstrap may restore a preference after server confirmation.
  /// Revalidation and token rotation for the same account keep the live mode.
  @action
  void bindAccount(String? userId, {bool restored = false}) {
    if (_account == userId && !restored) return;
    _account = userId;
    themeMode = ThemeMode.light;
    if (!restored || userId == null) return;
    try {
      themeMode = switch (_preferences?.read(userId)) {
        ThemeChoice.dark => ThemeMode.dark,
        ThemeChoice.auto => ThemeMode.system,
        ThemeChoice.light || null => ThemeMode.light,
      };
    } on Object {
      // An unavailable display preference must never block sign-in.
      themeMode = ThemeMode.light;
    }
  }

  /// A failed write leaves the chosen mode usable until this session ends.
  @action
  bool setMode(ThemeMode mode) {
    themeMode = mode;
    final account = _account;
    if (account == null || _preferences == null) return true;
    try {
      _preferences.write(account, switch (mode) {
        ThemeMode.light => ThemeChoice.light,
        ThemeMode.dark => ThemeChoice.dark,
        ThemeMode.system => ThemeChoice.auto,
      });
      return true;
    } on Object {
      return false;
    }
  }
}
