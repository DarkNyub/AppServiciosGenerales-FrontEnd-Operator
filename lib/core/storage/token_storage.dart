import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provider global para el almacenamiento seguro de sesión
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage(const FlutterSecureStorage());
});

/// Administra el Token JWT y los metadatos del operador en almacenamiento cifrado
class TokenStorage {
  final FlutterSecureStorage _storage;

  static const _keyToken = 'jwt_token';
  static const _keyUsuarioId = 'user_id';
  static const _keyRol = 'user_rol';
  static const _keyRolId = 'user_rol_id';
  static const _keyNombre = 'user_nombre';
  static const _keyEmail = 'user_email';

  TokenStorage(this._storage);

  Future<void> saveSession({
    required String token,
    int? usuarioId,
    String? rol,
    int? rolId,
    String? nombre,
    String? email,
  }) async {
    await _storage.write(key: _keyToken, value: token);
    if (usuarioId != null) {
      await _storage.write(key: _keyUsuarioId, value: usuarioId.toString());
    }
    if (rol != null) await _storage.write(key: _keyRol, value: rol);
    if (rolId != null) {
      await _storage.write(key: _keyRolId, value: rolId.toString());
    }
    if (nombre != null) await _storage.write(key: _keyNombre, value: nombre);
    if (email != null) await _storage.write(key: _keyEmail, value: email);
  }

  Future<String?> getToken() => _storage.read(key: _keyToken);
  Future<String?> getNombre() => _storage.read(key: _keyNombre);
  Future<String?> getEmail() => _storage.read(key: _keyEmail);
  Future<String?> getRol() => _storage.read(key: _keyRol);

  Future<int?> getUsuarioId() async {
    final val = await _storage.read(key: _keyUsuarioId);
    return val != null ? int.tryParse(val) : null;
  }

  Future<void> clearSession() => _storage.deleteAll();
}
