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
    super.key,
  });
  final Widget Function(BuildContext, ContentMetrics) builder;
  final bool centered;
  final bool narrow;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final metrics = ContentMetrics(constraints.biggest);
        return Align(
          alignment: centered ? Alignment.center : Alignment.topCenter,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? metrics.columnGutter : metrics.gutter,
              vertical: metrics.gap,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: narrow ? AppLayout.columnWidth : AppLayout.formWidth,
              ),
              child: builder(context, metrics),
            ),
          ),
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
