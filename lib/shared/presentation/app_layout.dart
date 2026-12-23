import 'package:flutter/material.dart';

/// Shared logical pixels. Text and interactive controls remain free to grow.
abstract final class AppLayout {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const radius = BorderRadius.all(Radius.circular(sm));
  static const icon = 20.0;
  static const heroIcon = 48.0;
  static const actionHeight = 44.0;
  static const choiceHeight = 34.0;
  static const navigationHeight = 52.0;
  static const navigationIcon = 22.0;
  static const switchWidth = 36.0;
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

/// Shared semantic button styles resolved from the active [ThemeData].
abstract final class AppButtonStyles {
  static ButtonStyle destructive(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: colors.error,
      foregroundColor: colors.onError,
      disabledBackgroundColor: colors.error.withValues(alpha: 0.55),
      disabledForegroundColor: colors.onError.withValues(alpha: 0.85),
    );
  }

  static ButtonStyle destructiveText(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextButton.styleFrom(
      foregroundColor: colors.error,
      disabledForegroundColor: colors.error.withValues(alpha: 0.45),
    );
  }
}

class AppMessage extends StatelessWidget {
  const AppMessage(this.message, {this.error = false, this.tone, super.key});
  final String message;
  final bool error;
  final AppMessageTone? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final resolved =
        tone ?? (error ? AppMessageTone.error : AppMessageTone.info);
    final color = switch (resolved) {
      AppMessageTone.error => colors.error,
      AppMessageTone.success => colors.tertiary,
      AppMessageTone.info => colors.onSurfaceVariant,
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
