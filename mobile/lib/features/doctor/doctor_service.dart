import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';

class DoctorService {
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

  Future<List<Map<String, dynamic>>> getCases() async {
    final response = await _client.dio.get(
      '/doctor/cases/',
      options: await _authorizedOptions(),
    );

    final data = response.data;

    if (data is Map) {
      if (data['next'] != null) {
        throw const FormatException('Pagination required.');
      }
      return _list(data['results']);
    }

    return _list(data);
  }

  Future<Map<String, dynamic>> getCase(int id) async {
    final response = await _client.dio.get(
      '/doctor/cases/$id/',
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);

    if (_object(data['referral'])['id'] != id) {
      throw const FormatException('Referral ID mismatch.');
    }

    return data;
  }

  Future<List<Map<String, dynamic>>> getAlerts() async {
    final response = await _client.dio.get(
      '/doctor/alerts/',
      options: await _authorizedOptions(),
    );

    return _list(_object(response.data)['alerts']);
  }

  Future<void> markRead(int id) async {
    final response = await _client.dio.patch(
      '/doctor/alerts/$id/read/',
      data: <String, dynamic>{},
      options: await _authorizedOptions(),
    );

    final alert = _object(_object(response.data)['alert']);

    if (alert['id'] != id || alert['status'] != 'read') {
      throw const FormatException('Alert update not confirmed.');
    }
  }

  Future<Map<String, dynamic>> review({
    required int id,
    required String note,
    required String status,
  }) async {
    final response = await _client.dio.post(
      '/doctor/cases/$id/review/',
      data: {'note': note, 'status': status},
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);
    final referral = _object(data['referral']);
    final savedNote = _object(data['doctor_note']);

    if (referral['id'] != id ||
        referral['status'] != status ||
        savedNote['id'] is! int) {
      throw const FormatException('Review not confirmed.');
    }

    return savedNote;
  }

  Future<Map<String, dynamic>> getTranslation(int id) async {
    final response = await _client.dio.get(
      '/doctor/notes/$id/translation/bn/',
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);

    if (data['doctor_note_id'] != id) {
      throw const FormatException('Doctor note ID mismatch.');
    }

    return data;
  }

  Future<void> saveTranslation(int id, String text) async {
    final response = await _client.dio.put(
      '/doctor/notes/$id/translation/bn/',
      data: {'translated_text': text},
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);

    if (data['doctor_note_id'] != id ||
        _object(data['translation'])['status'] != 'draft') {
      throw const FormatException('Draft not confirmed.');
    }
  }

  Future<void> decideTranslation(int id, {required bool approve}) async {
    final action = approve ? 'approve' : 'reject';

    final response = await _client.dio.post(
      '/doctor/notes/$id/translation/bn/$action/',
      data: <String, dynamic>{},
      options: await _authorizedOptions(),
    );

    final data = _object(response.data);
    final translation = _object(data['translation']);

    if (data['doctor_note_id'] != id ||
        translation['status'] != (approve ? 'approved' : 'rejected') ||
        (approve && translation['is_current_approved'] != true)) {
      throw const FormatException('Translation decision not confirmed.');
    }
  }
}
