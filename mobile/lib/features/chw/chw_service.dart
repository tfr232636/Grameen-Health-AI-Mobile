import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';

class ChwService {
  final _client = ApiClient();
  final _storage = TokenStorage();

  Future<Options> _authorizedOptions() async {
    final token = await _storage.getAccess();

    if (token == null || token.isEmpty) {
      throw StateError('No access token available.');
    }

    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Map<String, dynamic> _object(Object? data) {
    if (data is! Map) {
      throw const FormatException('Invalid API response.');
    }

    return Map<String, dynamic>.from(data);
  }

  List<Map<String, dynamic>> _list(Object? data) {
    if (data is! List) {
      throw const FormatException('Invalid API list.');
    }

    return data.map((item) {
      final row = _object(item);

      if (row['id'] is! int) {
        throw const FormatException('Invalid record ID.');
      }

      return row;
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getPatients() async {
    final response = await _client.dio.get(
      '/patients/',
      options: await _authorizedOptions(),
    );

    final data = response.data;

    if (data is Map) {
      if (data['next'] != null) {
        throw const FormatException(
          'Additional patient pages require pagination support.',
        );
      }

      return _list(data['results']);
    }

    return _list(data);
  }

  Future<List<Map<String, dynamic>>> getHighRiskCases() async {
    final response = await _client.dio.get(
      '/chw/high-risk-cases/',
      options: await _authorizedOptions(),
    );

    return _list(_object(response.data)['cases']);
  }

  Future<List<Map<String, dynamic>>> getAlerts() async {
    final response = await _client.dio.get(
      '/chw/alerts/',
      options: await _authorizedOptions(),
    );

    return _list(_object(response.data)['alerts']);
  }

  Future<void> markAlertRead(int alertId) async {
    if (alertId <= 0) {
      throw ArgumentError('Invalid alert ID.');
    }

    final response = await _client.dio.patch(
      '/chw/alerts/$alertId/read/',
      data: <String, dynamic>{},
      options: await _authorizedOptions(),
    );

    final alert = _object(_object(response.data)['alert']);

    if (alert['id'] != alertId || alert['status'] != 'read') {
      throw const FormatException('Alert update could not be confirmed.');
    }
  }

  Future<Map<String, dynamic>> createPatient(
    Map<String, dynamic> fields,
  ) async {
    final response = await _client.dio.post(
      '/patients/',
      data: fields,
      options: await _authorizedOptions(),
    );

    final patient = _object(response.data);

    if (patient['id'] is! int) {
      throw const FormatException('Patient creation could not be confirmed.');
    }

    return patient;
  }

  Future<Map<String, dynamic>> getPatient(int patientId) async {
    final response = await _client.dio.get(
      '/patients/$patientId/',
      options: await _authorizedOptions(),
    );

    final patient = _object(response.data);

    if (patient['id'] != patientId) {
      throw const FormatException('Patient ID mismatch.');
    }

    return patient;
  }

  Future<Map<String, dynamic>> updatePatient(
    int patientId,
    Map<String, dynamic> fields,
  ) async {
    final response = await _client.dio.patch(
      '/patients/$patientId/',
      data: fields,
      options: await _authorizedOptions(),
    );

    final patient = _object(response.data);

    if (patient['id'] != patientId) {
      throw const FormatException('Patient ID mismatch.');
    }

    return patient;
  }
}
