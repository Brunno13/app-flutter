import 'package:flutter/material.dart';

/// Maps the canonical API Quarkus `v1.8.0` / Doop feature icon slugs onto
/// Material icons, returning a neutral fallback icon for unknown slugs.
///
/// Canonical slugs: `settings`, `tasks`, `calendar`, `inbox`, `folder`,
/// `chart`, `bell`, `clock`, `help`.
IconData dsFeatureIconForSlug(String? slug) {
  switch (slug?.trim().toLowerCase()) {
    case 'settings':
      return Icons.settings_outlined;
    case 'tasks':
      return Icons.check_box_outlined;
    case 'calendar':
      return Icons.calendar_today_outlined;
    case 'inbox':
      return Icons.inbox_outlined;
    case 'folder':
      return Icons.folder_outlined;
    case 'chart':
      return Icons.bar_chart_rounded;
    case 'bell':
      return Icons.notifications_outlined;
    case 'clock':
      return Icons.schedule_outlined;
    case 'help':
      return Icons.help_outline_rounded;
    default:
      return Icons.widgets_outlined;
  }
}
