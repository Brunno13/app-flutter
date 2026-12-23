import 'package:app_flutter/features/security/security.dart';
import 'package:flutter/material.dart';

/// A [SecurityView] with static state for tests that only need the screen
/// rendered (navigation, localization, layout, interactions), without a
/// view-model.
Widget staticSecurityView({
  bool isLoading = false,
  BiometricAvailability? availability = BiometricAvailability.available,
  bool switchIsOn = false,
  bool canToggle = true,
  SecurityFeedback? feedback,
  ValueChanged<bool>? onToggle,
}) => SecurityView(
  isLoading: isLoading,
  availability: availability,
  switchIsOn: switchIsOn,
  canToggle: canToggle,
  feedback: feedback,
  onToggle: onToggle ?? (_) {},
);
