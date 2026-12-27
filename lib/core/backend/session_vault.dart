import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the signed-in session is kept between runs.
abstract interface class SessionVault {
  Future<String?> read();
  Future<void> write(String? value);
}

/// Keeps it in the Keychain or, on Android, encrypted with a Keystore key.
class SecureSessionVault implements SessionVault {
  const SecureSessionVault();

  static const _key = 'session';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      // The key can be lost, for example after moving to a new phone. Then
      // the session is unreadable and signing in again is the way out.
      await _storage.delete(key: _key);
      return null;
    }
  }

  @override
  Future<void> write(String? value) => value == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: value);
}
