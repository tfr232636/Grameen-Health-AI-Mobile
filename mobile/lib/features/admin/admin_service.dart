import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';

Map<String, dynamic> _asMap(Object? value) {
  if (value is! Map) {
    throw const FormatException('Invalid server response.');
  }

  return Map<String, dynamic>.from(value);
}

// ============================================================
// ADMIN DASHBOARD STATISTICS MODEL
// ============================================================

class AdminDashboardStats {
  AdminDashboardStats(Map<String, dynamic> data)
    : _data = Map.unmodifiable(data);

  final Map<String, dynamic> _data;

  int count(String key) {
    final value = _data[key];

    if (value is! int) {
      throw FormatException('Invalid statistic: $key');
    }

    return value;
  }

  int get totalUsers => count('total_users');
  int get totalPatients => count('total_patients');
  int get totalChws => count('total_chws');
  int get totalDoctors => count('total_doctors');
  int get totalAdmins => count('total_admins');

  int get activeUsers => count('active_users');
  int get inactiveUsers => count('inactive_users');

  int get activePatients => count('active_patients');
  int get activeChws => count('active_chws');
  int get activeDoctors => count('active_doctors');

  int get inactivePatients => count('inactive_patients');
  int get inactiveChws => count('inactive_chws');
  int get inactiveDoctors => count('inactive_doctors');

  int get pendingDoctorVerifications => count('pending_doctor_verifications');

  int get verifiedDoctors => count('verified_doctors');

  int get rejectedDoctors => count('rejected_doctors');

  int get verifiedInactiveDoctors => count('verified_inactive_doctors');

  int get doctorsWithoutProfile => count('doctors_without_profile');
}

// ============================================================
// ADMIN USER MODEL
// ============================================================

class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String status;

  bool get isActive => status == 'active';
  bool get isPatient => role == 'patient';
  bool get isChw => role == 'chw';
  bool get isDoctor => role == 'doctor';

  factory AdminUser.fromJson(Map<String, dynamic> data) {
    return AdminUser(
      id: (data['id'] as num).toInt(),
      name: data['name'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String?,
      role: data['role'] as String,
      status: data['status'] as String,
    );
  }
}

// ============================================================
// DOCTOR CREDENTIAL MODEL
// ============================================================

class AdminDoctorDetails {
  const AdminDoctorDetails({
    required this.doctor,
    required this.hasProfile,
    required this.bmdcRegistrationNumber,
    required this.specialization,
    required this.verificationStatus,
    required this.verifiedBy,
    required this.verifiedAt,
  });

  final AdminUser doctor;
  final bool hasProfile;

  final String? bmdcRegistrationNumber;
  final String? specialization;
  final String? verificationStatus;

  final int? verifiedBy;
  final DateTime? verifiedAt;

  bool get isVerified => verificationStatus == 'verified';

  bool get isPending => verificationStatus == 'pending';

  bool get isRejected => verificationStatus == 'rejected';

  factory AdminDoctorDetails.fromJson(Map<String, dynamic> data) {
    final credentials = data['credentials'] == null
        ? <String, dynamic>{}
        : _asMap(data['credentials']);

    return AdminDoctorDetails(
      doctor: AdminUser.fromJson(_asMap(data['doctor'])),
      hasProfile: data['has_doctor_profile'] as bool,
      bmdcRegistrationNumber:
          credentials['bmdc_registration_number'] as String?,
      specialization: credentials['specialization'] as String?,
      verificationStatus: credentials['verification_status'] as String?,
      verifiedBy: (credentials['verified_by'] as num?)?.toInt(),
      verifiedAt: DateTime.tryParse(
        credentials['verified_at']?.toString() ?? '',
      ),
    );
  }
}

// ============================================================
// ADMIN API SERVICE
// ============================================================

class AdminService {
  AdminService({ApiClient? client, TokenStorage? storage})
    : _client = client ?? ApiClient(),
      _storage = storage ?? const TokenStorage();

  final ApiClient _client;
  final TokenStorage _storage;

  static const _base = '/auth/admin';

  Future<Options> _authorizedOptions() async {
    final access = await _storage.getAccess();

    if (access == null || access.isEmpty) {
      throw StateError('Authentication required. Please log in again.');
    }

    return Options(headers: {'Authorization': 'Bearer $access'});
  }

  // 1. Dashboard Statistics

  Future<AdminDashboardStats> getDashboardStats() async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '$_base/dashboard/stats/',
      options: await _authorizedOptions(),
    );

    final data = _asMap(response.data);

    return AdminDashboardStats(_asMap(data['statistics']));
  }

  // 2. User List

  Future<List<AdminUser>> getUsers() async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '$_base/users/',
      options: await _authorizedOptions(),
    );

    final data = _asMap(response.data);
    final users = data['users'];

    if (users is! List) {
      throw const FormatException('Invalid user list.');
    }

    return users
        .map((user) => AdminUser.fromJson(_asMap(user)))
        .toList(growable: false);
  }

  // 3. Account Activation / Deactivation

  Future<AdminUser> updateUserStatus({
    required int userId,
    required bool active,
  }) async {
    final response = await _client.dio.patch<Map<String, dynamic>>(
      '$_base/users/$userId/status/',
      data: {'status': active ? 'active' : 'inactive'},
      options: await _authorizedOptions(),
    );

    return AdminUser.fromJson(_asMap(_asMap(response.data)['user']));
  }

  // 4. Doctor Credential Details

  Future<AdminDoctorDetails> getDoctorCredentials(int userId) async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '$_base/doctors/$userId/credentials/',
      options: await _authorizedOptions(),
    );

    return AdminDoctorDetails.fromJson(_asMap(response.data));
  }

  // 5. Doctor Verification / Rejection

  Future<void> verifyDoctor({
    required int userId,
    required bool approved,
  }) async {
    await _client.dio.patch<Map<String, dynamic>>(
      '$_base/doctors/$userId/verify/',
      data: {'verification_status': approved ? 'verified' : 'rejected'},
      options: await _authorizedOptions(),
    );
  }

  // 6. Admin Creates Doctor Account

  Future<AdminUser> createDoctor({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String bmdcRegistrationNumber,
    required String specialization,
  }) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '$_base/doctors/create/',
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'bmdc_registration_number': bmdcRegistrationNumber.trim(),
        'specialization': specialization.trim(),
      },
      options: await _authorizedOptions(),
    );

    return AdminUser.fromJson(_asMap(_asMap(response.data)['user']));
  }
}
