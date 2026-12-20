import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';

// =====================================================
// PATIENT HEALTH PROFILE MODEL
// =====================================================

class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.pregnancyStatus,
    this.phone,
    this.village,
    this.unionName,
    this.upazila,
    this.district,
    this.emergencyContact,
    this.assignedChw,
    this.assignedChwName,
  });

  final int id;
  final String name;
  final int age;
  final String gender;
  final String pregnancyStatus;

  final String? phone;
  final String? village;
  final String? unionName;
  final String? upazila;
  final String? district;
  final String? emergencyContact;

  final int? assignedChw;
  final String? assignedChwName;

  bool get isPregnant => pregnancyStatus == 'yes';

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    return PatientProfile(
      id: json['id'] as int,
      name: json['name'] as String,
      age: json['age'] as int,
      gender: json['gender'] as String,
      pregnancyStatus: json['pregnancy_status'] as String,
      phone: json['phone'] as String?,
      village: json['village'] as String?,
      unionName: json['union_name'] as String?,
      upazila: json['upazila'] as String?,
      district: json['district'] as String?,
      emergencyContact: json['emergency_contact'] as String?,
      assignedChw: json['assigned_chw'] as int?,
      assignedChwName: json['assigned_chw_name'] as String?,
    );
  }
}

// =====================================================
// PATIENT DASHBOARD MODEL
// =====================================================

class PatientDashboardData {
  const PatientDashboardData({
    required this.profileExists,
    this.patient,
    this.latestRisk,
    this.latestReferral,
    this.latestDoctorNote,
  });

  final bool profileExists;

  final Map<String, dynamic>? patient;
  final Map<String, dynamic>? latestRisk;
  final Map<String, dynamic>? latestReferral;
  final Map<String, dynamic>? latestDoctorNote;

  int? get patientId => patient?['id'] as int?;

  String? get patientName => patient?['name'] as String?;

  bool get isPregnant => patient?['pregnancy_status'] == 'yes';

  factory PatientDashboardData.fromJson(Map<String, dynamic> json) {
    return PatientDashboardData(
      profileExists: json['profile_exists'] as bool,
      patient: json['patient'] as Map<String, dynamic>?,
      latestRisk: json['latest_risk'] as Map<String, dynamic>?,
      latestReferral: json['latest_referral'] as Map<String, dynamic>?,
      latestDoctorNote: json['latest_doctor_note'] as Map<String, dynamic>?,
    );
  }
}

// =====================================================
// PATIENT API SERVICE
// =====================================================

class PatientService {
  Future<Map<String, dynamic>> submitMaternalAssessment({
    required int patientId,
    required Map<String, dynamic> fields,
  }) async {
    if (patientId <= 0) {
      throw ArgumentError('Invalid patient ID.');
    }

    final response = await _client.dio.post(
      '/triage/maternal/',
      data: {...fields, 'patient': patientId},
      options: await _authorizedOptions(),
    );

    final result = _object(response.data);

    if (result['maternal_record_id'] is! int ||
        result['risk_result_id'] is! int ||
        result['raw_score'] is! int ||
        result['risk_score'] is! int ||
        result['risk_level'] is! String ||
        result['main_reasons'] is! List ||
        result['alerts_created'] is! List ||
        result['emergency_override'] is! bool) {
      throw const FormatException(
        'Maternal assessment response could not be confirmed.',
      );
    }

    return result;
  }

  Future<Map<String, dynamic>> submitGeneralAssessment({
    required int patientId,
    required Map<String, dynamic> fields,
  }) async {
    if (patientId <= 0) {
      throw ArgumentError('Invalid patient ID.');
    }

    final response = await _client.dio.post(
      '/triage/general/',
      data: {...fields, 'patient': patientId},
      options: await _authorizedOptions(),
    );

    final result = _object(response.data);

    if (result['risk_result_id'] is! int ||
        result['risk_score'] is! int ||
        result['risk_level'] is! String ||
        result['emergency_override'] is! bool) {
      throw const FormatException(
        'Assessment response could not be confirmed.',
      );
    }

    return result;
  }

  PatientService({ApiClient? client, TokenStorage? storage})
    : _client = client ?? ApiClient(),
      _storage = storage ?? TokenStorage();

  final ApiClient _client;
  final TokenStorage _storage;

  static const _base = '/patients';

  Future<Options> _authorizedOptions() async {
    final token = await _storage.getAccess();

    if (token == null || token.trim().isEmpty) {
      throw StateError('Authentication required.');
    }

    return Options(
      headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
    );
  }

  Map<String, dynamic> _object(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid API response.');
    }

    return data;
  }

  // Prevent ownership and assignment fields from
  // being included in patient profile requests.

  static const _editableFields = <String>{
    'name',
    'age',
    'gender',
    'phone',
    'village',
    'union_name',
    'upazila',
    'district',
    'pregnancy_status',
    'emergency_contact',
  };

  Map<String, dynamic> _profilePayload(Map<String, dynamic> data) {
    if (data.keys.any((key) => !_editableFields.contains(key))) {
      throw ArgumentError('Unsupported patient profile field.');
    }

    return Map<String, dynamic>.from(data);
  }

  // ===================================================
  // GET LOGGED-IN PATIENT PROFILE
  // ===================================================

  Future<PatientProfile?> getMyProfile() async {
    final response = await _client.dio.get(
      '$_base/me/',
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);

    final exists = data['profile_exists'] as bool;

    if (!exists) {
      return null;
    }

    return PatientProfile.fromJson(_object(data['patient']));
  }

  // ===================================================
  // CREATE PATIENT HEALTH PROFILE
  // ===================================================

  Future<PatientProfile> createProfile(Map<String, dynamic> fields) async {
    final response = await _client.dio.post(
      '$_base/me/',
      data: _profilePayload(fields),
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);

    return PatientProfile.fromJson(_object(data['patient']));
  }

  // ===================================================
  // UPDATE PATIENT HEALTH PROFILE
  // ===================================================

  Future<PatientProfile> updateProfile(Map<String, dynamic> fields) async {
    final response = await _client.dio.patch(
      '$_base/me/',
      data: _profilePayload(fields),
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);

    return PatientProfile.fromJson(_object(data['patient']));
  }

  // ===================================================
  // GET LIVE PATIENT DASHBOARD
  // ===================================================

  Future<PatientDashboardData> getDashboard() async {
    final response = await _client.dio.get(
      '$_base/me/dashboard/',
      options: await _authorizedOptions(),
    );

    return PatientDashboardData.fromJson(_object(response.data));
  }

  // ===================================================
  // GET PATIENT MEDICAL HISTORY
  // ===================================================

  Future<Map<String, dynamic>> getHistory(int patientId) async {
    if (patientId <= 0) {
      throw ArgumentError('Invalid patient ID.');
    }

    final response = await _client.dio.get(
      '$_base/$patientId/history/',
      options: await _authorizedOptions(),
    );

    return _object(response.data);
  }
}
