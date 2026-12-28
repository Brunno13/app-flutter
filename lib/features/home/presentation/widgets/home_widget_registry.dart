import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:flutter/widgets.dart';

/// Builder invoked to render the inner `body` slot of a [HomeWidget].
typedef HomeWidgetBodyBuilder = Widget Function(
  BuildContext context,
  HomeWidget widget,
);

/// Registry mapping `(featureId, schemaVersion)` pairs onto custom widget
/// body renderers so future feature modules can plug into Home without
/// modifying `HomeView`.
class HomeWidgetRendererRegistry {
  HomeWidgetRendererRegistry([Map<String, HomeWidgetBodyBuilder>? builders])
    : _builders = builders == null
          ? const {}
          : Map<String, HomeWidgetBodyBuilder>.unmodifiable(builders);

  final Map<String, HomeWidgetBodyBuilder> _builders;

  /// Canonical registry key for a `(featureId, schemaVersion)` pair.
  static String keyFor(String featureId, int schemaVersion) =>
      '$featureId@$schemaVersion';

  /// Returns the registered renderer for [widget], or `null` when unknown.
  HomeWidgetBodyBuilder? lookup(HomeWidget widget) {
    final version = widget.schemaVersion;
    return version == null
        ? null
        : _builders[keyFor(widget.featureId, version)];
  }
}
