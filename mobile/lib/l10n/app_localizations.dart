import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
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
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Grameen Health AI'**
  String get appTitle;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your Digital Healthcare Assistant'**
  String get appSubtitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumber;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @selectRole.
  ///
  /// In en, this message translates to:
  /// **'Select Account Type'**
  String get selectRole;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get logout;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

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

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @bangla.
  ///
  /// In en, this message translates to:
  /// **'Bangla'**
  String get bangla;

  /// No description provided for @patient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get patient;

  /// No description provided for @chw.
  ///
  /// In en, this message translates to:
  /// **'Community Health Worker'**
  String get chw;

  /// No description provided for @doctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get doctor;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @patients.
  ///
  /// In en, this message translates to:
  /// **'Patients'**
  String get patients;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @cases.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get cases;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @healthHistory.
  ///
  /// In en, this message translates to:
  /// **'Health History'**
  String get healthHistory;

  /// No description provided for @generalTriage.
  ///
  /// In en, this message translates to:
  /// **'General Health Assessment'**
  String get generalTriage;

  /// No description provided for @maternalRisk.
  ///
  /// In en, this message translates to:
  /// **'Maternal Health Assessment'**
  String get maternalRisk;

  /// No description provided for @riskAssessment.
  ///
  /// In en, this message translates to:
  /// **'Risk Assessment'**
  String get riskAssessment;

  /// No description provided for @lowRisk.
  ///
  /// In en, this message translates to:
  /// **'Low Risk'**
  String get lowRisk;

  /// No description provided for @moderateRisk.
  ///
  /// In en, this message translates to:
  /// **'Moderate Risk'**
  String get moderateRisk;

  /// No description provided for @highRisk.
  ///
  /// In en, this message translates to:
  /// **'High Risk'**
  String get highRisk;

  /// No description provided for @emergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergency;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgain;

  /// No description provided for @noDataFound.
  ///
  /// In en, this message translates to:
  /// **'No Data Found'**
  String get noDataFound;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your healthcare dashboard.'**
  String get loginSubtitle;

  /// No description provided for @loginEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get loginEmailHint;

  /// No description provided for @loginPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get loginPasswordHint;

  /// No description provided for @loginInProgress.
  ///
  /// In en, this message translates to:
  /// **'Logging in...'**
  String get loginInProgress;

  /// No description provided for @loginInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get loginInvalidEmail;

  /// No description provided for @loginPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get loginPasswordRequired;

  /// No description provided for @loginNewUser.
  ///
  /// In en, this message translates to:
  /// **'New user?'**
  String get loginNewUser;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed. Check email and password.'**
  String get loginFailed;

  /// No description provided for @loginDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This system provides preliminary risk assessment and referral support only. It does not provide final medical diagnosis.'**
  String get loginDisclaimer;

  /// No description provided for @demoDataNotice.
  ///
  /// In en, this message translates to:
  /// **'Authentication is real. Patient records, risk results and referrals remain sample data until their APIs are integrated. Not for clinical use.'**
  String get demoDataNotice;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your healthcare account'**
  String get registerSubtitle;

  /// No description provided for @registerPhoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone Number (Optional)'**
  String get registerPhoneOptional;

  /// No description provided for @registerPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (8+ characters)'**
  String get registerPasswordLabel;

  /// No description provided for @registerFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get registerFieldRequired;

  /// No description provided for @registerInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get registerInvalidEmail;

  /// No description provided for @registerPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least 8 characters'**
  String get registerPasswordTooShort;

  /// No description provided for @registerPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get registerPasswordsDoNotMatch;

  /// No description provided for @registerChwApprovalNotice.
  ///
  /// In en, this message translates to:
  /// **'New Community Health Worker accounts must be approved by an administrator before signing in.'**
  String get registerChwApprovalNotice;

  /// No description provided for @registerBmdcNumber.
  ///
  /// In en, this message translates to:
  /// **'BMDC Registration Number'**
  String get registerBmdcNumber;

  /// No description provided for @registerSpecialization.
  ///
  /// In en, this message translates to:
  /// **'Specialization'**
  String get registerSpecialization;

  /// No description provided for @registerDoctorApprovalNotice.
  ///
  /// In en, this message translates to:
  /// **'Doctor accounts require BMDC credential verification and administrator approval before login.'**
  String get registerDoctorApprovalNotice;

  /// No description provided for @registerInProgress.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get registerInProgress;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPasswordLink;

  /// No description provided for @resetEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get resetEmailTitle;

  /// No description provided for @resetEmailDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email address to request a verification code.'**
  String get resetEmailDescription;

  /// No description provided for @resetEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get resetEmailLabel;

  /// No description provided for @resetEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get resetEmailInvalid;

  /// No description provided for @resetSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get resetSendCode;

  /// No description provided for @resetBackToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to Login'**
  String get resetBackToLogin;

  /// No description provided for @resetRequestNotice.
  ///
  /// In en, this message translates to:
  /// **'If an account exists with this email, a password reset code will be sent.'**
  String get resetRequestNotice;

  /// No description provided for @resetVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get resetVerifyTitle;

  /// No description provided for @resetVerifyDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit verification code.'**
  String get resetVerifyDescription;

  /// No description provided for @resetOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification Code'**
  String get resetOtpLabel;

  /// No description provided for @resetOtpInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 6-digit OTP.'**
  String get resetOtpInvalid;

  /// No description provided for @resetVerifyCode.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get resetVerifyCode;

  /// No description provided for @resetResendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get resetResendCode;

  /// No description provided for @resetCodeValidity.
  ///
  /// In en, this message translates to:
  /// **'The OTP is valid for 5 minutes after it is sent.'**
  String get resetCodeValidity;

  /// No description provided for @resetResendNotice.
  ///
  /// In en, this message translates to:
  /// **'Please wait 60 seconds before requesting another code.'**
  String get resetResendNotice;

  /// No description provided for @resetNewPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetNewPasswordTitle;

  /// No description provided for @resetNewPasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'Create a new password for your account.'**
  String get resetNewPasswordDescription;

  /// No description provided for @resetNewPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get resetNewPasswordLabel;

  /// No description provided for @resetConfirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get resetConfirmPasswordLabel;

  /// No description provided for @resetPasswordRules.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least 8 characters.'**
  String get resetPasswordRules;

  /// No description provided for @resetPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get resetPasswordMismatch;

  /// No description provided for @resetPasswordInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a password between 8 and 128 characters.'**
  String get resetPasswordInvalid;

  /// No description provided for @resetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetSubmit;

  /// No description provided for @resetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password reset successfully. Please log in with your new password.'**
  String get resetSuccess;

  /// No description provided for @resetInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid or expired OTP. Please request a new code if necessary.'**
  String get resetInvalidOtp;

  /// No description provided for @resetInvalidToken.
  ///
  /// In en, this message translates to:
  /// **'Your password reset session is invalid or expired. Please start again.'**
  String get resetInvalidToken;

  /// No description provided for @resetRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please try again later.'**
  String get resetRateLimited;

  /// No description provided for @resetNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Cannot connect to the server. Please check your connection.'**
  String get resetNetworkError;

  /// No description provided for @resetUnexpectedError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get resetUnexpectedError;

  /// No description provided for @resetPasswordRejected.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password that is different from your current password.'**
  String get resetPasswordRejected;

  /// No description provided for @resetStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start Again'**
  String get resetStartOver;

  /// No description provided for @resetShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show Password'**
  String get resetShowPassword;

  /// No description provided for @resetHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide Password'**
  String get resetHidePassword;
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
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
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
