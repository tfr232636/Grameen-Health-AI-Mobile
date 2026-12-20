// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Grameen Health AI';

  @override
  String get welcome => 'Welcome';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get appSubtitle => 'Your Digital Healthcare Assistant';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get email => 'Email Address';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get fullName => 'Full Name';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get createAccount => 'Create Account';

  @override
  String get selectRole => 'Select Account Type';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get dontHaveAccount => 'Don\'t have an account?';

  @override
  String get logout => 'Sign Out';

  @override
  String get home => 'Home';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get history => 'History';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get bangla => 'Bangla';

  @override
  String get patient => 'Patient';

  @override
  String get chw => 'Community Health Worker';

  @override
  String get doctor => 'Doctor';

  @override
  String get admin => 'Admin';

  @override
  String get patients => 'Patients';

  @override
  String get alerts => 'Alerts';

  @override
  String get cases => 'Cases';

  @override
  String get reports => 'Reports';

  @override
  String get healthHistory => 'Health History';

  @override
  String get generalTriage => 'General Health Assessment';

  @override
  String get maternalRisk => 'Maternal Health Assessment';

  @override
  String get riskAssessment => 'Risk Assessment';

  @override
  String get lowRisk => 'Low Risk';

  @override
  String get moderateRisk => 'Moderate Risk';

  @override
  String get highRisk => 'High Risk';

  @override
  String get emergency => 'Emergency';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get continueButton => 'Continue';

  @override
  String get loading => 'Loading...';

  @override
  String get tryAgain => 'Try Again';

  @override
  String get noDataFound => 'No Data Found';

  @override
  String get loginSubtitle => 'Sign in to access your healthcare dashboard.';

  @override
  String get loginEmailHint => 'Enter your email';

  @override
  String get loginPasswordHint => 'Enter your password';

  @override
  String get loginInProgress => 'Logging in...';

  @override
  String get loginInvalidEmail => 'Enter a valid email address';

  @override
  String get loginPasswordRequired => 'Enter your password';

  @override
  String get loginNewUser => 'New user?';

  @override
  String get loginFailed => 'Login failed. Check email and password.';

  @override
  String get loginDisclaimer =>
      'This system provides preliminary risk assessment and referral support only. It does not provide final medical diagnosis.';

  @override
  String get demoDataNotice =>
      'Authentication is real. Patient records, risk results and referrals remain sample data until their APIs are integrated. Not for clinical use.';

  @override
  String get registerSubtitle => 'Create your healthcare account';

  @override
  String get registerPhoneOptional => 'Phone Number (Optional)';

  @override
  String get registerPasswordLabel => 'Password (8+ characters)';

  @override
  String get registerFieldRequired => 'This field is required';

  @override
  String get registerInvalidEmail => 'Enter a valid email address';

  @override
  String get registerPasswordTooShort =>
      'Password must contain at least 8 characters';

  @override
  String get registerPasswordsDoNotMatch => 'Passwords do not match';

  @override
  String get registerChwApprovalNotice =>
      'New Community Health Worker accounts must be approved by an administrator before signing in.';

  @override
  String get registerBmdcNumber => 'BMDC Registration Number';

  @override
  String get registerSpecialization => 'Specialization';

  @override
  String get registerDoctorApprovalNotice =>
      'Doctor accounts require BMDC credential verification and administrator approval before login.';

  @override
  String get registerInProgress => 'Creating account...';

  @override
  String get forgotPasswordLink => 'Forgot Password?';

  @override
  String get resetEmailTitle => 'Forgot Password?';

  @override
  String get resetEmailDescription =>
      'Enter your registered email address to request a verification code.';

  @override
  String get resetEmailLabel => 'Email Address';

  @override
  String get resetEmailInvalid => 'Enter a valid email address.';

  @override
  String get resetSendCode => 'Send OTP';

  @override
  String get resetBackToLogin => 'Back to Login';

  @override
  String get resetRequestNotice =>
      'If an account exists with this email, a password reset code will be sent.';

  @override
  String get resetVerifyTitle => 'Verify OTP';

  @override
  String get resetVerifyDescription => 'Enter the 6-digit verification code.';

  @override
  String get resetOtpLabel => 'Verification Code';

  @override
  String get resetOtpInvalid => 'Enter a valid 6-digit OTP.';

  @override
  String get resetVerifyCode => 'Verify OTP';

  @override
  String get resetResendCode => 'Resend OTP';

  @override
  String get resetCodeValidity =>
      'The OTP is valid for 5 minutes after it is sent.';

  @override
  String get resetResendNotice =>
      'Please wait 60 seconds before requesting another code.';

  @override
  String get resetNewPasswordTitle => 'Reset Password';

  @override
  String get resetNewPasswordDescription =>
      'Create a new password for your account.';

  @override
  String get resetNewPasswordLabel => 'New Password';

  @override
  String get resetConfirmPasswordLabel => 'Confirm Password';

  @override
  String get resetPasswordRules =>
      'Password must contain at least 8 characters.';

  @override
  String get resetPasswordMismatch => 'Passwords do not match.';

  @override
  String get resetPasswordInvalid =>
      'Enter a password between 8 and 128 characters.';

  @override
  String get resetSubmit => 'Reset Password';

  @override
  String get resetSuccess =>
      'Password reset successfully. Please log in with your new password.';

  @override
  String get resetInvalidOtp =>
      'Invalid or expired OTP. Please request a new code if necessary.';

  @override
  String get resetInvalidToken =>
      'Your password reset session is invalid or expired. Please start again.';

  @override
  String get resetRateLimited => 'Too many requests. Please try again later.';

  @override
  String get resetNetworkError =>
      'Cannot connect to the server. Please check your connection.';

  @override
  String get resetUnexpectedError => 'Something went wrong. Please try again.';

  @override
  String get resetPasswordRejected =>
      'Choose a stronger password that is different from your current password.';

  @override
  String get resetStartOver => 'Start Again';

  @override
  String get resetShowPassword => 'Show Password';

  @override
  String get resetHidePassword => 'Hide Password';
}
