import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Smartphone top App Bar (`56px` height, `surface` + `1px divider`) matching
/// Doop's `AppBar` component with platform-aware title alignment (start on
/// Android, center on iOS by default).
class DsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DsAppBar({
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.centerTitle,
    this.automaticallyImplyLeading = true,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool? centerTitle;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize => const Size.fromHeight(DsSizes.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final platform = Theme.of(context).platform;
    final resolvedCenter =
        centerTitle ??
        (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS);

    final Widget titleWidget = subtitle != null && subtitle!.isNotEmpty
        ? Column(
            crossAxisAlignment: resolvedCenter
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.titleMd.copyWith(color: colors.textPrimary),
              ),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          )
        : Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.titleMd.copyWith(color: colors.textPrimary),
          );

    return AppBar(
      title: titleWidget,
      centerTitle: resolvedCenter,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      actions: actions,
      toolbarHeight: DsSizes.appBarHeight,
      backgroundColor: colors.surface,
      foregroundColor: colors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(
        bottom: BorderSide(color: colors.divider, width: layout.borderDefault),
      ),
    );
  }
}
