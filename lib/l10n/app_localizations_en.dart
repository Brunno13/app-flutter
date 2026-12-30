// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navMenu => 'Menu';

  @override
  String get navProfile => 'Profile';

  @override
  String get routeNotFoundTitle => 'Page not found';

  @override
  String get routeNotFoundMessage => 'This page is unavailable.';

  @override
  String get routeNotFoundGoHome => 'Go home';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homeSubtitle => 'Your account is ready to use.';

  @override
  String get loginWelcomeBack => 'Welcome back';

  @override
  String get loginEmailLabel => 'Your email';

  @override
  String get loginPasswordLabel => 'Your password';

  @override
  String get loginUnavailable =>
      'Sign-in is unavailable. This build has no server configured.';

  @override
  String get loginSignIn => 'Sign In';

  @override
  String get loginSigningIn => 'Signing in…';

  @override
  String get loginInvalidCredentials => 'Invalid email or password.';

  @override
  String get loginInvalidRequest => 'Check the sign-in fields and try again.';

  @override
  String get loginPermissionDenied => 'You do not have permission to sign in.';

  @override
  String get loginRateLimited => 'Too many attempts. Try again later.';

  @override
  String loginRetryAfter(int seconds) {
    final intl.NumberFormat secondsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Too many attempts. Try again in $secondsString seconds.',
      one: 'Too many attempts. Try again in 1 second.',
      zero: 'Too many attempts. Try again now.',
    );
    return '$_temp0';
  }

  @override
  String get loginServiceUnavailable =>
      'The service is temporarily unavailable. Try again later.';

  @override
  String get loginConnectionFailed =>
      'Could not reach the service. Check your connection.';

  @override
  String get loginSecureStorageFailed =>
      'The session could not be saved securely. Try again later.';

  @override
  String get loginTimedOut => 'The service did not respond in time.';

  @override
  String get loginCancelled => 'Sign-in was cancelled.';

  @override
  String get loginUnexpected => 'Sign-in failed. Try again later.';

  @override
  String get profileEditProfileData => 'Edit Profile Data';

  @override
  String get profileSecuritySessions => 'Security & Sessions';

  @override
  String get profileAppTheme => 'App Theme';

  @override
  String get profileAppThemeSubtitle => 'Choose how the app looks';

  @override
  String get profileThemeLight => 'Light';

  @override
  String get profileThemeDark => 'Dark';

  @override
  String get profileThemeAuto => 'Auto';

  @override
  String get profileOfflineMode => 'Offline Mode';

  @override
  String get profileOfflineSubtitle => 'Save data on device';

  @override
  String get profileSignOut => 'Sign Out';

  @override
  String get profileSignOutConfirmTitle => 'Sign out?';

  @override
  String get profileSignOutConfirmMessage =>
      'You will need to sign in again with your email and password to access your account.';

  @override
  String get profileComingSoon => 'Coming soon';

  @override
  String get profileAvatar => 'Profile photo';

  @override
  String get profileChangePhoto => 'Change Photo';

  @override
  String get profileTakePhoto => 'Take photo';

  @override
  String get profileChooseFromGallery => 'Choose from gallery';

  @override
  String get profileRemovePhoto => 'Remove photo';

  @override
  String get profileNameLabel => 'Name';

  @override
  String get profileSavingName => 'Saving…';

  @override
  String get profileNameInvalid => 'Enter a name with 1 to 100 characters.';

  @override
  String get profileImageInvalid =>
      'This image could not be processed. Choose another photo.';

  @override
  String get profileImageTooLarge =>
      'The photo exceeds the 2 MiB limit. Choose a smaller image.';

  @override
  String get profileConflict =>
      'Your profile was updated elsewhere. Review the latest data and try again.';

  @override
  String get profileSessionExpired =>
      'Your session expired. Sign in again to continue.';

  @override
  String get profileSessionRenewedRetry =>
      'Your session was renewed. Please try again.';

  @override
  String get profileAccountMissing =>
      'This account could not be found on the server.';

  @override
  String get profileStorageUnavailable =>
      'Photo storage is unavailable. You can still edit your name.';

  @override
  String get profileServiceUnavailable =>
      'The service is temporarily unavailable. Try again later.';

  @override
  String get profileConnectionFailed =>
      'Could not reach the service. Check your connection.';

  @override
  String get profileTimedOut => 'The service did not respond in time.';

  @override
  String get profileCancelled => 'The action was cancelled.';

  @override
  String get profileSyncFailed =>
      'Could not sync the profile on this device. Reload to check the latest changes.';

  @override
  String get profileUnexpected => 'The profile action failed. Try again later.';

  @override
  String get profileLoading => 'Loading profile…';

  @override
  String get profileRetry => 'Try again';

  @override
  String get editProfileTitle => 'Edit Profile Data';

  @override
  String get editProfilePhotoSection => 'Profile Photo';

  @override
  String get editProfilePhotoHint =>
      'Saves when chosen · JPG or PNG up to 2 MB';

  @override
  String get editProfilePhotoUpdated => 'Photo updated successfully.';

  @override
  String get editProfilePhotoRemoved => 'Photo removed successfully.';

  @override
  String get editProfilePersonalDataSection => 'Personal Data';

  @override
  String get editProfileNameHelper =>
      'This name is shown on the home screen and your profile.';

  @override
  String get profileErrorTitle => 'Unable to update profile';

  @override
  String get editProfileUpdateTitle => 'Update Profile';

  @override
  String get editProfileSaveChanges => 'Save Name';

  @override
  String get editProfileSaved => 'Name updated successfully.';

  @override
  String get securityTitle => 'Security & Sessions';

  @override
  String get securityCurrentPasswordHint => 'Enter your current password';

  @override
  String get securityNewPasswordHint => 'Enter your new password';

  @override
  String get securityErrorTitle => 'Security error';

  @override
  String get securityBiometricErrorTitle => 'Biometric authentication';

  @override
  String get securityPasswordUpdatedSnackbar =>
      'Password updated successfully.';

  @override
  String get securityRevokeSuccessSnackbar => 'Session revoked successfully.';

  @override
  String get securityRevokeOthersSuccessSnackbar =>
      'Other sessions revoked successfully.';

  @override
  String get securityChangePassword => 'Change Password';

  @override
  String get securityCurrentPassword => 'Current Password';

  @override
  String get securityNewPassword => 'New Password';

  @override
  String get securityUpdatePassword => 'Update Password';

  @override
  String get securityBiometricAuthentication => 'Biometric Authentication';

  @override
  String get securityBiometricUnlock => 'Biometric Unlock';

  @override
  String get securityBiometricSubtitleIos =>
      'Require Face ID or Touch ID when opening the app';

  @override
  String get securityBiometricSubtitleAndroid =>
      'Require fingerprint, face or other biometrics when opening the app';

  @override
  String get securityBiometricUnsupported =>
      'This device does not support biometric unlock.';

  @override
  String get securityBiometricNotEnrolled =>
      'Set up a biometric on this device to enable unlock.';

  @override
  String get securityBiometricQueryFailed =>
      'Biometric availability could not be verified. Try again later.';

  @override
  String get securityBiometricToggleReason =>
      'Confirm your identity to change biometric unlock.';

  @override
  String get securityBiometricUnlockReason =>
      'Confirm your identity to open the app.';

  @override
  String get securityBiometricCancelled =>
      'Biometric confirmation was cancelled.';

  @override
  String get securityBiometricFailed =>
      'Biometric confirmation failed. Try again.';

  @override
  String get securityBiometricLockedOut =>
      'Biometrics are temporarily locked. Try again later.';

  @override
  String get securityBiometricPermanentlyLockedOut =>
      'Biometrics are locked. Unlock your device in settings or sign out and sign in with your email and password.';

  @override
  String get securityBiometricReadFailed =>
      'Could not verify your biometric unlock setting on this device.';

  @override
  String get securityComingSoon => 'Coming soon';

  @override
  String get securityBiometricNotAvailable =>
      'Biometrics are no longer available on this device.';

  @override
  String get securityBiometricSaveFailed =>
      'Biometric unlock could not be saved on this device.';

  @override
  String get securityActiveSessions => 'Active Sessions';

  @override
  String get securityActiveSessionsDescription =>
      'Manage devices connected to your account.';

  @override
  String get securityShowPassword => 'Show password';

  @override
  String get securityHidePassword => 'Hide password';

  @override
  String get securityPasswordPolicyHint =>
      'Use 15 or more characters (up to 72 UTF-8 bytes), different from your current password.';

  @override
  String get securityPasswordEmpty =>
      'Enter both your current and new passwords.';

  @override
  String get securityPasswordTooShort =>
      'The new password must have at least 15 characters.';

  @override
  String get securityPasswordTooLong =>
      'The new password exceeds the 72-byte UTF-8 limit.';

  @override
  String get securityPasswordSameAsCurrent =>
      'Choose a new password different from your current one.';

  @override
  String get securityPasswordIncorrect => 'Your current password is incorrect.';

  @override
  String get securityPasswordRateLimited =>
      'Too many attempts. Try again later.';

  @override
  String securityPasswordRetryAfter(int seconds) {
    final intl.NumberFormat secondsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Too many attempts. Try again in $secondsString seconds.',
      one: 'Too many attempts. Try again in 1 second.',
      zero: 'Too many attempts. Try again now.',
    );
    return '$_temp0';
  }

  @override
  String get securityPasswordUpdating => 'Updating…';

  @override
  String get securityPasswordConfirmTitle => 'Update password?';

  @override
  String get securityPasswordConfirmMessage =>
      'Changing your password will sign out all other active devices.';

  @override
  String get securityPasswordSuccessTitle => 'Password updated';

  @override
  String get securityPasswordSuccessMessage =>
      'Your password has been changed. Other devices have been signed out.';

  @override
  String get securitySessionsLoading => 'Loading active sessions…';

  @override
  String get securityNoOtherSessions => 'No active sessions found';

  @override
  String get securityNoOtherActiveSessions => 'No other active sessions.';

  @override
  String get securityUnknownDevice => 'Unknown device';

  @override
  String get securityCurrentSession => 'Current session';

  @override
  String securitySessionIpLabel(String ip) {
    return 'IP: $ip';
  }

  @override
  String get securityRevokeSession => 'Revoke session';

  @override
  String get securityRevokeOtherSessions => 'Revoke all other sessions';

  @override
  String get securityRevokeConfirmTitle => 'Revoke session?';

  @override
  String get securityRevokeConfirmMessage =>
      'This device will need to sign in again.';

  @override
  String get securityRevokeCurrentConfirmMessage =>
      'You will be signed out of this device immediately.';

  @override
  String get securityRevokeOthersConfirmTitle => 'Revoke other sessions?';

  @override
  String get securityRevokeOthersConfirmMessage =>
      'All other devices will be signed out and will need to sign in again.';

  @override
  String get securityRevokeSuccessTitle => 'Session revoked';

  @override
  String get securityRevokeSuccessMessage =>
      'The selected device session has been revoked.';

  @override
  String get securityRevokeOthersSuccessTitle => 'Sessions revoked';

  @override
  String get securityRevokeOthersSuccessMessage =>
      'All other device sessions have been revoked.';

  @override
  String get securitySessionRenewedRetry =>
      'Your session was renewed. Please try again.';

  @override
  String get securitySessionRevoked =>
      'Your session is no longer active. Sign in again.';

  @override
  String get securityInvalidRequest => 'Check the details and try again.';

  @override
  String get securityConnectionFailed =>
      'Could not reach the service. Check your connection.';

  @override
  String get securityTimedOut => 'The service did not respond in time.';

  @override
  String get securityCancelled => 'The action was cancelled.';

  @override
  String get securityServiceUnavailable =>
      'The service is temporarily unavailable. Try again later.';

  @override
  String get securityUnexpected =>
      'The security action failed. Try again later.';

  @override
  String get securityRetry => 'Try again';

  @override
  String get dialogOk => 'OK';

  @override
  String get dialogConfirm => 'Confirm';

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get securityLockTitle => 'App locked';

  @override
  String get securityLockMessage => 'Confirm with biometrics to open the app.';

  @override
  String get securityLockRetry => 'Try again';

  @override
  String get securityLockSignOut => 'Sign Out';

  @override
  String get signOutRemoteUnconfirmed =>
      'Signed out locally; server revocation was not confirmed.';

  @override
  String get signOutProfileNotCleared =>
      'Could not erase the saved profile on this device.';

  @override
  String get signOutLocalBlocked =>
      'Saved credentials were blocked but could not be erased.';

  @override
  String get signOutLocalFailed =>
      'Could not remove or block saved credentials on this device.';

  @override
  String get themeSaveFailed => 'Theme changed, but could not be saved.';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesRenewing => 'Renewing session…';

  @override
  String get notesOpenFailed => 'Could not open notes. Reopen Notes to retry.';

  @override
  String get notesSaveFailed => 'Could not save changes. Please try again.';

  @override
  String get notesLoadFailed => 'Could not load notes. Reopen Notes to retry.';

  @override
  String get notesEmpty => 'No notes yet';

  @override
  String notesNewTitle(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Note $numberString';
  }

  @override
  String get notesAdd => 'Add note';

  @override
  String get notesDelete => 'Delete note';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginSubtitle => 'Sign in to your account to continue.';

  @override
  String get loginErrorTitle => 'Unable to sign in';

  @override
  String get loginInvalidCredentialsTitle => 'Invalid credentials';

  @override
  String get loginUnavailableTitle => 'Sign-in unavailable';

  @override
  String get serviceUnavailableTitle => 'Service unavailable';

  @override
  String get serviceUnavailableMessage =>
      'The service is not responding right now. Check your connection and try again.';

  @override
  String get actionTryAgain => 'Try again';

  @override
  String get loginNoAccountPrompt => 'Don\'t have an account?';

  @override
  String get loginSignUpLink => 'Sign Up';

  @override
  String get signUpTitle => 'Create account';

  @override
  String get signUpSubtitle => 'Enter your details to get started.';

  @override
  String get signUpNameLabel => 'Full name';

  @override
  String get signUpEmailLabel => 'Email';

  @override
  String get signUpPasswordLabel => 'Password';

  @override
  String get signUpPasswordHelper => 'Use at least 15 characters.';

  @override
  String get signUpConfirmPasswordLabel => 'Confirm password';

  @override
  String get signUpSubmit => 'Sign Up';

  @override
  String get signUpHaveAccountPrompt => 'Already have an account?';

  @override
  String get signUpSignInLink => 'Sign In';

  @override
  String get signUpNameError => 'Enter at least 2 characters.';

  @override
  String get signUpEmailError => 'Enter a valid email address.';

  @override
  String get signUpPasswordError => 'Password must be at least 15 characters.';

  @override
  String get signUpPasswordTooLongError =>
      'Password exceeds the 72-byte UTF-8 limit.';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionClose => 'Close';

  @override
  String get signUpConfirmPasswordError => 'Passwords do not match.';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String get resetPasswordSubtitle =>
      'Enter the email associated with your account and we will send a recovery link.';

  @override
  String get resetPasswordSendLink => 'Send Link';

  @override
  String get resetPasswordBackToLogin => 'Back to Login';

  @override
  String get homeOpenProfile => 'Open Profile';

  @override
  String get homeSummarySection => 'Summary';

  @override
  String get homeLoading => 'Loading home…';

  @override
  String get homeLoadErrorTitle => 'Could not load';

  @override
  String get homeLoadErrorDescription =>
      'Check your internet connection and try again.';

  @override
  String get homeEmptyTitle => 'No active summaries yet';

  @override
  String get homeEmptyDescription =>
      'As you use features in the Menu, summaries will appear here.';

  @override
  String get homeExploreMenu => 'Explore Menu';

  @override
  String get homeWidgetErrorMessage => 'Could not refresh this summary.';

  @override
  String get homeWidgetRetry => 'Retry';

  @override
  String get homeWidgetNoData => 'No summary data available yet.';

  @override
  String get homeWidgetSummaryFallback =>
      'No preview is available for this summary.';

  @override
  String get menuTitle => 'Menu';

  @override
  String get menuSubtitle => 'Access all available features';

  @override
  String get menuSearchPlaceholder => 'Search feature...';

  @override
  String get menuLoading => 'Loading features…';

  @override
  String get menuLoadErrorTitle => 'Could not load menu';

  @override
  String get menuLoadErrorDescription =>
      'Check your internet connection and try again.';

  @override
  String get menuEmptyTitle => 'No features available';

  @override
  String get menuEmptyDescription =>
      'There are no features enabled for your account right now.';

  @override
  String get menuSearchEmptyTitle => 'No feature found';

  @override
  String menuSearchEmptyDescription(String query) {
    return 'We found no results for \"$query\". Try another term.';
  }

  @override
  String get menuClearSearch => 'Clear search';

  @override
  String get menuUpdateBadge => 'Update';

  @override
  String get featureUpdateRequiredTitle => 'Update required';

  @override
  String get featureUpdateRequiredMessage =>
      'This feature requires a newer version of the app. Update to continue.';

  @override
  String get featureUpdateNotNow => 'Not now';

  @override
  String get featureUpdateAction => 'Update';

  @override
  String get featureAccessDeniedTitle => 'Access not allowed';

  @override
  String get featureAccessDeniedMessage =>
      'You no longer have permission to access this feature.';

  @override
  String get featureDisabledTitle => 'Feature unavailable';

  @override
  String get featureDisabledMessage => 'This feature is currently unavailable.';

  @override
  String get featureModuleUnavailable =>
      'This feature is not available in the app yet.';

  @override
  String get featureDialogAcknowledge => 'Got it';

  @override
  String get featureRateLimited =>
      'Too many requests. Wait a moment and try again.';

  @override
  String featureRateLimitedSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Too many requests. Try again in $seconds seconds.',
      one: 'Too many requests. Try again in 1 second.',
    );
    return '$_temp0';
  }

  @override
  String get profileSync => 'Sync';

  @override
  String profileSyncPendingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pending',
      one: '1 pending',
    );
    return '$_temp0';
  }

  @override
  String get profileSignOutPendingMessage =>
      'There are changes saved only on this device that have not been synced yet. If you sign out now, this data may be lost.';

  @override
  String get syncTitle => 'Sync';

  @override
  String get syncSectionTitle => 'Sync items';

  @override
  String get syncSectionSubtitleOnline => 'Tap an item to sync manually.';

  @override
  String get syncSectionSubtitleOffline =>
      'Waiting to reconnect before syncing.';

  @override
  String get syncOfflineTitle => 'No connection to server';

  @override
  String get syncOfflineMessage =>
      'Your changes remain saved on this device and will sync when the connection returns.';

  @override
  String get syncAppConfigTitle => 'App settings';

  @override
  String get syncAppConfigScope => 'Menu, profile and preferences';

  @override
  String get syncBadgeFeatured => 'Primary';

  @override
  String get syncBadgePending => 'Pending';

  @override
  String get syncBadgeError => 'Sync failed';

  @override
  String get syncStatusSyncing => 'Syncing...';

  @override
  String get syncErrorRetryHint => 'Tap to try again.';

  @override
  String syncLastSyncedAt(String date, String time) {
    return 'Synced: $date · $time';
  }

  @override
  String get syncNeverSynced => 'Not synced yet';

  @override
  String get syncActionAll => 'Sync all';

  @override
  String get syncAppConfigSuccessSnackbar => 'App settings synced.';

  @override
  String get syncAppConfigErrorSnackbar => 'Failed to sync app settings.';

  @override
  String syncItemSuccessSnackbar(String name) {
    return '$name: sync complete.';
  }

  @override
  String syncItemErrorSnackbar(String name) {
    return 'Failed to sync $name.';
  }

  @override
  String get syncAllSuccessSnackbar => 'All items have been synced.';

  @override
  String get syncAllPartialErrorSnackbar => 'Some items could not be synced.';
}
