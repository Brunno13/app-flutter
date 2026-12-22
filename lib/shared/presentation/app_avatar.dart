import 'dart:typed_data';

import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';

/// Shared circular avatar with optional loading overlay and compact pill
/// action overlapping its bottom edge.
///
/// Reuses the active [ThemeData] tokens and enforces a minimum interactive
/// target ([kMinInteractiveDimension]) centered directly over the pill so
/// visual placement and hit testing stay aligned without inflating the pill.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    required this.radius,
    required this.semanticLabel,
    this.imageBytes,
    this.imageRevision,
    this.isBusy = false,
    this.badgeLabel,
    this.onBadgeTap,
    super.key,
  });

  final double radius;
  final String semanticLabel;
  final Uint8List? imageBytes;

  /// Invalidates [imageBytes] when only the bytes change.
  final int? imageRevision;

  /// Shows a centered progress indicator over the avatar while updating.
  final bool isBusy;

  /// Optional compact pill label overlaid on the bottom edge of the avatar.
  final String? badgeLabel;

  /// Tap handler for the overlapping pill; `null` disables it.
  final VoidCallback? onBadgeTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bytes = imageBytes;
    final avatar = Semantics(
      label: semanticLabel,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.outlineVariant, width: 0.5),
        ),
        child: CircleAvatar(
          key: imageRevision == null ? null : ValueKey<int>(imageRevision!),
          radius: radius,
          backgroundColor: colors.surfaceContainerHighest,
          backgroundImage: bytes == null ? null : MemoryImage(bytes),
          child: isBusy
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.scrim.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: AppLayout.xl,
                      height: AppLayout.xl,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                )
              : bytes == null
              ? Icon(Icons.person, size: radius, color: colors.onSurfaceVariant)
              : null,
        ),
      ),
    );

    final label = badgeLabel;
    if (label == null) return avatar;

    final enabled = !isBusy && onBadgeTap != null;
    final badgeBackground = enabled
        ? colors.primary
        : colors.primary.withValues(alpha: 0.55);
    final badgeForeground = enabled
        ? colors.onPrimary
        : colors.onPrimary.withValues(alpha: 0.85);

    // Center the 48dp touch target directly on the bottom edge of the circle
    // so the pill sits cleanly across the rim with matching hit bounds.
    const extraHeight = kMinInteractiveDimension / 2;

    return SizedBox(
      width: (radius * 2) + AppLayout.xxl * 2,
      height: (radius * 2) + extraHeight,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            bottom: 0,
            child: Semantics(
              button: true,
              enabled: enabled,
              label: label,
              excludeSemantics: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled ? onBadgeTap : null,
                  customBorder: const StadiumBorder(),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: kMinInteractiveDimension,
                      minHeight: kMinInteractiveDimension,
                    ),
                    child: Center(
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: badgeBackground,
                          shape: const StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppLayout.md,
                            vertical: AppLayout.xs,
                          ),
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: badgeForeground,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
