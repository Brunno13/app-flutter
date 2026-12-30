import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// Bottom navigation destination for the home screen.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Bottom navigation destination for the dynamic features menu screen.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get navMenu;

  /// Bottom navigation destination for the profile screen.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// Title of the page shown for an unknown location.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get routeNotFoundTitle;

  /// Body of the page shown for an unknown location.
  ///
  /// In en, this message translates to:
  /// **'This page is unavailable.'**
  String get routeNotFoundMessage;

  /// Action on the unknown-location page that returns to the home route.
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get routeNotFoundGoHome;

  /// Greeting on the home screen. The name is user content and is never translated.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String homeGreeting(String name);

  /// Neutral supporting subtitle below the greeting on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready to use.'**
  String get homeSubtitle;

  /// Heading of the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginWelcomeBack;

  /// Label of the email field on the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get loginEmailLabel;

  /// Label of the password field on the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get loginPasswordLabel;

  /// Notice shown when the sign-in form has no server configured.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is unavailable. This build has no server configured.'**
  String get loginUnavailable;

  /// Submit action of the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get loginSignIn;

  /// Sign-in submit action while a request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get loginSigningIn;

  /// Sign-in failure guidance when the credentials are rejected.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get loginInvalidCredentials;

  /// Sign-in failure guidance when the request is malformed.
  ///
  /// In en, this message translates to:
  /// **'Check the sign-in fields and try again.'**
  String get loginInvalidRequest;

  /// Sign-in failure guidance when the server denies permission.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to sign in.'**
  String get loginPermissionDenied;

  /// Sign-in failure guidance when rate limited without a retry delay.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get loginRateLimited;

  /// Sign-in failure guidance when rate limited with a retry delay in seconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =0{Too many attempts. Try again now.} one{Too many attempts. Try again in 1 second.} other{Too many attempts. Try again in {seconds} seconds.}}'**
  String loginRetryAfter(int seconds);

  /// Sign-in failure guidance when the service fails.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable. Try again later.'**
  String get loginServiceUnavailable;

  /// Sign-in failure guidance when the service cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the service. Check your connection.'**
  String get loginConnectionFailed;

  /// Sign-in failure guidance when the session cannot be stored securely.
  ///
  /// In en, this message translates to:
  /// **'The session could not be saved securely. Try again later.'**
  String get loginSecureStorageFailed;

  /// Sign-in failure guidance when the request times out.
  ///
  /// In en, this message translates to:
  /// **'The service did not respond in time.'**
  String get loginTimedOut;

  /// Sign-in failure guidance when the request was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get loginCancelled;

  /// Sign-in failure guidance for any other failure.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Try again later.'**
  String get loginUnexpected;

  /// Profile option that opens the name editing dialog.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile Data'**
  String get profileEditProfileData;

  /// Profile option that opens the security and sessions screen.
  ///
  /// In en, this message translates to:
  /// **'Security & Sessions'**
  String get profileSecuritySessions;

  /// Profile option group for the app theme choice.
  ///
  /// In en, this message translates to:
  /// **'App Theme'**
  String get profileAppTheme;

  /// Supporting subtitle of the theme selector card in Profile.
  ///
  /// In en, this message translates to:
  /// **'Choose how the app looks'**
  String get profileAppThemeSubtitle;

  /// Theme choice label for the fixed light theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get profileThemeLight;

  /// Theme choice label for the fixed dark theme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get profileThemeDark;

  /// Theme choice label for following the system theme; the saved value stays 'auto'.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get profileThemeAuto;

  /// Disabled profile option for offline mode.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get profileOfflineMode;

  /// Subtitle of the disabled offline-mode option.
  ///
  /// In en, this message translates to:
  /// **'Save data on device'**
  String get profileOfflineSubtitle;

  /// Action on the profile screen that ends the session.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get profileSignOut;

  /// Heading of the destructive confirmation dialog before signing out.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get profileSignOutConfirmTitle;

  /// Body of the destructive confirmation dialog before signing out.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again with your email and password to access your account.'**
  String get profileSignOutConfirmMessage;

  /// Accessibility hint for disabled profile options.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get profileComingSoon;

  /// Accessibility label of the profile avatar image.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profileAvatar;

  /// Label of the button that opens the photo source sheet on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'Change Photo'**
  String get profileChangePhoto;

  /// Action in the photo sheet that opens the camera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get profileTakePhoto;

  /// Action in the photo sheet that opens the system photo picker.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get profileChooseFromGallery;

  /// Action in the photo sheet that removes the current profile photo.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get profileRemovePhoto;

  /// Label of the display name field on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileNameLabel;

  /// Name editing submit action while the request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get profileSavingName;

  /// Guidance when the display name is empty or exceeds the contract bound.
  ///
  /// In en, this message translates to:
  /// **'Enter a name with 1 to 100 characters.'**
  String get profileNameInvalid;

  /// Guidance when the selected image cannot be processed into the contract shape.
  ///
  /// In en, this message translates to:
  /// **'This image could not be processed. Choose another photo.'**
  String get profileImageInvalid;

  /// Guidance when the selected image exceeds the stored size bound.
  ///
  /// In en, this message translates to:
  /// **'The photo exceeds the 2 MiB limit. Choose a smaller image.'**
  String get profileImageTooLarge;

  /// Guidance when the profile was updated concurrently elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Your profile was updated elsewhere. Review the latest data and try again.'**
  String get profileConflict;

  /// Guidance when the session is no longer valid.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again to continue.'**
  String get profileSessionExpired;

  /// Guidance when a write received 401 and the session was renewed without repeating the write automatically.
  ///
  /// In en, this message translates to:
  /// **'Your session was renewed. Please try again.'**
  String get profileSessionRenewedRetry;

  /// Guidance when the server reports the account as missing.
  ///
  /// In en, this message translates to:
  /// **'This account could not be found on the server.'**
  String get profileAccountMissing;

  /// Guidance when photo storage is unavailable; name editing stays available.
  ///
  /// In en, this message translates to:
  /// **'Photo storage is unavailable. You can still edit your name.'**
  String get profileStorageUnavailable;

  /// Guidance when the service fails.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable. Try again later.'**
  String get profileServiceUnavailable;

  /// Guidance when the service cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the service. Check your connection.'**
  String get profileConnectionFailed;

  /// Guidance when the request times out.
  ///
  /// In en, this message translates to:
  /// **'The service did not respond in time.'**
  String get profileTimedOut;

  /// Guidance when the action was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The action was cancelled.'**
  String get profileCancelled;

  /// Profile snapshot sync failure after a server response.
  ///
  /// In en, this message translates to:
  /// **'Could not sync the profile on this device. Reload to check the latest changes.'**
  String get profileSyncFailed;

  /// Guidance for any other profile failure.
  ///
  /// In en, this message translates to:
  /// **'The profile action failed. Try again later.'**
  String get profileUnexpected;

  /// Message shown while the profile is being read.
  ///
  /// In en, this message translates to:
  /// **'Loading profile…'**
  String get profileLoading;

  /// Action that repeats the failed profile read.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get profileRetry;

  /// Title of the edit profile screen app bar.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile Data'**
  String get editProfileTitle;

  /// Heading of the profile photo section on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'Profile Photo'**
  String get editProfilePhotoSection;

  /// Caption below the Change Photo button explaining immediate upload and file rules.
  ///
  /// In en, this message translates to:
  /// **'Saves when chosen · JPG or PNG up to 2 MB'**
  String get editProfilePhotoHint;

  /// Snackbar confirmation shown after updating the profile photo.
  ///
  /// In en, this message translates to:
  /// **'Photo updated successfully.'**
  String get editProfilePhotoUpdated;

  /// Snackbar confirmation shown after removing the profile photo.
  ///
  /// In en, this message translates to:
  /// **'Photo removed successfully.'**
  String get editProfilePhotoRemoved;

  /// Heading of the personal data section on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'Personal Data'**
  String get editProfilePersonalDataSection;

  /// Helper text under the display name field on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'This name is shown on the home screen and your profile.'**
  String get editProfileNameHelper;

  /// Title of inline error alerts on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'Unable to update profile'**
  String get profileErrorTitle;

  /// Heading above the display name field on the edit profile screen.
  ///
  /// In en, this message translates to:
  /// **'Update Profile'**
  String get editProfileUpdateTitle;

  /// Action that submits the edited display name.
  ///
  /// In en, this message translates to:
  /// **'Save Name'**
  String get editProfileSaveChanges;

  /// Confirmation message shown after saving the display name.
  ///
  /// In en, this message translates to:
  /// **'Name updated successfully.'**
  String get editProfileSaved;

  /// Title of the security screen app bar.
  ///
  /// In en, this message translates to:
  /// **'Security & Sessions'**
  String get securityTitle;

  /// Placeholder text inside the current password field.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password'**
  String get securityCurrentPasswordHint;

  /// Placeholder text inside the new password field.
  ///
  /// In en, this message translates to:
  /// **'Enter your new password'**
  String get securityNewPasswordHint;

  /// Title of inline error alerts on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Security error'**
  String get securityErrorTitle;

  /// Title of inline error alerts for biometric feedback.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication'**
  String get securityBiometricErrorTitle;

  /// Snackbar confirmation shown after changing the password.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully.'**
  String get securityPasswordUpdatedSnackbar;

  /// Snackbar confirmation shown after revoking a single session.
  ///
  /// In en, this message translates to:
  /// **'Session revoked successfully.'**
  String get securityRevokeSuccessSnackbar;

  /// Snackbar confirmation shown after revoking all other sessions.
  ///
  /// In en, this message translates to:
  /// **'Other sessions revoked successfully.'**
  String get securityRevokeOthersSuccessSnackbar;

  /// Heading of the planned password change section on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get securityChangePassword;

  /// Label of the disabled current password field on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get securityCurrentPassword;

  /// Label of the disabled new password field on the security screen.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get securityNewPassword;

  /// Label of the disabled password update button on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get securityUpdatePassword;

  /// Heading of the biometric section on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Biometric Authentication'**
  String get securityBiometricAuthentication;

  /// Title of the biometric unlock card on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Biometric Unlock'**
  String get securityBiometricUnlock;

  /// Subtitle of the biometric unlock card on Apple platforms.
  ///
  /// In en, this message translates to:
  /// **'Require Face ID or Touch ID when opening the app'**
  String get securityBiometricSubtitleIos;

  /// Subtitle of the biometric unlock card on Android and other platforms.
  ///
  /// In en, this message translates to:
  /// **'Require fingerprint, face or other biometrics when opening the app'**
  String get securityBiometricSubtitleAndroid;

  /// Guidance when the device has no biometric hardware.
  ///
  /// In en, this message translates to:
  /// **'This device does not support biometric unlock.'**
  String get securityBiometricUnsupported;

  /// Guidance when the device has no enrolled biometric.
  ///
  /// In en, this message translates to:
  /// **'Set up a biometric on this device to enable unlock.'**
  String get securityBiometricNotEnrolled;

  /// Guidance when the biometric availability query fails.
  ///
  /// In en, this message translates to:
  /// **'Biometric availability could not be verified. Try again later.'**
  String get securityBiometricQueryFailed;

  /// Reason shown by the native biometric prompt when changing the unlock preference.
  ///
  /// In en, this message translates to:
  /// **'Confirm your identity to change biometric unlock.'**
  String get securityBiometricToggleReason;

  /// Reason shown by the native biometric prompt when unlocking the app after a cold start.
  ///
  /// In en, this message translates to:
  /// **'Confirm your identity to open the app.'**
  String get securityBiometricUnlockReason;

  /// Feedback after a cancelled biometric confirmation.
  ///
  /// In en, this message translates to:
  /// **'Biometric confirmation was cancelled.'**
  String get securityBiometricCancelled;

  /// Feedback after a failed biometric confirmation.
  ///
  /// In en, this message translates to:
  /// **'Biometric confirmation failed. Try again.'**
  String get securityBiometricFailed;

  /// Feedback after a temporary biometric lockout.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are temporarily locked. Try again later.'**
  String get securityBiometricLockedOut;

  /// Feedback after a permanent biometric lockout requiring device unlock or email and password sign-in.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are locked. Unlock your device in settings or sign out and sign in with your email and password.'**
  String get securityBiometricPermanentlyLockedOut;

  /// Feedback when the persisted biometric unlock preference cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Could not verify your biometric unlock setting on this device.'**
  String get securityBiometricReadFailed;

  /// Accessibility hint for planned, disabled controls on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get securityComingSoon;

  /// Feedback when biometrics were removed after being enabled.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are no longer available on this device.'**
  String get securityBiometricNotAvailable;

  /// Warning when the biometric unlock preference could not be persisted.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock could not be saved on this device.'**
  String get securityBiometricSaveFailed;

  /// Heading of the planned active sessions section on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Active Sessions'**
  String get securityActiveSessions;

  /// Description of the active sessions section on the security screen.
  ///
  /// In en, this message translates to:
  /// **'Manage devices connected to your account.'**
  String get securityActiveSessionsDescription;

  /// Tooltip for revealing a password field.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get securityShowPassword;

  /// Tooltip for obscuring a password field.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get securityHidePassword;

  /// Helper text describing the password policy.
  ///
  /// In en, this message translates to:
  /// **'Use 15 or more characters (up to 72 UTF-8 bytes), different from your current password.'**
  String get securityPasswordPolicyHint;

  /// Validation error when either password field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter both your current and new passwords.'**
  String get securityPasswordEmpty;

  /// Validation error when the new password has fewer than 15 Unicode code points.
  ///
  /// In en, this message translates to:
  /// **'The new password must have at least 15 characters.'**
  String get securityPasswordTooShort;

  /// Validation error when the new password exceeds 72 UTF-8 bytes.
  ///
  /// In en, this message translates to:
  /// **'The new password exceeds the 72-byte UTF-8 limit.'**
  String get securityPasswordTooLong;

  /// Validation error when the new password matches the current password.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password different from your current one.'**
  String get securityPasswordSameAsCurrent;

  /// Error when the server rejects the current password.
  ///
  /// In en, this message translates to:
  /// **'Your current password is incorrect.'**
  String get securityPasswordIncorrect;

  /// Error when password change is rate limited without a retry delay.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get securityPasswordRateLimited;

  /// Error when password change is rate limited with a retry delay in seconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =0{Too many attempts. Try again now.} one{Too many attempts. Try again in 1 second.} other{Too many attempts. Try again in {seconds} seconds.}}'**
  String securityPasswordRetryAfter(int seconds);

  /// Update Password button label while the request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get securityPasswordUpdating;

  /// Confirmation dialog title before changing the password.
  ///
  /// In en, this message translates to:
  /// **'Update password?'**
  String get securityPasswordConfirmTitle;

  /// Confirmation dialog message before changing the password.
  ///
  /// In en, this message translates to:
  /// **'Changing your password will sign out all other active devices.'**
  String get securityPasswordConfirmMessage;

  /// Success dialog title after changing the password.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get securityPasswordSuccessTitle;

  /// Success dialog message after changing the password.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed. Other devices have been signed out.'**
  String get securityPasswordSuccessMessage;

  /// Status text while active sessions are being loaded.
  ///
  /// In en, this message translates to:
  /// **'Loading active sessions…'**
  String get securitySessionsLoading;

  /// Empty state title when no active sessions are returned.
  ///
  /// In en, this message translates to:
  /// **'No active sessions found'**
  String get securityNoOtherSessions;

  /// Subtle info card shown below the current session when no other devices are signed in.
  ///
  /// In en, this message translates to:
  /// **'No other active sessions.'**
  String get securityNoOtherActiveSessions;

  /// Fallback label when a session has no user agent.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get securityUnknownDevice;

  /// Badge identifying the active device session.
  ///
  /// In en, this message translates to:
  /// **'Current session'**
  String get securityCurrentSession;

  /// IP address label on an active session card.
  ///
  /// In en, this message translates to:
  /// **'IP: {ip}'**
  String securitySessionIpLabel(String ip);

  /// Tooltip for revoking a single active session.
  ///
  /// In en, this message translates to:
  /// **'Revoke session'**
  String get securityRevokeSession;

  /// Action button that revokes all sessions except the current one.
  ///
  /// In en, this message translates to:
  /// **'Revoke all other sessions'**
  String get securityRevokeOtherSessions;

  /// Confirmation dialog title before revoking a single session.
  ///
  /// In en, this message translates to:
  /// **'Revoke session?'**
  String get securityRevokeConfirmTitle;

  /// Confirmation dialog message before revoking another session.
  ///
  /// In en, this message translates to:
  /// **'This device will need to sign in again.'**
  String get securityRevokeConfirmMessage;

  /// Confirmation dialog message before revoking the current session.
  ///
  /// In en, this message translates to:
  /// **'You will be signed out of this device immediately.'**
  String get securityRevokeCurrentConfirmMessage;

  /// Confirmation dialog title before revoking all other sessions.
  ///
  /// In en, this message translates to:
  /// **'Revoke other sessions?'**
  String get securityRevokeOthersConfirmTitle;

  /// Confirmation dialog message before revoking all other sessions.
  ///
  /// In en, this message translates to:
  /// **'All other devices will be signed out and will need to sign in again.'**
  String get securityRevokeOthersConfirmMessage;

  /// Success dialog title after revoking a session.
  ///
  /// In en, this message translates to:
  /// **'Session revoked'**
  String get securityRevokeSuccessTitle;

  /// Success dialog message after revoking a session.
  ///
  /// In en, this message translates to:
  /// **'The selected device session has been revoked.'**
  String get securityRevokeSuccessMessage;

  /// Success dialog title after revoking all other sessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions revoked'**
  String get securityRevokeOthersSuccessTitle;

  /// Success dialog message after revoking all other sessions.
  ///
  /// In en, this message translates to:
  /// **'All other device sessions have been revoked.'**
  String get securityRevokeOthersSuccessMessage;

  /// Error when a write received 401 and the session was renewed without repeating automatically.
  ///
  /// In en, this message translates to:
  /// **'Your session was renewed. Please try again.'**
  String get securitySessionRenewedRetry;

  /// Error when the current session was revoked.
  ///
  /// In en, this message translates to:
  /// **'Your session is no longer active. Sign in again.'**
  String get securitySessionRevoked;

  /// Error when the server rejects a malformed security request.
  ///
  /// In en, this message translates to:
  /// **'Check the details and try again.'**
  String get securityInvalidRequest;

  /// Error when the service cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the service. Check your connection.'**
  String get securityConnectionFailed;

  /// Error when a security request times out.
  ///
  /// In en, this message translates to:
  /// **'The service did not respond in time.'**
  String get securityTimedOut;

  /// Error when a security action was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The action was cancelled.'**
  String get securityCancelled;

  /// Error when the service returns a server error.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable. Try again later.'**
  String get securityServiceUnavailable;

  /// Fallback error for unexpected security failures.
  ///
  /// In en, this message translates to:
  /// **'The security action failed. Try again later.'**
  String get securityUnexpected;

  /// Action to retry loading active sessions.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get securityRetry;

  /// Primary acknowledgment label for modal notice dialogs.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get dialogOk;

  /// Primary confirmation label for modal confirmation dialogs.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get dialogConfirm;

  /// Secondary cancel label for modal confirmation dialogs.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// Title of the biometric lock screen shown after a cold start.
  ///
  /// In en, this message translates to:
  /// **'App locked'**
  String get securityLockTitle;

  /// Instruction on the biometric lock screen shown after a cold start.
  ///
  /// In en, this message translates to:
  /// **'Confirm with biometrics to open the app.'**
  String get securityLockMessage;

  /// Action that repeats a failed biometric unlock attempt.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get securityLockRetry;

  /// Action on the biometric lock screen that ends the session and returns to sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get securityLockSignOut;

  /// Warning after sign-out when the server did not confirm revocation.
  ///
  /// In en, this message translates to:
  /// **'Signed out locally; server revocation was not confirmed.'**
  String get signOutRemoteUnconfirmed;

  /// Warning after sign-out when the saved profile could not be erased.
  ///
  /// In en, this message translates to:
  /// **'Could not erase the saved profile on this device.'**
  String get signOutProfileNotCleared;

  /// Warning after sign-out when credentials were blocked but not erased.
  ///
  /// In en, this message translates to:
  /// **'Saved credentials were blocked but could not be erased.'**
  String get signOutLocalBlocked;

  /// Warning after sign-out when credentials could not be removed or blocked.
  ///
  /// In en, this message translates to:
  /// **'Could not remove or block saved credentials on this device.'**
  String get signOutLocalFailed;

  /// Warning after a theme change that could not be persisted.
  ///
  /// In en, this message translates to:
  /// **'Theme changed, but could not be saved.'**
  String get themeSaveFailed;

  /// Title of the notes screen.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// Message shown on the notes screen while the session is renewed.
  ///
  /// In en, this message translates to:
  /// **'Renewing session…'**
  String get notesRenewing;

  /// Error shown when the notes store could not be opened.
  ///
  /// In en, this message translates to:
  /// **'Could not open notes. Reopen Notes to retry.'**
  String get notesOpenFailed;

  /// Error shown when a notes change could not be saved.
  ///
  /// In en, this message translates to:
  /// **'Could not save changes. Please try again.'**
  String get notesSaveFailed;

  /// Error shown when notes could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Could not load notes. Reopen Notes to retry.'**
  String get notesLoadFailed;

  /// Empty-state message of the notes list.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmpty;

  /// Title generated for a newly added note; the number is locale-formatted before use.
  ///
  /// In en, this message translates to:
  /// **'Note {number}'**
  String notesNewTitle(int number);

  /// Accessibility label of the add-note action.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get notesAdd;

  /// Accessibility label of the delete-note action for a note.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get notesDelete;

  /// Link on the sign-in screen that opens password recovery.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get loginForgotPassword;

  /// Supporting subtitle below the welcome heading on the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your account to continue.'**
  String get loginSubtitle;

  /// Title of the inline error alert on the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in'**
  String get loginErrorTitle;

  /// Title of the inline error alert when sign-in credentials are rejected.
  ///
  /// In en, this message translates to:
  /// **'Invalid credentials'**
  String get loginInvalidCredentialsTitle;

  /// Title of the notice alert when no API server is configured.
  ///
  /// In en, this message translates to:
  /// **'Sign-in unavailable'**
  String get loginUnavailableTitle;

  /// Title of the inline error alert when a backend service is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Service unavailable'**
  String get serviceUnavailableTitle;

  /// Unified inline error message shown across screens when the backend service is unreachable, times out, or fails to respond.
  ///
  /// In en, this message translates to:
  /// **'The service is not responding right now. Check your connection and try again.'**
  String get serviceUnavailableMessage;

  /// Standard inline action label used inside error alerts to repeat a failed request.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionTryAgain;

  /// Footer prompt on the sign-in screen before the sign-up link.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get loginNoAccountPrompt;

  /// Link on the sign-in screen that opens account creation.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get loginSignUpLink;

  /// Heading of the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUpTitle;

  /// Supporting subtitle on the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Enter your details to get started.'**
  String get signUpSubtitle;

  /// Label of the full name field on the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get signUpNameLabel;

  /// Label of the email field on the create-account and reset-password screens.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signUpEmailLabel;

  /// Label of the password field on the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signUpPasswordLabel;

  /// Helper text under the password field on the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Use at least 15 characters.'**
  String get signUpPasswordHelper;

  /// Label of the password confirmation field on the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get signUpConfirmPasswordLabel;

  /// Primary submit action on the create-account screen.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUpSubmit;

  /// Footer prompt on the create-account screen before the sign-in link.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get signUpHaveAccountPrompt;

  /// Link on the create-account screen that returns to sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signUpSignInLink;

  /// Validation error when the full name is too short.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters.'**
  String get signUpNameError;

  /// Validation error when the email format is invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get signUpEmailError;

  /// Validation error when the password is shorter than 15 characters.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 15 characters.'**
  String get signUpPasswordError;

  /// Validation error when the password exceeds 72 UTF-8 bytes.
  ///
  /// In en, this message translates to:
  /// **'Password exceeds the 72-byte UTF-8 limit.'**
  String get signUpPasswordTooLongError;

  /// Accessibility label for clearing a text input field.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get actionClear;

  /// Accessibility label for closing a modal sheet or banner.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// Validation error when password confirmation does not match.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get signUpConfirmPasswordError;

  /// Heading of the password reset screen.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordTitle;

  /// Supporting guidance text on the password reset screen.
  ///
  /// In en, this message translates to:
  /// **'Enter the email associated with your account and we will send a recovery link.'**
  String get resetPasswordSubtitle;

  /// Primary submit action on the password reset screen.
  ///
  /// In en, this message translates to:
  /// **'Send Link'**
  String get resetPasswordSendLink;

  /// Secondary action on the password reset screen that returns to sign-in.
  ///
  /// In en, this message translates to:
  /// **'Back to Login'**
  String get resetPasswordBackToLogin;

  /// Accessibility label for the compact avatar button on the home screen that opens Profile.
  ///
  /// In en, this message translates to:
  /// **'Open Profile'**
  String get homeOpenProfile;

  /// Section heading above the home summary widget cards.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get homeSummarySection;

  /// Accessibility label announcing that the home screen is loading.
  ///
  /// In en, this message translates to:
  /// **'Loading home…'**
  String get homeLoading;

  /// Title of the full-screen error state when the home feed fails to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get homeLoadErrorTitle;

  /// Description of the full-screen error state when the home feed fails to load.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get homeLoadErrorDescription;

  /// Title of the empty state shown when no home widgets are active.
  ///
  /// In en, this message translates to:
  /// **'No active summaries yet'**
  String get homeEmptyTitle;

  /// Description of the empty state shown when no home widgets are active.
  ///
  /// In en, this message translates to:
  /// **'As you use features in the Menu, summaries will appear here.'**
  String get homeEmptyDescription;

  /// Primary action in the home empty state that opens the Menu tab.
  ///
  /// In en, this message translates to:
  /// **'Explore Menu'**
  String get homeExploreMenu;

  /// Inline error message inside an unavailable home widget card.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh this summary.'**
  String get homeWidgetErrorMessage;

  /// Inline retry button inside an unavailable home widget card.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get homeWidgetRetry;

  /// Fallback text inside an active home widget card with null summary.
  ///
  /// In en, this message translates to:
  /// **'No summary data available yet.'**
  String get homeWidgetNoData;

  /// Safe fallback text for a home widget whose featureId or schemaVersion has no registered renderer yet.
  ///
  /// In en, this message translates to:
  /// **'No preview is available for this summary.'**
  String get homeWidgetSummaryFallback;

  /// Heading of the dynamic features menu screen.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menuTitle;

  /// Supporting subtitle on the dynamic features menu screen.
  ///
  /// In en, this message translates to:
  /// **'Access all available features'**
  String get menuSubtitle;

  /// Placeholder text for the local search field in the Menu screen.
  ///
  /// In en, this message translates to:
  /// **'Search feature...'**
  String get menuSearchPlaceholder;

  /// Accessibility label announcing that the Menu catalog is loading.
  ///
  /// In en, this message translates to:
  /// **'Loading features…'**
  String get menuLoading;

  /// Title of the error state when GET /app/menu fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load menu'**
  String get menuLoadErrorTitle;

  /// Description of the error state when GET /app/menu fails.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get menuLoadErrorDescription;

  /// Title shown when the Menu catalog returns zero groups.
  ///
  /// In en, this message translates to:
  /// **'No features available'**
  String get menuEmptyTitle;

  /// Description shown when the Menu catalog returns zero groups.
  ///
  /// In en, this message translates to:
  /// **'There are no features enabled for your account right now.'**
  String get menuEmptyDescription;

  /// Title shown when local Menu search yields no matching items.
  ///
  /// In en, this message translates to:
  /// **'No feature found'**
  String get menuSearchEmptyTitle;

  /// Description shown when local Menu search yields no matching items.
  ///
  /// In en, this message translates to:
  /// **'We found no results for \"{query}\". Try another term.'**
  String menuSearchEmptyDescription(String query);

  /// Button label that clears the local search query in the Menu screen.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get menuClearSearch;

  /// Discreet neutral badge shown on Menu rows requiring a newer app version.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get menuUpdateBadge;

  /// Dialog title shown when minAppVersion is newer than the installed app version.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get featureUpdateRequiredTitle;

  /// Dialog message shown when minAppVersion is newer than the installed app version.
  ///
  /// In en, this message translates to:
  /// **'This feature requires a newer version of the app. Update to continue.'**
  String get featureUpdateRequiredMessage;

  /// Secondary cancel button on the update-required dialog.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get featureUpdateNotNow;

  /// Primary button on the update-required dialog that opens the app store.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get featureUpdateAction;

  /// Dialog title for transient 403 FEATURE_ACCESS_DENIED responses.
  ///
  /// In en, this message translates to:
  /// **'Access not allowed'**
  String get featureAccessDeniedTitle;

  /// Dialog message for transient 403 FEATURE_ACCESS_DENIED responses.
  ///
  /// In en, this message translates to:
  /// **'You no longer have permission to access this feature.'**
  String get featureAccessDeniedMessage;

  /// Dialog title for transient 403 FEATURE_DISABLED responses.
  ///
  /// In en, this message translates to:
  /// **'Feature unavailable'**
  String get featureDisabledTitle;

  /// Dialog message for transient 403 FEATURE_DISABLED responses.
  ///
  /// In en, this message translates to:
  /// **'This feature is currently unavailable.'**
  String get featureDisabledMessage;

  /// Notice when the catalog entry has no app module yet.
  ///
  /// In en, this message translates to:
  /// **'This feature is not available in the app yet.'**
  String get featureModuleUnavailable;

  /// Single full-width dismiss action for info dialogs.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get featureDialogAcknowledge;

  /// Message shown when 429 RATE_LIMIT_EXCEEDED has no valid Retry-After duration.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait a moment and try again.'**
  String get featureRateLimited;

  /// Message shown when 429 RATE_LIMIT_EXCEEDED includes Retry-After in seconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, one{Too many requests. Try again in 1 second.} other{Too many requests. Try again in {seconds} seconds.}}'**
  String featureRateLimitedSeconds(int seconds);

  /// Profile menu entry opening the Synchronization Center screen.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get profileSync;

  /// Combined warning badge on the Profile Sync row counting pending modules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 pending} other{{count} pending}}'**
  String profileSyncPendingCount(int count);

  /// Destructive sign-out dialog message when local unsynced changes exist.
  ///
  /// In en, this message translates to:
  /// **'There are changes saved only on this device that have not been synced yet. If you sign out now, this data may be lost.'**
  String get profileSignOutPendingMessage;

  /// AppBar title of the Synchronization Center screen.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// Heading above the grouped list of sync modules.
  ///
  /// In en, this message translates to:
  /// **'Sync items'**
  String get syncSectionTitle;

  /// Supporting subtitle on the Sync screen while online.
  ///
  /// In en, this message translates to:
  /// **'Tap an item to sync manually.'**
  String get syncSectionSubtitleOnline;

  /// Supporting subtitle on the Sync screen while offline.
  ///
  /// In en, this message translates to:
  /// **'Waiting to reconnect before syncing.'**
  String get syncSectionSubtitleOffline;

  /// Warning alert title shown on the Sync screen while offline.
  ///
  /// In en, this message translates to:
  /// **'No connection to server'**
  String get syncOfflineTitle;

  /// Warning alert body shown on the Sync screen while offline.
  ///
  /// In en, this message translates to:
  /// **'Your changes remain saved on this device and will sync when the connection returns.'**
  String get syncOfflineMessage;

  /// Title of the fixed featured synchronization item.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get syncAppConfigTitle;

  /// Scope summary line below the featured App settings sync item.
  ///
  /// In en, this message translates to:
  /// **'Menu, profile and preferences'**
  String get syncAppConfigScope;

  /// Badge identifying the fixed featured synchronization item.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get syncBadgeFeatured;

  /// Textual badge indicating a module has unsynced local changes.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get syncBadgePending;

  /// Badge indicating an isolated synchronization error on a module.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get syncBadgeError;

  /// Inline status and button label while synchronization is running.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncStatusSyncing;

  /// Hint displayed below a sync item after a failed attempt.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again.'**
  String get syncErrorRetryHint;

  /// Single-line timestamp displaying the last successful sync instant.
  ///
  /// In en, this message translates to:
  /// **'Synced: {date} · {time}'**
  String syncLastSyncedAt(String date, String time);

  /// Fallback timestamp text before a module completes its first sync.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncNeverSynced;

  /// Primary full-width CTA triggering batch synchronization.
  ///
  /// In en, this message translates to:
  /// **'Sync all'**
  String get syncActionAll;

  /// Success snackbar displayed after syncing the featured App settings item.
  ///
  /// In en, this message translates to:
  /// **'App settings synced.'**
  String get syncAppConfigSuccessSnackbar;

  /// Error snackbar displayed after failing to sync the featured App settings item.
  ///
  /// In en, this message translates to:
  /// **'Failed to sync app settings.'**
  String get syncAppConfigErrorSnackbar;

  /// Success snackbar displayed after syncing a feature module.
  ///
  /// In en, this message translates to:
  /// **'{name}: sync complete.'**
  String syncItemSuccessSnackbar(String name);

  /// Error snackbar displayed after failing to sync a feature module.
  ///
  /// In en, this message translates to:
  /// **'Failed to sync {name}.'**
  String syncItemErrorSnackbar(String name);

  /// Success snackbar displayed when Sync all succeeds for every module.
  ///
  /// In en, this message translates to:
  /// **'All items have been synced.'**
  String get syncAllSuccessSnackbar;

  /// Warning snackbar displayed when Sync all finishes with one or more failures.
  ///
  /// In en, this message translates to:
  /// **'Some items could not be synced.'**
  String get syncAllPartialErrorSnackbar;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
