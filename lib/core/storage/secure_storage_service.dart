import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<String?> readAuthProvider();
  Future<void> writeAuthProvider(String provider);
  Future<void> clearAll();
}

class SecureStorageService implements TokenStorage {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _tokenKey = 'ai_mentor_auth_token';
  static const String _providerKey = 'ai_mentor_auth_provider';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<String?> readAuthProvider() => _storage.read(key: _providerKey);

  @override
  Future<void> writeAuthProvider(String provider) =>
      _storage.write(key: _providerKey, value: provider);

  @override
  Future<void> clearAll() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _providerKey);
  }
}
