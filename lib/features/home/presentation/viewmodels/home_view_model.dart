import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/features/home/domain/repositories/home_repository.dart';
import 'package:mobx/mobx.dart';

part 'home_view_model.g.dart';

/// Session-scoped MobX view-model for the Home summary feed (`H1`).
///
/// Supports isolated per-widget retries via `GET /app/home/{featureId}`,
/// silent removal of widgets returning `403 FEATURE_ACCESS_DENIED`,
/// `403 FEATURE_DISABLED` or `404` during background refresh, and strict
/// invalidation at session boundaries.
class HomeViewModel = HomeViewModelBase with _$HomeViewModel;

abstract class HomeViewModelBase with Store {
  HomeViewModelBase(this._repository, {this.onCatalogInvalidated});

  final HomeRepository _repository;

  /// Optional hook called when a background widget refresh detects a revoked
  /// or disabled feature so the Menu catalog cache can be invalidated.
  final void Function()? onCatalogInvalidated;

  int _requestId = 0;
  final Map<String, int> _widgetRequestIds = {};
  int _nextWidgetRequestId = 0;
  bool _disposed = false;

  @observable
  HomeFeed? feed;

  @observable
  bool isLoading = false;

  @observable
  HomeFailure? failure;

  @observable
  ObservableSet<String> retryingFeatureIds = ObservableSet<String>();

  @observable
  ObservableMap<String, HomeFailure> widgetErrors =
      ObservableMap<String, HomeFailure>();

  @action
  Future<void> load({bool forceRefresh = false}) async {
    if (_disposed) return;
    final requestId = ++_requestId;
    isLoading = true;
    failure = null;
    try {
      final result = await _repository.loadHome(forceRefresh: forceRefresh);
      if (_disposed || requestId != _requestId) return;
      feed = result;
      widgetErrors.clear();
    } on HomeFailure catch (error) {
      if (_disposed || requestId != _requestId) return;
      if (error is HomeUnauthorizedFailure) {
        feed = null;
      }
      failure = error;
    } on Object {
      if (_disposed || requestId != _requestId) return;
      failure = const HomeUnexpectedFailure();
    } finally {
      if (!_disposed && requestId == _requestId) {
        isLoading = false;
      }
    }
  }

  /// Reloads a single widget by [featureId] without affecting sibling cards.
  ///
  /// When the server responds with `403 FEATURE_ACCESS_DENIED`,
  /// `403 FEATURE_DISABLED` or `404`, the widget is silently removed from the
  /// feed and [onCatalogInvalidated] is fired without raising a blocking
  /// dialog (Doop `flow-home-profile` rule).
  @action
  Future<void> retryWidget(String featureId) async {
    if (_disposed) return;
    final currentFeed = feed;
    if (currentFeed == null || retryingFeatureIds.contains(featureId)) return;
    final feedVersion = _requestId;
    final widgetRequestId = ++_nextWidgetRequestId;
    _widgetRequestIds[featureId] = widgetRequestId;
    retryingFeatureIds.add(featureId);
    widgetErrors.remove(featureId);

    try {
      final updated = await _repository.loadWidget(featureId);
      if (_disposed ||
          feedVersion != _requestId ||
          _widgetRequestIds[featureId] != widgetRequestId) {
        return;
      }
      final latest = feed;
      if (latest != null) {
        feed = latest.replaceWidget(updated);
      }
    } on HomeFailure catch (error) {
      if (_disposed ||
          feedVersion != _requestId ||
          _widgetRequestIds[featureId] != widgetRequestId) {
        return;
      }
      if (error is HomeFeatureDisabledFailure ||
          error is HomeFeatureAccessDeniedFailure ||
          error is HomeNotFoundFailure) {
        final latest = feed;
        if (latest != null) {
          feed = latest.removeWidget(featureId);
        }
        _repository.clearCache();
        _requestId++;
        isLoading = false;
        onCatalogInvalidated?.call();
      } else if (error is HomeUnauthorizedFailure) {
        feed = null;
        failure = error;
      } else {
        widgetErrors[featureId] = error;
      }
    } on Object {
      if (_disposed ||
          feedVersion != _requestId ||
          _widgetRequestIds[featureId] != widgetRequestId) {
        return;
      }
      widgetErrors[featureId] = const HomeUnexpectedFailure();
    } finally {
      if (!_disposed && _widgetRequestIds[featureId] == widgetRequestId) {
        retryingFeatureIds.remove(featureId);
      }
    }
  }

  void _clearState({required bool isLoading}) {
    _requestId++;
    _widgetRequestIds.clear();
    _repository.clearCache();
    feed = null;
    this.isLoading = isLoading;
    failure = null;
    retryingFeatureIds.clear();
    widgetErrors.clear();
  }

  /// Invalidates cached and displayed widgets without issuing a network
  /// request, discarding any in-flight responses from prior revisions.
  ///
  /// Set [pendingReload] to `true` when the caller will reload immediately
  /// after the session is ready so the view stays in its loading state.
  @action
  void invalidate({bool pendingReload = false}) {
    if (_disposed) return;
    _clearState(isLoading: pendingReload);
  }

  @action
  Future<void> invalidateAndReload() async {
    if (_disposed) return;
    _clearState(isLoading: true);
    await load(forceRefresh: true);
  }

  @action
  void reset() {
    _clearState(isLoading: false);
  }

  void dispose() {
    _disposed = true;
    _requestId++;
  }
}
