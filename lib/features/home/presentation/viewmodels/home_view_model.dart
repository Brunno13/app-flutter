import 'dart:async';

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
  HomeViewModelBase(
    this._repository, {
    this.onCatalogInvalidated,
    this.refreshCatalog,
    this.refreshSingle,
  }) {
    feed = _repository.readCachedHome();
    _subscribe();
  }

  final HomeRepository _repository;
  StreamSubscription<HomeFeed?>? _feedSubscription;

  /// Optional hook called when a background widget refresh detects a revoked
  /// or disabled feature so the Menu catalog cache can be invalidated.
  final void Function()? onCatalogInvalidated;

  /// Optional unified manual refresh hook that synchronizes Home and Menu
  /// together in ObjectBox (wired by the composition root).
  final Future<void> Function()? refreshCatalog;
  final Future<void> Function({required bool restart})? refreshSingle;

  int _requestId = 0;
  final Map<String, int> _widgetRequestIds = {};
  int _nextWidgetRequestId = 0;
  bool _disposed = false;

  void _subscribe() {
    unawaited(_feedSubscription?.cancel());
    _feedSubscription = _repository.watchHome().listen((next) {
      if (_disposed) return;
      runInAction(() => feed = next);
    }, onError: (Object _) {});
  }

  @observable
  HomeFeed? feed;

  @observable
  bool isLoading = false;

  @observable
  HomeFailure? failure;

  /// True when an inline failure banner should be shown above cached widgets
  /// (for example after an explicit pull-to-refresh or manual retry).
  @observable
  bool showInlineFailure = false;

  @observable
  ObservableSet<String> retryingFeatureIds = ObservableSet<String>();

  @observable
  ObservableMap<String, HomeFailure> widgetErrors =
      ObservableMap<String, HomeFailure>();

  @action
  Future<void> load({
    bool forceRefresh = true,
    bool reportFailureWhenCached = false,
    bool unified = false,
    bool restart = false,
  }) async {
    if (_disposed) return;
    final requestId = ++_requestId;
    isLoading = true;
    failure = null;
    showInlineFailure = false;
    try {
      final refresh = refreshCatalog;
      final single = refreshSingle;
      if (unified && refresh != null) {
        await refresh();
      } else if (forceRefresh && single != null) {
        await single(restart: restart);
      } else {
        await _repository.loadHome(forceRefresh: forceRefresh);
      }
      if (_disposed || requestId != _requestId) return;
      feed = _repository.readCachedHome();
      widgetErrors.clear();
    } on HomeFailure catch (error) {
      if (_disposed || requestId != _requestId) return;
      if (error is HomeUnauthorizedFailure ||
          error is HomeFeatureDisabledFailure ||
          error is HomeFeatureAccessDeniedFailure) {
        feed = null;
      }
      failure = error;
      showInlineFailure = feed == null || reportFailureWhenCached;
    } on Object {
      if (_disposed || requestId != _requestId) return;
      failure = const HomeUnexpectedFailure();
      showInlineFailure = feed == null || reportFailureWhenCached;
    } finally {
      if (!_disposed && requestId == _requestId) {
        isLoading = false;
      }
    }
  }

  /// Dismisses the inline failure banner while keeping cached widgets intact.
  @action
  void dismissFailure() {
    if (_disposed) return;
    failure = null;
    showInlineFailure = false;
  }

  /// Clears transient errors after an external unified refresh succeeded for
  /// this feed (for example when triggered from the Menu tab).
  @action
  void notifyExternalRefreshSucceeded() {
    if (_disposed) return;
    failure = null;
    showInlineFailure = false;
    widgetErrors.clear();
    feed = _repository.readCachedHome();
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
      await _repository.loadWidget(featureId);
      if (_disposed ||
          feedVersion != _requestId ||
          _widgetRequestIds[featureId] != widgetRequestId) {
        return;
      }
      feed = _repository.readCachedHome();
    } on HomeFailure catch (error) {
      if (_disposed ||
          feedVersion != _requestId ||
          _widgetRequestIds[featureId] != widgetRequestId) {
        return;
      }
      if (error is HomeFeatureDisabledFailure ||
          error is HomeFeatureAccessDeniedFailure ||
          error is HomeNotFoundFailure) {
        feed = _repository.readCachedHome();
        _requestId++;
        isLoading = false;
        onCatalogInvalidated?.call();
      } else if (error is HomeUnauthorizedFailure) {
        feed = null;
        failure = error;
        showInlineFailure = true;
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
    _repository.cancelPending();
    feed = _repository.readCachedHome();
    this.isLoading = isLoading;
    failure = null;
    showInlineFailure = false;
    retryingFeatureIds.clear();
    widgetErrors.clear();
  }

  /// Rebinds the active locale and refreshes displayed widgets without issuing a network
  /// request, discarding any in-flight responses from prior revisions.
  ///
  /// Set [pendingReload] to `true` when the caller will reload immediately
  /// after the session is ready so the view stays in its loading state.
  @action
  void invalidate({bool pendingReload = false}) {
    if (_disposed) return;
    _clearState(isLoading: pendingReload);
    _subscribe();
  }

  @action
  Future<void> invalidateAndReload({bool discard = true}) async {
    if (_disposed) return;
    if (discard) _repository.clearCache();
    _clearState(isLoading: true);
    _subscribe();
    await load(restart: true);
  }

  @action
  void reset() {
    _clearState(isLoading: false);
    feed = null;
  }

  void dispose() {
    _disposed = true;
    _requestId++;
    unawaited(_feedSubscription?.cancel());
    _feedSubscription = null;
  }
}
