import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Flat mobile search input following Doop's `SearchInput` specification:
/// `surfaceSubtle` resting fill with `8px` radius, transitioning to `surface`
/// with a `1px` `focusRing` border when focused.
class DsSearchInput extends StatefulWidget {
  const DsSearchInput({
    this.placeholder,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.clearTooltip,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    super.key,
  });

  final String? placeholder;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled;
  final String? clearTooltip;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  State<DsSearchInput> createState() => _DsSearchInputState();
}

class _DsSearchInputState extends State<DsSearchInput> {
  FocusNode? _ownedFocusNode;
  TextEditingController? _ownedController;

  FocusNode get _focusNode => widget.focusNode ?? _ownedFocusNode!;
  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) _ownedFocusNode = FocusNode();
    if (widget.controller == null) _ownedController = TextEditingController();
    _focusNode.addListener(_onChange);
    _controller.addListener(_onChange);
  }

  @override
  void didUpdateWidget(covariant DsSearchInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(_onChange);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _focusNode.addListener(_onChange);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(_onChange);
      if (widget.controller == null && _ownedController == null) {
        _ownedController = TextEditingController();
      }
      _controller.addListener(_onChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onChange);
    _controller.removeListener(_onChange);
    _ownedFocusNode?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  void _handleClear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool isFocused = _focusNode.hasFocus && widget.enabled;
    final bool hasText = _controller.text.isNotEmpty;

    final Widget box = AnimatedContainer(
      duration: DsMotion.resolve(context, DsMotion.fast),
      curve: DsMotion.standard,
      constraints: BoxConstraints(minHeight: layout.controlMd),
      decoration: BoxDecoration(
        color: isFocused ? colors.surface : colors.surfaceSubtle,
        borderRadius: layout.controlBorderRadius,
        border: Border.all(
          color: isFocused ? colors.focusRing : Colors.transparent,
          width: layout.borderDefault,
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: layout.insetLg,
        vertical: layout.insetSm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.search,
            size: DsSizes.iconCompact,
            color: colors.textSecondary,
          ),
          SizedBox(width: layout.gapMd),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              textInputAction: TextInputAction.search,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: typography.bodyMd.copyWith(color: colors.textPrimary),
              cursorColor: colors.primary,
              decoration: InputDecoration(
                isDense: true,
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
                hintText: widget.placeholder,
                hintStyle: typography.bodyMd.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ),
          if (widget.enabled && hasText) ...[
            SizedBox(width: layout.gapSm),
            Semantics(
              button: true,
              label: widget.clearTooltip ?? 'Clear search',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _handleClear,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpacing.s1),
                    child: Container(
                      width: DsSizes.iconCompact,
                      height: DsSizes.iconCompact,
                      decoration: BoxDecoration(
                        color: colors.divider,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (!widget.enabled) {
      return Opacity(opacity: DsOpacity.disabled, child: box);
    }
    return box;
  }
}
