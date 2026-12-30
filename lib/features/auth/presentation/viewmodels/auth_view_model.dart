import 'dart:async';

import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:mobx/mobx.dart';

part 'auth_view_model.g.dart';

/// Screen ViewModel of the sign-in slice.
///
/// Factory-scoped with an explicit lifecycle: [dispose] cancels the
/// rate-limit timer and the instance must not be used afterwards. Holds UI
/// state only; never imports Data. The session stream is not observed
/// here: routing reacts to the session through the composition root.
///
/// Typed credentials stay outside the observable state on purpose: the
/// generated ViewModel toString must never carry them, and no UI reacts
/// to the typed values (the fields render themselves).
@injectable
class AuthViewModel = AuthViewModelBase with _$AuthViewModel;

abstract class AuthViewModelBase with Store {
  AuthViewModelBase(this._repository);

  final AuthRepository _repository;
  Timer? _rateLimitTimer;
  bool _disposed = false;

  String _email = '';
  String _password = '';

  /// Email typed so far.
  String get email => _email;

  /// Password typed so far; cleared after each attempt.
  String get password => _password;

  @observable
  bool isSubmitting = false;

  @observable
  AuthFailure? failure;

  /// Whether a new attempt may start: no attempt is in flight and no
  /// rate-limit wait is active.
  @computed
  bool get canSubmit => !isSubmitting && !isRateLimited;

  /// True while the server asked the client to wait after a 429 with a
  /// valid positive Retry-After; the wait ends when the timer clears the
  /// failure. A zero-second wait means retry now and must not block.
  @computed
  bool get isRateLimited {
    final current = failure;
    if (current is! RateLimitedFailure) return false;
    final retryAfter = current.retryAfter;
    return retryAfter != null && retryAfter > Duration.zero;
  }

  @action
  void setEmail(String value) {
    _email = value;
  }

  @action
  void setPassword(String value) {
    _password = value;
  }

  /// Dismisses transient failure guidance unless a rate-limit wait is active.
  @action
  void clearFailure() {
    if (_disposed || isRateLimited || failure == null) return;
    failure = null;
  }

  @action
  Future<void> submit() async {
    // The wait is enforced here, not only through the disabled button, so
    // every entry point respects the server's Retry-After.
    if (isSubmitting || isRateLimited) return;
    isSubmitting = true;
    failure = null;
    _cancelRateLimitTimer();
    try {
      await _repository.login(email: _email, password: _password);
    } on AuthFailure catch (error) {
      if (_disposed) return;
      runInAction(() => failure = error);
      _scheduleRateLimitWait(error);
    } finally {
      _password = '';
      if (!_disposed) runInAction(() => isSubmitting = false);
    }
  }

  void _scheduleRateLimitWait(AuthFailure error) {
    if (error is! RateLimitedFailure) return;
    final retryAfter = error.retryAfter;
    if (retryAfter == null || retryAfter <= Duration.zero) return;
    _rateLimitTimer = Timer(retryAfter, () {
      if (_disposed) return;
      runInAction(() {
        // Clear the wait only when nothing newer replaced it.
        if (failure is RateLimitedFailure) failure = null;
      });
    });
  }

  void _cancelRateLimitTimer() {
    _rateLimitTimer?.cancel();
    _rateLimitTimer = null;
  }

  /// Cancels the rate-limit timer. The ViewModel must not be used after.
  void dispose() {
    _password = '';
    _disposed = true;
    _cancelRateLimitTimer();
  }
}
