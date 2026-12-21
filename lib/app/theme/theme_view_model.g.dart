// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$ThemeViewModel on ThemeViewModelBase, Store {
  late final _$themeModeAtom = Atom(
    name: 'ThemeViewModelBase.themeMode',
    context: context,
  );

  @override
  ThemeMode get themeMode {
    _$themeModeAtom.reportRead();
    return super.themeMode;
  }

  @override
  set themeMode(ThemeMode value) {
    _$themeModeAtom.reportWrite(value, super.themeMode, () {
      super.themeMode = value;
    });
  }

  late final _$ThemeViewModelBaseActionController = ActionController(
    name: 'ThemeViewModelBase',
    context: context,
  );

  @override
  void bindAccount(String? userId, {bool restored = false}) {
    final _$actionInfo = _$ThemeViewModelBaseActionController.startAction(
      name: 'ThemeViewModelBase.bindAccount',
    );
    try {
      return super.bindAccount(userId, restored: restored);
    } finally {
      _$ThemeViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  bool setMode(ThemeMode mode) {
    final _$actionInfo = _$ThemeViewModelBaseActionController.startAction(
      name: 'ThemeViewModelBase.setMode',
    );
    try {
      return super.setMode(mode);
    } finally {
      _$ThemeViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
themeMode: ${themeMode}
    ''';
  }
}
