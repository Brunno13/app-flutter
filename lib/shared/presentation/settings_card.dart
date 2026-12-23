import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';

/// A titled group with an optional trailing control, tap action or inline body.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    required this.metrics,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.child,
    this.onTap,
    this.enabled = true,
    this.disabledHint,
    super.key,
  });
  final ContentMetrics metrics;
  final Widget icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? child;
  final VoidCallback? onTap;
  final bool enabled;
  final String? disabledHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = Card(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: metrics.rowHeight),
        child: Padding(
          padding: metrics.panelPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  icon,
                  const SizedBox(width: AppLayout.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: subtitle == null
                              ? theme.textTheme.titleMedium
                              : theme.textTheme.titleSmall,
                        ),
                        if (subtitle != null)
                          Text(subtitle!, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: AppLayout.sm),
                    trailing!,
                  ],
                ],
              ),
              if (child != null) ...[
                const SizedBox(height: AppLayout.xs),
                child!,
              ],
            ],
          ),
        ),
      ),
    );
    if (!enabled) {
      return Semantics(enabled: false, hint: disabledHint, child: card);
    }
    if (onTap == null) return card;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, borderRadius: AppLayout.radius, child: card),
    );
  }
}

/// Consistent selected styling for a short list of mutually exclusive choices.
class ChoiceButtons<T> extends StatelessWidget {
  const ChoiceButtons({
    required this.choices,
    required this.value,
    required this.onChanged,
    super.key,
  });
  final Map<T, String> choices;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selectedStyle = OutlinedButton.styleFrom(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      side: BorderSide(color: colors.primary),
    );
    Widget option(MapEntry<T, String> item) {
      final selected = item.key == value;
      return Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: OutlinedButton(
          onPressed: () => onChanged(item.key),
          style: selected ? selectedStyle : null,
          child: Text(item.value, textAlign: TextAlign.center),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final labelStyle =
            theme.outlinedButtonTheme.style?.textStyle?.resolve({}) ??
            theme.textTheme.labelMedium!;
        final available =
            (constraints.maxWidth - AppLayout.sm * (choices.length - 1)) /
            choices.length;
        final fits = choices.values.every((label) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: labelStyle),
            textScaler: MediaQuery.textScalerOf(context),
            textDirection: Directionality.of(context),
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width + AppLayout.sm <= available;
        });
        if (!fits) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppLayout.xs,
            children: choices.entries.map(option).toList(),
          );
        }
        return Row(
          spacing: AppLayout.sm,
          children: [
            for (final item in choices.entries) Expanded(child: option(item)),
          ],
        );
      },
    );
  }
}
