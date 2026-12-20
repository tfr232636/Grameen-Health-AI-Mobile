/// Android Emulator -> Windows host (development only).
/// Use HTTPS for any deployed backend.
class ApiConfig {
  static const login = '/auth/login/';
  static const register = '/auth/register/';
  static const refresh = '/auth/refresh/';
  static const me = '/auth/me/';
  static const logout = '/auth/logout/';

  // Password Reset endpoints.
  static const forgotPassword = '/auth/forgot-password/';
  static const verifyResetOtp = '/auth/verify-reset-otp/';
  static const resetPassword = '/auth/reset-password/';
  static const baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api',
);
}
