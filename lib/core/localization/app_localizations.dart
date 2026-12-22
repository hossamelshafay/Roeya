import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'localization/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'ROEYA'**
  String get appName;

  /// No description provided for @foundationReady.
  ///
  /// In en, this message translates to:
  /// **'Your interior design foundation is ready.'**
  String get foundationReady;

  /// No description provided for @phaseNotice.
  ///
  /// In en, this message translates to:
  /// **'Phase 01 · Feature screens will be added in the next phases.'**
  String get phaseNotice;

  /// No description provided for @startupError.
  ///
  /// In en, this message translates to:
  /// **'ROEYA could not start. Check the Android Firebase configuration and restart the app.'**
  String get startupError;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'This page is unavailable.'**
  String get pageNotFound;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Return to start'**
  String get goHome;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get networkError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'The service is unavailable. Please try again later.'**
  String get serverError;

  /// No description provided for @authError.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please sign in again.'**
  String get authError;

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Check the information you entered.'**
  String get validationError;

  /// No description provided for @cacheError.
  ///
  /// In en, this message translates to:
  /// **'Your preferences could not be saved.'**
  String get cacheError;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get unknownError;

  /// No description provided for @cancelledError.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled.'**
  String get cancelledError;

  /// No description provided for @studio.
  ///
  /// In en, this message translates to:
  /// **'Design studio'**
  String get studio;

  /// No description provided for @studioTagline.
  ///
  /// In en, this message translates to:
  /// **'The AI interior design studio'**
  String get studioTagline;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @beginVision.
  ///
  /// In en, this message translates to:
  /// **'Begin your vision'**
  String get beginVision;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get switchLanguage;

  /// No description provided for @backLabel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backLabel;

  /// No description provided for @designTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Interior Design'**
  String get designTitle;

  /// No description provided for @designIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'See the room it could become.'**
  String get designIntroTitle;

  /// No description provided for @designIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Explore how a room photo, your palette and your style can shape a design concept.'**
  String get designIntroBody;

  /// No description provided for @styleTitle.
  ///
  /// In en, this message translates to:
  /// **'Style Classification'**
  String get styleTitle;

  /// No description provided for @styleIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Your taste, decoded.'**
  String get styleIntroTitle;

  /// No description provided for @styleIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Discover the design language behind a room and use it as inspiration for your own space.'**
  String get styleIntroBody;

  /// No description provided for @furnitureTitle.
  ///
  /// In en, this message translates to:
  /// **'Furniture Estimator'**
  String get furnitureTitle;

  /// No description provided for @furnitureIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan each piece with care.'**
  String get furnitureIntroTitle;

  /// No description provided for @furnitureIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Explore furniture specifications and how a catalog-based estimate can inform your budget.'**
  String get furnitureIntroBody;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get register;

  /// No description provided for @authWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to your studio.'**
  String get authWelcome;

  /// No description provided for @authRegisterBody.
  ///
  /// In en, this message translates to:
  /// **'Keep your design workspace in one place.'**
  String get authRegisterBody;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @passwordVisibility.
  ///
  /// In en, this message translates to:
  /// **'Toggle password visibility'**
  String get passwordVisibility;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email to request a reset link.'**
  String get resetBody;

  /// No description provided for @sendReset.
  ///
  /// In en, this message translates to:
  /// **'Send reset email'**
  String get sendReset;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If your account exists, a reset link has been sent.'**
  String get resetSent;

  /// No description provided for @verifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyTitle;

  /// No description provided for @verifyBody.
  ///
  /// In en, this message translates to:
  /// **'Request a verification email, open its link, then return here to continue.'**
  String get verifyBody;

  /// No description provided for @sendVerification.
  ///
  /// In en, this message translates to:
  /// **'Send verification email'**
  String get sendVerification;

  /// No description provided for @verificationSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent. Check your inbox.'**
  String get verificationSent;

  /// No description provided for @verificationPending.
  ///
  /// In en, this message translates to:
  /// **'Your email is still awaiting verification.'**
  String get verificationPending;

  /// No description provided for @checkVerification.
  ///
  /// In en, this message translates to:
  /// **'I’ve verified my email'**
  String get checkVerification;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'You can sign back in to this account at any time.'**
  String get signOutBody;

  /// No description provided for @phoneLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in with phone'**
  String get phoneLogin;

  /// No description provided for @phoneBody.
  ///
  /// In en, this message translates to:
  /// **'Use a number with its country code. Anyone who controls this number may be able to access the account.'**
  String get phoneBody;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number with country code'**
  String get phoneLabel;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your SMS code'**
  String get otpTitle;

  /// No description provided for @otpBody.
  ///
  /// In en, this message translates to:
  /// **'Use the six-digit code sent to your phone.'**
  String get otpBody;

  /// No description provided for @otpLabel.
  ///
  /// In en, this message translates to:
  /// **'SMS code'**
  String get otpLabel;

  /// No description provided for @verifyCode.
  ///
  /// In en, this message translates to:
  /// **'Verify code'**
  String get verifyCode;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Enter a value.'**
  String get requiredField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Check your email and password and try again.'**
  String get invalidCredentials;

  /// No description provided for @emailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already uses this email.'**
  String get emailInUse;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use at least six characters.'**
  String get weakPassword;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @disabledAccount.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled.'**
  String get disabledAccount;

  /// No description provided for @tooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get tooManyAttempts;

  /// No description provided for @providerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This sign-in method is unavailable for this app.'**
  String get providerUnavailable;

  /// No description provided for @recaptchaError.
  ///
  /// In en, this message translates to:
  /// **'Device verification could not finish. Try again or use email sign-in.'**
  String get recaptchaError;

  /// No description provided for @smsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'SMS is unavailable right now. Try later or use email sign-in.'**
  String get smsUnavailable;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid international phone number.'**
  String get invalidPhone;

  /// No description provided for @invalidCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the six-digit verification code.'**
  String get invalidCode;

  /// No description provided for @expiredCode.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Request a new one.'**
  String get expiredCode;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @homeHeading.
  ///
  /// In en, this message translates to:
  /// **'What space shall we envision today?'**
  String get homeHeading;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get homeGreeting;

  /// No description provided for @homeDesignAction.
  ///
  /// In en, this message translates to:
  /// **'Explore design'**
  String get homeDesignAction;

  /// No description provided for @homeExploreLabel.
  ///
  /// In en, this message translates to:
  /// **'A little inspiration'**
  String get homeExploreLabel;

  /// No description provided for @homeHeroDesignTitle.
  ///
  /// In en, this message translates to:
  /// **'Make room for a fresh idea.'**
  String get homeHeroDesignTitle;

  /// No description provided for @homeHeroDesignBody.
  ///
  /// In en, this message translates to:
  /// **'Picture a space that feels unmistakably yours.'**
  String get homeHeroDesignBody;

  /// No description provided for @homeHeroFurnitureTitle.
  ///
  /// In en, this message translates to:
  /// **'Find the right piece for your room.'**
  String get homeHeroFurnitureTitle;

  /// No description provided for @homeHeroFurnitureBody.
  ///
  /// In en, this message translates to:
  /// **'Explore furniture details and plan with confidence.'**
  String get homeHeroFurnitureBody;

  /// No description provided for @homeHeroStyleTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover a style that feels like home.'**
  String get homeHeroStyleTitle;

  /// No description provided for @homeHeroStyleBody.
  ///
  /// In en, this message translates to:
  /// **'Explore calm, considered ideas for every corner.'**
  String get homeHeroStyleBody;

  /// No description provided for @homeAiDesignTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Interior Design'**
  String get homeAiDesignTitle;

  /// No description provided for @homeAiDesignBody.
  ///
  /// In en, this message translates to:
  /// **'See a complete, tailored vision for your space.'**
  String get homeAiDesignBody;

  /// No description provided for @homeAiDesignAction.
  ///
  /// In en, this message translates to:
  /// **'Start Designing Now'**
  String get homeAiDesignAction;

  /// No description provided for @homeBeforeLabel.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get homeBeforeLabel;

  /// No description provided for @homeAfterLabel.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get homeAfterLabel;

  /// No description provided for @homeVisualSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Furniture Visual Search'**
  String get homeVisualSearchTitle;

  /// No description provided for @styleShort.
  ///
  /// In en, this message translates to:
  /// **'Style ID'**
  String get styleShort;

  /// No description provided for @furnitureShort.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get furnitureShort;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved Designs'**
  String get saved;

  /// No description provided for @savedShort.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedShort;

  /// No description provided for @savedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved designs yet. Save a generated result to keep it here.'**
  String get savedEmpty;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @exploreStyles.
  ///
  /// In en, this message translates to:
  /// **'Explore by style'**
  String get exploreStyles;

  /// No description provided for @classicStyle.
  ///
  /// In en, this message translates to:
  /// **'Neoclassic'**
  String get classicStyle;

  /// No description provided for @japandiStyle.
  ///
  /// In en, this message translates to:
  /// **'Japandi'**
  String get japandiStyle;

  /// No description provided for @industrialStyle.
  ///
  /// In en, this message translates to:
  /// **'Industrial'**
  String get industrialStyle;

  /// No description provided for @scandiStyle.
  ///
  /// In en, this message translates to:
  /// **'Scandinavian'**
  String get scandiStyle;

  /// No description provided for @styleInspiration.
  ///
  /// In en, this message translates to:
  /// **'Style inspiration'**
  String get styleInspiration;

  /// No description provided for @featurePending.
  ///
  /// In en, this message translates to:
  /// **'Currently unavailable'**
  String get featurePending;

  /// No description provided for @designPending.
  ///
  /// In en, this message translates to:
  /// **'Design generation will be available when the rendering service is connected.'**
  String get designPending;

  /// No description provided for @stylePending.
  ///
  /// In en, this message translates to:
  /// **'Photo analysis is pending a verified style model.'**
  String get stylePending;

  /// No description provided for @furniturePending.
  ///
  /// In en, this message translates to:
  /// **'Estimates require a verified furniture catalog and prediction service.'**
  String get furniturePending;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeLabel;

  /// No description provided for @lightLabel.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightLabel;

  /// No description provided for @darkLabel.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkLabel;

  /// No description provided for @systemLabel.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemLabel;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'This action is permanent'**
  String get deleteAccountWarningTitle;

  /// No description provided for @deleteAccountWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Your ROEYA account and its associated data will be permanently removed. This cannot be undone.'**
  String get deleteAccountWarningBody;

  /// No description provided for @deleteAccountDataTitle.
  ///
  /// In en, this message translates to:
  /// **'What will be deleted'**
  String get deleteAccountDataTitle;

  /// No description provided for @deleteAccountProfileData.
  ///
  /// In en, this message translates to:
  /// **'Your account profile and sign-in identity.'**
  String get deleteAccountProfileData;

  /// No description provided for @deleteAccountProjectsData.
  ///
  /// In en, this message translates to:
  /// **'Your saved designs and project details.'**
  String get deleteAccountProjectsData;

  /// No description provided for @deleteAccountImagesData.
  ///
  /// In en, this message translates to:
  /// **'Images and media saved with your projects.'**
  String get deleteAccountImagesData;

  /// No description provided for @deleteAccountPlannerData.
  ///
  /// In en, this message translates to:
  /// **'Your furniture planner and its saved items.'**
  String get deleteAccountPlannerData;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your identity'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password to reauthenticate before deletion.'**
  String get deleteAccountPasswordHelp;

  /// No description provided for @deleteAccountPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Verify the phone number on your account before deletion.'**
  String get deleteAccountPhoneHelp;

  /// No description provided for @deleteAccountPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get deleteAccountPasswordLabel;

  /// No description provided for @deleteAccountCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'SMS verification code'**
  String get deleteAccountCodeLabel;

  /// No description provided for @deleteAccountSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send verification code'**
  String get deleteAccountSendCode;

  /// No description provided for @deleteAccountResendCode.
  ///
  /// In en, this message translates to:
  /// **'Send another code'**
  String get deleteAccountResendCode;

  /// No description provided for @deleteAccountCodeSent.
  ///
  /// In en, this message translates to:
  /// **'A verification code was sent to your phone.'**
  String get deleteAccountCodeSent;

  /// No description provided for @deleteAccountPhoneVerified.
  ///
  /// In en, this message translates to:
  /// **'Your phone number is verified.'**
  String get deleteAccountPhoneVerified;

  /// No description provided for @deleteAccountConfirmation.
  ///
  /// In en, this message translates to:
  /// **'I understand this permanently deletes my account and associated data.'**
  String get deleteAccountConfirmation;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete account'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'That password could not verify your account. Check it and try again.'**
  String get deleteAccountWrongPassword;

  /// No description provided for @deleteAccountInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That verification code is invalid or expired. Request a new code and try again.'**
  String get deleteAccountInvalidCode;

  /// No description provided for @deleteAccountRecentLogin.
  ///
  /// In en, this message translates to:
  /// **'Your identity needs to be verified again. Sign in and retry.'**
  String get deleteAccountRecentLogin;

  /// No description provided for @deleteAccountNetworkError.
  ///
  /// In en, this message translates to:
  /// **'A network error interrupted deletion. Check your connection and retry.'**
  String get deleteAccountNetworkError;

  /// No description provided for @deleteAccountRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a little before trying again.'**
  String get deleteAccountRateLimited;

  /// No description provided for @deleteAccountError.
  ///
  /// In en, this message translates to:
  /// **'Your account could not be deleted. Your data has not been confirmed as removed; please retry or contact support.'**
  String get deleteAccountError;

  /// No description provided for @cancelLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelLabel;

  /// No description provided for @retryLabel.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryLabel;

  /// No description provided for @closeLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeLabel;

  /// No description provided for @profileSync.
  ///
  /// In en, this message translates to:
  /// **'Save profile to cloud'**
  String get profileSync;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @profileSyncError.
  ///
  /// In en, this message translates to:
  /// **'Your profile could not be saved to Firestore.'**
  String get profileSyncError;

  /// No description provided for @profilePermission.
  ///
  /// In en, this message translates to:
  /// **'This account is not allowed to save a cloud profile.'**
  String get profilePermission;

  /// No description provided for @loadingSession.
  ///
  /// In en, this message translates to:
  /// **'Restoring your session'**
  String get loadingSession;

  /// No description provided for @administrative.
  ///
  /// In en, this message translates to:
  /// **'Administrative'**
  String get administrative;

  /// No description provided for @anyOption.
  ///
  /// In en, this message translates to:
  /// **'Any / unspecified'**
  String get anyOption;

  /// No description provided for @avoidColors.
  ///
  /// In en, this message translates to:
  /// **'Colors to avoid'**
  String get avoidColors;

  /// No description provided for @bedSize.
  ///
  /// In en, this message translates to:
  /// **'Bed size'**
  String get bedSize;

  /// No description provided for @bohemianStyle.
  ///
  /// In en, this message translates to:
  /// **'Bohemian'**
  String get bohemianStyle;

  /// No description provided for @brandLogo.
  ///
  /// In en, this message translates to:
  /// **'Brand logo (optional)'**
  String get brandLogo;

  /// No description provided for @brandName.
  ///
  /// In en, this message translates to:
  /// **'Brand / venue name'**
  String get brandName;

  /// No description provided for @businessType.
  ///
  /// In en, this message translates to:
  /// **'Business type'**
  String get businessType;

  /// No description provided for @catalogSize.
  ///
  /// In en, this message translates to:
  /// **'Catalog dimension range:'**
  String get catalogSize;

  /// No description provided for @colorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get colorLabel;

  /// No description provided for @commercial.
  ///
  /// In en, this message translates to:
  /// **'Commercial'**
  String get commercial;

  /// No description provided for @configuration.
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get configuration;

  /// No description provided for @contemporaryStyle.
  ///
  /// In en, this message translates to:
  /// **'Contemporary'**
  String get contemporaryStyle;

  /// No description provided for @customStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom style'**
  String get customStyleLabel;

  /// No description provided for @depthLabel.
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get depthLabel;

  /// No description provided for @designArea.
  ///
  /// In en, this message translates to:
  /// **'Area (m², optional)'**
  String get designArea;

  /// No description provided for @designBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget (optional)'**
  String get designBudget;

  /// No description provided for @designConcept.
  ///
  /// In en, this message translates to:
  /// **'Design concept'**
  String get designConcept;

  /// No description provided for @designDetails.
  ///
  /// In en, this message translates to:
  /// **'Project details'**
  String get designDetails;

  /// No description provided for @designExported.
  ///
  /// In en, this message translates to:
  /// **'Design exported.'**
  String get designExported;

  /// No description provided for @designFurniture.
  ///
  /// In en, this message translates to:
  /// **'Furniture suggestions'**
  String get designFurniture;

  /// No description provided for @designImages.
  ///
  /// In en, this message translates to:
  /// **'Your space and inspiration'**
  String get designImages;

  /// No description provided for @designLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout suggestions'**
  String get designLayout;

  /// No description provided for @designLighting.
  ///
  /// In en, this message translates to:
  /// **'Lighting suggestions'**
  String get designLighting;

  /// No description provided for @designMaterials.
  ///
  /// In en, this message translates to:
  /// **'Materials'**
  String get designMaterials;

  /// No description provided for @designNotes.
  ///
  /// In en, this message translates to:
  /// **'Furniture, equipment and design requirements'**
  String get designNotes;

  /// No description provided for @designPalette.
  ///
  /// In en, this message translates to:
  /// **'Color and mood'**
  String get designPalette;

  /// No description provided for @designResult.
  ///
  /// In en, this message translates to:
  /// **'Your design'**
  String get designResult;

  /// No description provided for @designReview.
  ///
  /// In en, this message translates to:
  /// **'Review your brief'**
  String get designReview;

  /// No description provided for @designStyle.
  ///
  /// In en, this message translates to:
  /// **'Choose a design style'**
  String get designStyle;

  /// No description provided for @designUploadHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional JPEG, PNG, WebP or GIF photos, up to 10 MB each. Original images are sent to the design server.'**
  String get designUploadHelp;

  /// No description provided for @designValidation.
  ///
  /// In en, this message translates to:
  /// **'Complete required fields and use positive numbers for area and budget.'**
  String get designValidation;

  /// No description provided for @designWaitCancelled.
  ///
  /// In en, this message translates to:
  /// **'Stopped waiting. The server may still finish the request.'**
  String get designWaitCancelled;

  /// No description provided for @doors.
  ///
  /// In en, this message translates to:
  /// **'Doors'**
  String get doors;

  /// No description provided for @downloadDesign.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadDesign;

  /// No description provided for @drawers.
  ///
  /// In en, this message translates to:
  /// **'Drawers'**
  String get drawers;

  /// No description provided for @editDesign.
  ///
  /// In en, this message translates to:
  /// **'Edit brief'**
  String get editDesign;

  /// No description provided for @egpCatalogNote.
  ///
  /// In en, this message translates to:
  /// **'Based on IKEA US 2025 catalog prices converted at 1 USD = 54.50 EGP.'**
  String get egpCatalogNote;

  /// No description provided for @estimatedPrice.
  ///
  /// In en, this message translates to:
  /// **'Estimated price'**
  String get estimatedPrice;

  /// No description provided for @estimatePrice.
  ///
  /// In en, this message translates to:
  /// **'Estimate price'**
  String get estimatePrice;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @fallbackConcept.
  ///
  /// In en, this message translates to:
  /// **'The provider did not generate this concept. This is fallback guidance from the server.'**
  String get fallbackConcept;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @firmness.
  ///
  /// In en, this message translates to:
  /// **'Mattress firmness'**
  String get firmness;

  /// No description provided for @furnitureCategory.
  ///
  /// In en, this message translates to:
  /// **'Furniture category'**
  String get furnitureCategory;

  /// No description provided for @furnitureType.
  ///
  /// In en, this message translates to:
  /// **'Furniture type'**
  String get furnitureType;

  /// No description provided for @generateDesign.
  ///
  /// In en, this message translates to:
  /// **'Generate design'**
  String get generateDesign;

  /// No description provided for @generatingDesign.
  ///
  /// In en, this message translates to:
  /// **'Creating your design'**
  String get generatingDesign;

  /// No description provided for @generatingDesignBody.
  ///
  /// In en, this message translates to:
  /// **'The server is analyzing your brief and requesting a concept and image. This can take several minutes.'**
  String get generatingDesignBody;

  /// No description provided for @hasStorage.
  ///
  /// In en, this message translates to:
  /// **'Built-in storage'**
  String get hasStorage;

  /// No description provided for @heightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get heightLabel;

  /// No description provided for @hospitality.
  ///
  /// In en, this message translates to:
  /// **'Hospitality'**
  String get hospitality;

  /// No description provided for @hospitalitySpace.
  ///
  /// In en, this message translates to:
  /// **'Hospitality space'**
  String get hospitalitySpace;

  /// No description provided for @invalidUpload.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid JPEG, PNG, WebP or GIF image up to 10 MB.'**
  String get invalidUpload;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @material.
  ///
  /// In en, this message translates to:
  /// **'Primary material'**
  String get material;

  /// No description provided for @mediaError.
  ///
  /// In en, this message translates to:
  /// **'The image action could not finish. Please try again.'**
  String get mediaError;

  /// No description provided for @mediterraneanStyle.
  ///
  /// In en, this message translates to:
  /// **'Mediterranean'**
  String get mediterraneanStyle;

  /// No description provided for @modernStyle.
  ///
  /// In en, this message translates to:
  /// **'Modern'**
  String get modernStyle;

  /// No description provided for @moodLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood and preferences'**
  String get moodLabel;

  /// No description provided for @noDesignStyle.
  ///
  /// In en, this message translates to:
  /// **'Let image analysis guide the style'**
  String get noDesignStyle;

  /// No description provided for @noRecommendations.
  ///
  /// In en, this message translates to:
  /// **'No matching products found.'**
  String get noRecommendations;

  /// No description provided for @nothingAvailable.
  ///
  /// In en, this message translates to:
  /// **'No catalog entries available.'**
  String get nothingAvailable;

  /// No description provided for @paletteDesert.
  ///
  /// In en, this message translates to:
  /// **'Desert'**
  String get paletteDesert;

  /// No description provided for @paletteEarth.
  ///
  /// In en, this message translates to:
  /// **'Earth'**
  String get paletteEarth;

  /// No description provided for @paletteMono.
  ///
  /// In en, this message translates to:
  /// **'Monochrome'**
  String get paletteMono;

  /// No description provided for @paletteNavy.
  ///
  /// In en, this message translates to:
  /// **'Navy and champagne'**
  String get paletteNavy;

  /// No description provided for @palettePastel.
  ///
  /// In en, this message translates to:
  /// **'Pastel'**
  String get palettePastel;

  /// No description provided for @paletteSage.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get paletteSage;

  /// No description provided for @paletteTerra.
  ///
  /// In en, this message translates to:
  /// **'Terracotta'**
  String get paletteTerra;

  /// No description provided for @pieces.
  ///
  /// In en, this message translates to:
  /// **'Pieces in set'**
  String get pieces;

  /// No description provided for @positiveNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a finite positive number.'**
  String get positiveNumber;

  /// No description provided for @preferredColors.
  ///
  /// In en, this message translates to:
  /// **'Additional preferred colors (comma separated)'**
  String get preferredColors;

  /// No description provided for @productRange.
  ///
  /// In en, this message translates to:
  /// **'Product range'**
  String get productRange;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectName;

  /// No description provided for @projectTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Project type'**
  String get projectTypeLabel;

  /// No description provided for @recommendationFallback.
  ///
  /// In en, this message translates to:
  /// **'Showing broader matches because exact matches were unavailable.'**
  String get recommendationFallback;

  /// No description provided for @recommendedFurniture.
  ///
  /// In en, this message translates to:
  /// **'Recommended furniture'**
  String get recommendedFurniture;

  /// No description provided for @referencePhoto.
  ///
  /// In en, this message translates to:
  /// **'Style reference (optional)'**
  String get referencePhoto;

  /// No description provided for @regenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get regenerate;

  /// No description provided for @regenerateBody.
  ///
  /// In en, this message translates to:
  /// **'Send a new generation request? This may use provider quota.'**
  String get regenerateBody;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get removePhoto;

  /// No description provided for @renderDenied.
  ///
  /// In en, this message translates to:
  /// **'The rendering service could not authorize this request.'**
  String get renderDenied;

  /// No description provided for @renderFailed.
  ///
  /// In en, this message translates to:
  /// **'The image could not be generated. Review the concept or retry.'**
  String get renderFailed;

  /// No description provided for @renderInvalid.
  ///
  /// In en, this message translates to:
  /// **'The rendering service rejected the image or request settings.'**
  String get renderInvalid;

  /// No description provided for @renderQuota.
  ///
  /// In en, this message translates to:
  /// **'The image provider\'s daily quota is exhausted. Your design concept is still available; try generating the image after the quota resets.'**
  String get renderQuota;

  /// No description provided for @renderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image generation is not configured on the server.'**
  String get renderUnavailable;

  /// No description provided for @residential.
  ///
  /// In en, this message translates to:
  /// **'Residential'**
  String get residential;

  /// No description provided for @roomType.
  ///
  /// In en, this message translates to:
  /// **'Room type'**
  String get roomType;

  /// No description provided for @seats.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get seats;

  /// No description provided for @secondaryMaterial.
  ///
  /// In en, this message translates to:
  /// **'Secondary material'**
  String get secondaryMaterial;

  /// No description provided for @shareDesign.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareDesign;

  /// No description provided for @shelves.
  ///
  /// In en, this message translates to:
  /// **'Shelves'**
  String get shelves;

  /// No description provided for @sortAscending.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortAscending;

  /// No description provided for @sortClosest.
  ///
  /// In en, this message translates to:
  /// **'Closest to estimate'**
  String get sortClosest;

  /// No description provided for @sortDescending.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get sortDescending;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortLabel;

  /// No description provided for @sortMatch.
  ///
  /// In en, this message translates to:
  /// **'Best match'**
  String get sortMatch;

  /// No description provided for @spacePhoto.
  ///
  /// In en, this message translates to:
  /// **'Space photo (optional)'**
  String get spacePhoto;

  /// No description provided for @subcategory.
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get subcategory;

  /// No description provided for @unitCm.
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get unitCm;

  /// No description provided for @upholstery.
  ///
  /// In en, this message translates to:
  /// **'Upholstery'**
  String get upholstery;

  /// No description provided for @widthLabel.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get widthLabel;

  /// No description provided for @workspaceType.
  ///
  /// In en, this message translates to:
  /// **'Workspace type'**
  String get workspaceType;

  /// No description provided for @zoomDesign.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get zoomDesign;

  /// No description provided for @classifyImage.
  ///
  /// In en, this message translates to:
  /// **'Analyze style'**
  String get classifyImage;

  /// No description provided for @chooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose an interior photo'**
  String get chooseImage;

  /// No description provided for @ceilingHeight.
  ///
  /// In en, this message translates to:
  /// **'Ceiling height (optional, include unit)'**
  String get ceilingHeight;

  /// No description provided for @numberOfUsers.
  ///
  /// In en, this message translates to:
  /// **'Number of users (optional)'**
  String get numberOfUsers;

  /// No description provided for @currentCondition.
  ///
  /// In en, this message translates to:
  /// **'Current space condition (optional)'**
  String get currentCondition;

  /// No description provided for @furnitureRequirements.
  ///
  /// In en, this message translates to:
  /// **'Furniture requirements (optional)'**
  String get furnitureRequirements;

  /// No description provided for @equipmentRequirements.
  ///
  /// In en, this message translates to:
  /// **'Equipment and fixtures (optional)'**
  String get equipmentRequirements;

  /// No description provided for @workStyle.
  ///
  /// In en, this message translates to:
  /// **'Work style (optional)'**
  String get workStyle;

  /// No description provided for @targetCustomers.
  ///
  /// In en, this message translates to:
  /// **'Target customers (optional)'**
  String get targetCustomers;

  /// No description provided for @targetGuests.
  ///
  /// In en, this message translates to:
  /// **'Target guests (optional)'**
  String get targetGuests;

  /// No description provided for @personalInspiration.
  ///
  /// In en, this message translates to:
  /// **'Personal inspiration (optional)'**
  String get personalInspiration;

  /// No description provided for @classifiedCoastal.
  ///
  /// In en, this message translates to:
  /// **'Coastal'**
  String get classifiedCoastal;

  /// No description provided for @classifiedContemporary.
  ///
  /// In en, this message translates to:
  /// **'Contemporary'**
  String get classifiedContemporary;

  /// No description provided for @classifiedIndustrial.
  ///
  /// In en, this message translates to:
  /// **'Industrial'**
  String get classifiedIndustrial;

  /// No description provided for @classifiedMediterranean.
  ///
  /// In en, this message translates to:
  /// **'Mediterranean'**
  String get classifiedMediterranean;

  /// No description provided for @classifiedModern.
  ///
  /// In en, this message translates to:
  /// **'Modern'**
  String get classifiedModern;

  /// No description provided for @classifiedScandinavian.
  ///
  /// In en, this message translates to:
  /// **'Scandinavian'**
  String get classifiedScandinavian;

  /// No description provided for @classifiedTraditional.
  ///
  /// In en, this message translates to:
  /// **'Traditional'**
  String get classifiedTraditional;

  /// No description provided for @classifiedTransitional.
  ///
  /// In en, this message translates to:
  /// **'Transitional'**
  String get classifiedTransitional;

  /// No description provided for @classificationAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Other possible styles'**
  String get classificationAlternatives;

  /// No description provided for @classificationTimeout.
  ///
  /// In en, this message translates to:
  /// **'Style analysis timed out. Please try again.'**
  String get classificationTimeout;

  /// No description provided for @classificationUnsupported.
  ///
  /// In en, this message translates to:
  /// **'No supported interior style identified'**
  String get classificationUnsupported;

  /// No description provided for @classificationUncertain.
  ///
  /// In en, this message translates to:
  /// **'The image has mixed or unclear style cues. Treat this suggestion with caution.'**
  String get classificationUncertain;

  /// No description provided for @classificationUploadHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG or WebP interior photo up to 10 MB. The photo is sent to Gemini for analysis.'**
  String get classificationUploadHelp;

  /// No description provided for @classificationFailed.
  ///
  /// In en, this message translates to:
  /// **'The analysis could not be completed. Please try again.'**
  String get classificationFailed;

  /// No description provided for @classificationQuota.
  ///
  /// In en, this message translates to:
  /// **'The analysis limit has been reached. Please try again later.'**
  String get classificationQuota;

  /// No description provided for @classificationInvalidImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid JPEG, PNG or WebP image up to 10 MB.'**
  String get classificationInvalidImage;

  /// No description provided for @classifierUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Style analysis is unavailable. Please try again later.'**
  String get classifierUnavailable;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
