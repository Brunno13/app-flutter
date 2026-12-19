import 'package:app_flutter/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:app_flutter/features/auth/presentation/views/login_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Owns exactly one ViewModel for the lifetime of this route.
class LoginPage extends StatefulWidget {
  const LoginPage({required this.createViewModel, super.key});

  final AuthViewModel Function() createViewModel;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final AuthViewModel _model;

  @override
  void initState() {
    super.initState();
    // Created once for the route lifetime; initState always runs before
    // dispose, so the factory result is always available to release.
    _model = widget.createViewModel();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) => LoginView(
        canSubmit: _model.canSubmit,
        isSubmitting: _model.isSubmitting,
        failure: _model.failure,
        onEmailChanged: _model.setEmail,
        onPasswordChanged: _model.setPassword,
        onSubmit: _model.submit,
      ),
    );
  }
}
