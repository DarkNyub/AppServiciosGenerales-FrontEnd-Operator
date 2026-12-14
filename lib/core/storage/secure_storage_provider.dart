import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

/// Gestiona el almacenamiento cifrado del JWT y datos rápidos del operador.
class TokenStorage {
  final FlutterSecureStorage _storage;

  static const _keyToken = 'jwt_token';
  static const _keyNombre = 'user_nombre';
  static const _keyEmail = 'user_email';
  static const _keyUsuarioId = 'user_id';

  TokenStorage(this._storage);

  Future<void> saveToken(String token) async =>
      await _storage.write(key: _keyToken, value: token);

  Future<String?> getToken() async => await _storage.read(key: _keyToken);

  /// Guarda token y datos de perfil devueltos por Login / Refresh / Registro.
  Future<void> saveUserSession({
    required String token,
    String? nombreCompleto,
    String? email,
    int? usuarioId,
  }) async {
    await saveToken(token);
    if (nombreCompleto != null) {
      await _storage.write(key: _keyNombre, value: nombreCompleto);
    }
    if (email != null) {
      await _storage.write(key: _keyEmail, value: email);
    }
    if (usuarioId != null) {
      await _storage.write(key: _keyUsuarioId, value: usuarioId.toString());
    }
  }

  Future<String?> getNombre() async => await _storage.read(key: _keyNombre);
  Future<String?> getEmail() async => await _storage.read(key: _keyEmail);

  /// Limpia toda la sesión almacenada (usado en logout y errores 401).
  Future<void> deleteToken() async => await _storage.deleteAll();

  /// Verifica si existe un token válido guardado localmente.
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage(ref.read(secureStorageProvider));
});
