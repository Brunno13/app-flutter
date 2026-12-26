import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Expandable disclosure panel (`12px` radius, `52px` header touch height)
/// matching Doop's `Accordion` component and respecting OS Reduce Motion.
class DsAccordion extends StatefulWidget {
  const DsAccordion({
    required this.title,
    required this.child,
    this.meta,
    this.initiallyExpanded = false,
    this.enabled = true,
    this.onExpansionChanged,
    super.key,
  });

  final String title;
  final String? meta;
  final Widget child;
  final bool initiallyExpanded;
  final bool enabled;
  final ValueChanged<bool>? onExpansionChanged;

  @override
  State<DsAccordion> createState() => _DsAccordionState();
}

class _DsAccordionState extends State<DsAccordion> {
  late bool _expanded = widget.initiallyExpanded;

  void _toggle() {
    if (!widget.enabled) return;
    setState(() => _expanded = !_expanded);
    widget.onExpansionChanged?.call(_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final duration = DsMotion.resolve(context, DsMotion.normal);

    final Color titleColor = widget.enabled
        ? colors.textPrimary
        : colors.textDisabled;
    final Color metaColor = widget.enabled
        ? colors.textSecondary
        : colors.textDisabled;

    return DsCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            enabled: widget.enabled,
            label: widget.title,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.enabled ? _toggle : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: layout.insetLg,
                      vertical: layout.insetMd,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: typography.titleSm.copyWith(
                              color: titleColor,
                            ),
                          ),
                        ),
                        if (widget.meta != null && widget.meta!.isNotEmpty) ...[
                          SizedBox(width: layout.gapSm),
                          Text(
                            widget.meta!,
                            style: typography.caption.copyWith(
                              color: metaColor,
                            ),
                          ),
                        ],
                        SizedBox(width: layout.gapSm),
                        AnimatedRotation(
                          turns: _expanded ? 0.5 : 0.0,
                          duration: duration,
                          child: Icon(
                            Icons.keyboard_arrow_down,
                            size: DsSizes.iconSm,
                            color: metaColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: duration,
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DsDivider(),
                Padding(
                  padding: EdgeInsets.all(layout.insetLg),
                  child: widget.child,
                ),
              ],
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
          ),
        ],
      ),
    );
  }
}
