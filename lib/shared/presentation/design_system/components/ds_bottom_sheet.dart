import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Smartphone bottom sheet container (`surfaceRaised`, `36×4` drag handle,
/// header with optional close button, `content` and `footer` slots) matching
/// Doop's `BottomSheet` component.
class DsBottomSheet extends StatelessWidget {
  const DsBottomSheet({
    required this.content,
    this.title,
    this.showHandle = true,
    this.showClose = true,
    this.closeTooltip,
    this.footer,
    super.key,
  });

  final Widget content;
  final String? title;
  final bool showHandle;
  final bool showClose;
  final String? closeTooltip;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          layout.insetLg,
          layout.insetMd,
          layout.insetLg,
          layout.insetLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHandle) ...[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.divider,
                    borderRadius: BorderRadius.circular(DsRadius.full),
                  ),
                ),
              ),
              SizedBox(height: layout.gapMd),
            ],
            if (title != null || showClose) ...[
              Row(
                children: [
                  Expanded(
                    child: title != null
                        ? Text(
                            title!,
                            style: typography.titleLg.copyWith(
                              color: colors.textPrimary,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  if (showClose)
                    DsIconButton(
                      icon: Icons.close,
                      semanticLabel:
                          closeTooltip ??
                          MaterialLocalizations.of(context).closeButtonTooltip,
                      size: DsIconButtonSize.sm,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                ],
              ),
              SizedBox(height: layout.gapMd),
            ],
            Flexible(child: content),
            if (footer != null) ...[SizedBox(height: layout.gapLg), footer!],
          ],
        ),
      ),
    );
  }
}

/// Presents a [DsBottomSheet] over `--color-scrim`.
Future<T?> showDsBottomSheet<T>(
  BuildContext context, {
  required Widget content,
  String? title,
  bool showHandle = true,
  bool showClose = true,
  String? closeTooltip,
  Widget? footer,
}) {
  final colors = context.dsColors;
  final layout = context.dsLayout;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surfaceRaised,
    barrierColor: colors.scrim,
    shape: RoundedRectangleBorder(borderRadius: layout.sheetBorderRadius),
    builder: (_) => DsBottomSheet(
      title: title,
      showHandle: showHandle,
      showClose: showClose,
      closeTooltip: closeTooltip,
      content: content,
      footer: footer,
    ),
  );
}
