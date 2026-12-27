import 'dart:typed_data';

import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Size scale of [DsAvatar] (`xs: 24`, `sm: 32`, `md: 40`, `lg: 48`, `xl: 64`, `xxl: 96`).
enum DsAvatarSize { xs, sm, md, lg, xl, xxl }

/// Shape of [DsAvatar] (`circle` for people, `rounded` `8px` for entities).
enum DsAvatarShape { circle, rounded }

/// Semantic tone of [DsAvatar] when rendering initials or icon fallback.
enum DsAvatarTone { neutral, primary, success, info }

/// Optional presence indicator dot.
enum DsAvatarStatus { none, online, busy, offline }

/// User or entity avatar following Doop's `Avatar` specification.
class DsAvatar extends StatelessWidget {
  const DsAvatar({
    required this.semanticLabel,
    this.size = DsAvatarSize.md,
    this.customDiameter,
    this.shape = DsAvatarShape.circle,
    this.tone = DsAvatarTone.neutral,
    this.status = DsAvatarStatus.none,
    this.initials,
    this.icon = Icons.person_outline,
    this.imageBytes,
    this.imageRevision,
    this.isBusy = false,
    super.key,
  });

  /// Extracts up to two uppercase grapheme initials from [name] safely
  /// across Unicode/emoji clusters, or `null` when [name] is blank.
  static String? initialsFrom(String? name) {
    if (name == null) return null;
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return null;
    if (parts.length == 1) {
      final chars = parts.first.characters;
      return chars.take(2).toString().toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  final String semanticLabel;
  final DsAvatarSize size;
  final double? customDiameter;
  final DsAvatarShape shape;
  final DsAvatarTone tone;
  final DsAvatarStatus status;
  final String? initials;
  final IconData icon;
  final Uint8List? imageBytes;
  final int? imageRevision;
  final bool isBusy;

  double get _diameter =>
      customDiameter ??
      switch (size) {
        DsAvatarSize.xs => DsSizes.avatarXs,
        DsAvatarSize.sm => DsSizes.avatarSm,
        DsAvatarSize.md => DsSizes.avatarMd,
        DsAvatarSize.lg => DsSizes.avatarLg,
        DsAvatarSize.xl => DsSizes.avatarXl,
        DsAvatarSize.xxl => DsSizes.avatarXxl,
      };

  double get _initialsFontSize => customDiameter != null
      ? _diameter * 0.36
      : switch (size) {
          DsAvatarSize.xs => 10,
          DsAvatarSize.sm => 12,
          DsAvatarSize.md => 14,
          DsAvatarSize.lg => 16,
          DsAvatarSize.xl => 20,
          DsAvatarSize.xxl => 30,
        };

  double get _initialsLetterSpacing {
    if (customDiameter == null && size == DsAvatarSize.xxl) {
      return -0.6;
    }
    return -0.01 * _initialsFontSize;
  }

  _AvatarStatusDotSpec get _statusDotSpec {
    final diameter = _diameter;
    if (diameter >= DsSizes.avatarXxl) {
      return const _AvatarStatusDotSpec(size: 18, borderWidth: 3, offset: 4);
    }
    if (diameter >= DsSizes.avatarXl) {
      return const _AvatarStatusDotSpec(size: 14, borderWidth: 2.5, offset: 2);
    }
    if (diameter >= DsSizes.avatarMd) {
      return const _AvatarStatusDotSpec(size: 10, borderWidth: 2, offset: 0);
    }
    return const _AvatarStatusDotSpec(size: 8, borderWidth: 1.5, offset: 0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final diameter = _diameter;

    final Color bg = switch (tone) {
      DsAvatarTone.neutral => colors.surfaceSubtle,
      DsAvatarTone.primary => colors.primaryContainer,
      DsAvatarTone.success => colors.successContainer,
      DsAvatarTone.info => colors.infoContainer,
    };

    final Color fg = switch (tone) {
      DsAvatarTone.neutral => colors.textSecondary,
      DsAvatarTone.primary => colors.onPrimaryContainer,
      DsAvatarTone.success => colors.onSuccessContainer,
      DsAvatarTone.info => colors.onInfoContainer,
    };

    final BorderRadius? borderRadius = shape == DsAvatarShape.rounded
        ? BorderRadius.circular(DsRadius.sm)
        : null;

    final bytes = imageBytes;
    final hasImage = bytes != null && bytes.isNotEmpty;

    Widget content;
    if (isBusy) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: colors.overlay,
          shape: shape == DsAvatarShape.circle
              ? BoxShape.circle
              : BoxShape.rectangle,
          borderRadius: borderRadius,
        ),
        child: Center(
          child: SizedBox(
            width: diameter * 0.35,
            height: diameter * 0.35,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.onOverlay,
            ),
          ),
        ),
      );
    } else if (hasImage) {
      content = Image.memory(
        bytes,
        key: imageRevision == null ? null : ValueKey<int>(imageRevision!),
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (initials != null && initials!.trim().isNotEmpty) {
      content = Center(
        child: Text(
          initials!.trim().toUpperCase(),
          style: typography.labelMd.copyWith(
            color: fg,
            fontSize: _initialsFontSize,
            letterSpacing: _initialsLetterSpacing,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      content = Center(
        child: Icon(icon, size: diameter * 0.5, color: fg),
      );
    }

    final Widget clippedContent = shape == DsAvatarShape.circle
        ? ClipOval(child: content)
        : ClipRRect(
            borderRadius: borderRadius ?? BorderRadius.zero,
            child: content,
          );

    final Widget frame = SizedBox(
      width: diameter,
      height: diameter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          shape: shape == DsAvatarShape.circle
              ? BoxShape.circle
              : BoxShape.rectangle,
          borderRadius: borderRadius,
        ),
        position: DecorationPosition.background,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            shape: shape == DsAvatarShape.circle
                ? BoxShape.circle
                : BoxShape.rectangle,
            borderRadius: borderRadius,
            border: Border.all(color: colors.divider, width: 1),
          ),
          child: clippedContent,
        ),
      ),
    );

    final Color? statusColor = switch (status) {
      DsAvatarStatus.none => null,
      DsAvatarStatus.online => colors.success,
      DsAvatarStatus.busy => colors.error,
      DsAvatarStatus.offline => colors.textDisabled,
    };

    final dotSpec = _statusDotSpec;

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: statusColor == null
          ? frame
          : SizedBox(
              width: diameter,
              height: diameter,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  frame,
                  Positioned(
                    right: dotSpec.offset,
                    bottom: dotSpec.offset,
                    child: Container(
                      width: dotSpec.size,
                      height: dotSpec.size,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.surface,
                          width: dotSpec.borderWidth,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _AvatarStatusDotSpec {
  const _AvatarStatusDotSpec({
    required this.size,
    required this.borderWidth,
    required this.offset,
  });

  final double size;
  final double borderWidth;
  final double offset;
}
