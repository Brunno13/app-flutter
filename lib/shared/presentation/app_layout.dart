import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Shared logical pixels. Text and interactive controls remain free to grow.
abstract final class AppLayout {
  static const xs = DsSpacing.s1;
  static const sm = DsSpacing.s2;
  static const md = DsSpacing.s3;
  static const lg = DsSpacing.s4;
  static const xl = DsSpacing.s5;
  static const xxl = DsSpacing.s6;
  static const radius = BorderRadius.all(Radius.circular(DsRadius.sm));
  static const icon = DsSizes.iconSm;
  static const formWidth = 400.0;
  static const columnWidth = 368.0;
  static const fieldPadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );
  static const messagePadding = EdgeInsets.symmetric(
    horizontal: xl,
    vertical: md,
  );
}

/// Available space after safe areas, navigation and keyboard insets.
class ContentMetrics {
  const ContentMetrics(this.size);
  final Size size;
  bool get compact => size.height < 620 || size.width < 350;
  bool get spacious => size.height >= 820 && size.width >= 420;

  double get gutter => compact
      ? AppLayout.lg
      : spacious
      ? AppLayout.xxl
      : AppLayout.xl;
  double get columnGutter => compact
      ? AppLayout.xl
      : spacious
      ? 40
      : 32;
  double get gap => compact
      ? AppLayout.sm
      : spacious
      ? AppLayout.lg
      : AppLayout.md;
  double get avatarRadius => compact
      ? 34
      : spacious
      ? 50
      : 42;
  double get blockGap => compact
      ? AppLayout.lg
      : spacious
      ? 32
      : 28;
  double get sectionGap => compact
      ? AppLayout.xl
      : spacious
      ? 72
      : 64;
  double get rowHeight => compact
      ? kMinInteractiveDimension
      : spacious
      ? 62
      : 54;
  EdgeInsets get panelPadding => EdgeInsets.symmetric(
    horizontal: compact ? AppLayout.md : AppLayout.lg,
    vertical: compact
        ? AppLayout.sm
        : spacious
        ? AppLayout.lg
        : AppLayout.md,
  );
}

/// A bounded, scrollable body for a single column of controls or text.
class AppContent extends StatelessWidget {
  const AppContent({
    required this.builder,
    this.centered = true,
    this.narrow = false,
    this.useScreenMargin = false,
    this.headerBuilder,
    this.onRefresh,
    this.refreshIndicatorKey,
    super.key,
  }) : _horizontalPadding = null,
       _topPadding = null,
       _bottomPadding = null;

  const AppContent.account({required this.builder, super.key})
    : centered = false,
      narrow = false,
      useScreenMargin = true,
      headerBuilder = null,
      onRefresh = null,
      refreshIndicatorKey = null,
      _horizontalPadding = null,
      _topPadding = DsSpacing.s5,
      _bottomPadding = DsSpacing.s6;

  const AppContent.auth({
    required this.builder,
    this._bottomPadding = DsSpacing.s8,
    super.key,
  }) : centered = true,
       narrow = false,
       useScreenMargin = false,
       headerBuilder = null,
       onRefresh = null,
       refreshIndicatorKey = null,
       _horizontalPadding = DsSpacing.s6,
       _topPadding = 0;

  final double? _horizontalPadding;
  final double? _topPadding;
  final double? _bottomPadding;
  final Widget Function(BuildContext, ContentMetrics) builder;
  final bool centered;
  final bool narrow;
  final bool useScreenMargin;

  /// A header kept above the scrollable body and its refresh indicator.
  final Widget Function(BuildContext context)? headerBuilder;
  final RefreshCallback? onRefresh;

  /// Optional key attached to the [RefreshIndicator] so callers can trigger
  /// the native refresh spinner programmatically (e.g. from an inline retry).
  final GlobalKey<RefreshIndicatorState>? refreshIndicatorKey;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final metrics = ContentMetrics(constraints.biggest);
        final header = headerBuilder;
        final refresh = onRefresh;
        final horizontalPadding =
            _horizontalPadding ??
            (useScreenMargin
                ? context.dsLayout.screenMargin
                : (narrow ? metrics.columnGutter : metrics.gutter));
        final columnConstraints = BoxConstraints(
          maxWidth: narrow ? AppLayout.columnWidth : AppLayout.formWidth,
        );
        final content = ConstrainedBox(
          constraints: columnConstraints,
          child: builder(context, metrics),
        );
        final scrollView = SingleChildScrollView(
          physics: refresh == null
              ? null
              : const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            header == null ? (_topPadding ?? metrics.gap) : 0,
            horizontalPadding,
            _bottomPadding ?? metrics.gap,
          ),
          child: header == null && refresh == null
              ? content
              : Align(alignment: Alignment.topCenter, child: content),
        );

        final body = refresh == null
            ? scrollView
            : RefreshIndicator(
                key: refreshIndicatorKey,
                onRefresh: refresh,
                child: SizedBox.expand(child: scrollView),
              );
        if (header == null) {
          return refresh != null
              ? body
              : Align(
                  alignment: centered ? Alignment.center : Alignment.topCenter,
                  child: body,
                );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Keep some space for the list with the keyboard or large text.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * .75,
              ),
              child: SingleChildScrollView(
                primary: false,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  metrics.gap,
                  horizontalPadding,
                  0,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: columnConstraints,
                    child: header(context),
                  ),
                ),
              ),
            ),
            Expanded(child: body),
          ],
        );
      },
    ),
  );
}

enum AppMessageTone { info, error, success }

class AppMessage extends StatelessWidget {
  const AppMessage(this.message, {this.error = false, this.tone, super.key});
  final String message;
  final bool error;
  final AppMessageTone? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.dsColors;
    final resolved =
        tone ?? (error ? AppMessageTone.error : AppMessageTone.info);
    final color = switch (resolved) {
      AppMessageTone.error => colors.error,
      AppMessageTone.success => colors.success,
      AppMessageTone.info => colors.textSecondary,
    };
    return Padding(
      padding: AppLayout.messagePadding,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(color: color),
      ),
    );
  }
}
