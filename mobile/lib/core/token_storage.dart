import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Android Keystore-backed storage, using flutter_secure_storage 9.2.4.
class TokenStorage {
  const TokenStorage();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> save({required String access, required String refresh}) async {
    await _storage.write(key: 'jwt_access', value: access);
    await _storage.write(key: 'jwt_refresh', value: refresh);
  }

  Future<String?> getAccess() => _storage.read(key: 'jwt_access');
  Future<String?> getRefresh() => _storage.read(key: 'jwt_refresh');

  Future<void> updateAccess(String token) =>
      _storage.write(key: 'jwt_access', value: token);

  Future<void> clear() async {
    await _storage.delete(key: 'jwt_access');
    await _storage.delete(key: 'jwt_refresh');
  }
}
