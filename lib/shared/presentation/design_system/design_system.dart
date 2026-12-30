import 'package:app_flutter/shared/presentation/design_system/tokens/ds_color_tokens.dart';
import 'package:app_flutter/shared/presentation/design_system/tokens/ds_layout_tokens.dart';
import 'package:app_flutter/shared/presentation/design_system/tokens/ds_typography_tokens.dart';
import 'package:flutter/material.dart';

export 'components/ds_accordion.dart';
export 'components/ds_alert.dart';
export 'components/ds_app_bar.dart';
export 'components/ds_avatar.dart';
export 'components/ds_badge.dart';
export 'components/ds_bottom_navigation.dart';
export 'components/ds_bottom_sheet.dart';
export 'components/ds_button.dart';
export 'components/ds_card.dart';
export 'components/ds_checkbox.dart';
export 'components/ds_chip.dart';
export 'components/ds_dialog.dart';
export 'components/ds_divider.dart';
export 'components/ds_empty_state.dart';
export 'components/ds_error_state.dart';
export 'components/ds_feature_icon.dart';
export 'components/ds_feature_widget_card.dart';
export 'components/ds_icon_box.dart';
export 'components/ds_icon_button.dart';
export 'components/ds_link.dart';
export 'components/ds_list_item.dart';
export 'components/ds_loading_indicator.dart';
export 'components/ds_menu.dart';
export 'components/ds_password_input.dart';
export 'components/ds_progress_indicator.dart';
export 'components/ds_radio_button.dart';
export 'components/ds_search_input.dart';
export 'components/ds_section_header.dart';
export 'components/ds_select.dart';
export 'components/ds_skeleton.dart';
export 'components/ds_snackbar.dart';
export 'components/ds_switch.dart';
export 'components/ds_sync_item.dart';
export 'components/ds_tabs.dart';
export 'components/ds_text_area.dart';
export 'components/ds_text_input.dart';
export 'tokens/ds_color_tokens.dart';
export 'tokens/ds_layout_tokens.dart';
export 'tokens/ds_primitives.dart';
export 'tokens/ds_typography_tokens.dart';

/// Convenience accessors to resolve Design System [ThemeExtension]s from the
/// active [ThemeData], with safe defaults for isolated widget tests that do not
/// mount `AppTheme`.
extension DsThemeContext on BuildContext {
  DsColorTokens get dsColors {
    final theme = Theme.of(this);
    return theme.extension<DsColorTokens>() ??
        (theme.brightness == Brightness.dark
            ? DsColorTokens.dark()
            : DsColorTokens.light());
  }

  DsTypographyTokens get dsTypography {
    final theme = Theme.of(this);
    return theme.extension<DsTypographyTokens>() ??
        DsTypographyTokens.fromColors(dsColors);
  }

  DsLayoutTokens get dsLayout =>
      Theme.of(this).extension<DsLayoutTokens>() ?? DsLayoutTokens.standard;
}
