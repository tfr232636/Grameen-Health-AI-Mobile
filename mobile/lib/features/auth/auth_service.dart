import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../core/token_storage.dart';
import '../../design.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
  });

  final int id;
  final String email;
  final String name;
  final UserRole role;

  factory AuthUser.fromJson(Map<String, dynamic> data) {
    final roleName = data['role']?.toString() ?? '';
    final role = UserRole.values.where((r) => r.name == roleName).firstOrNull;
    if (role == null) {
      throw const FormatException('Unknown user role returned by the server.');
    }
    return AuthUser(
      id: (data['id'] as num).toInt(),
      email: data['email']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      role: role,
    );
  }
}

class AuthService {
  AuthService({ApiClient? client, TokenStorage? storage})
    : _client = client ?? ApiClient(),
      _storage = storage ?? const TokenStorage();

  final ApiClient _client;
  final TokenStorage _storage;

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      ApiConfig.login,
      data: {'email': email.trim(), 'password': password},
    );
    final data = response.data!;
    final user = AuthUser.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    await _storage.save(
      access: data['access'] as String,
      refresh: data['refresh'] as String,
    );
    return user;
  }

  Future<String> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
    String? bmdcRegistrationNumber,
    String? specialization,
  }) async {
    final data = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'password': password,
      'role': role,

      // Only Doctor Registration requires these fields.
      if (role == 'doctor') ...{
        'bmdc_registration_number': bmdcRegistrationNumber?.trim() ?? '',
        'specialization': specialization?.trim() ?? '',
      },
    };

    final response = await _client.dio.post<Map<String, dynamic>>(
      ApiConfig.register,
      data: data,
    );

    return response.data?['message']?.toString() ?? 'Registration completed.';
  }

  // ==========================================================
  // FORGOT PASSWORD
  // ==========================================================

  Future<void> forgotPassword({required String email}) async {
    await _client.dio.post<Map<String, dynamic>>(
      ApiConfig.forgotPassword,
      data: {'email': email.trim()},
    );
  }

  // ==========================================================
  // VERIFY PASSWORD RESET OTP
  // ==========================================================

  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      ApiConfig.verifyResetOtp,
      data: {'email': email.trim(), 'otp': otp.trim()},
    );

    final token = response.data?['reset_token'];

    if (token is! String || !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)) {
      throw const FormatException('Invalid password reset token returned.');
    }

    return token;
  }

  // ==========================================================
  // RESET PASSWORD
  // ==========================================================

  Future<void> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.dio.post<Map<String, dynamic>>(
      ApiConfig.resetPassword,
      data: {
        'email': email.trim(),
        'reset_token': resetToken,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
  }

  Future<AuthUser?> restoreSession() async {
    final access = await _storage.getAccess();
    if (access == null) return null;
    try {
      return await _fetchUser(access);
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      final refresh = await _storage.getRefresh();
      if (refresh == null) {
        await _storage.clear();
        return null;
      }
      try {
        final response = await _client.dio.post<Map<String, dynamic>>(
          ApiConfig.refresh,
          data: {'refresh': refresh},
        );
        final newAccess = response.data?['access'] as String?;
        if (newAccess == null) {
          throw const FormatException('No access token returned.');
        }
        final rotatedRefresh = response.data?['refresh'] as String?;
        if (rotatedRefresh != null) {
          await _storage.save(access: newAccess, refresh: rotatedRefresh);
        } else {
          await _storage.updateAccess(newAccess);
        }
        return await _fetchUser(newAccess);
      } on DioException catch (refreshError) {
        if (refreshError.response?.statusCode == 401 ||
            refreshError.response?.statusCode == 400) {
          await _storage.clear();
          return null;
        }
        rethrow;
      }
    }
  }

  Future<AuthUser> _fetchUser(String access) async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      ApiConfig.me,
      options: Options(headers: {'Authorization': 'Bearer $access'}),
    );
    return AuthUser.fromJson(response.data!);
  }

  Future<void> logout() async {
    final access = await _storage.getAccess();
    final refresh = await _storage.getRefresh();
    try {
      if (access != null && refresh != null) {
        await _client.dio.post<dynamic>(
          ApiConfig.logout,
          data: {'refresh': refresh},
          options: Options(headers: {'Authorization': 'Bearer $access'}),
        );
      }
    } catch (_) {
      // Even if the server is offline or blacklisting is unavailable,
      // remove local credentials. Remote revocation is not guaranteed.
    } finally {
      await _storage.clear();
    }
  }
}

String friendlyAuthError(Object error) {
  if (error is DioException) {
    if (error.response == null) {
      return 'Cannot connect to Django. Check that the backend is running on port 8000.';
    }
    final data = error.response?.data;
    if (data is Map) {
      final detail = data['detail'];
      if (detail != null) return detail.toString();
      final nonField = data['non_field_errors'];
      if (nonField != null) return nonField.toString();
      return data.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n');
    }
    return 'Request failed (HTTP ${error.response?.statusCode}).';
  }
  if (error is FormatException) return error.message;
  return 'Could not complete the request. Please try again.';
}
