import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/storage/secure_storage_provider.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.read(dioProvider), ref.read(tokenStorageProvider));
});

class AuthRepository {
  final Dio _dio;
  final TokenStorage _tokenStorage;

  AuthRepository(this._dio, this._tokenStorage);

  /// Inicia sesión validando estrictamente que el rol sea Operador.
  Future<bool> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/Autenticacion/login',
        data: {'email': email, 'password': password},
      );

      final data = response.data as Map<String, dynamic>;
      final token = data['token'] ?? data['Token'];
      final rol = (data['rol'] ?? data['Rol'] ?? '').toString();

      if (token == null) return false;

      if (rol.toLowerCase() != 'operador') {
        throw Exception('Esta aplicación es exclusiva para operadores.');
      }

      await _tokenStorage.saveUserSession(
        token: token,
        nombreCompleto: data['nombreCompleto'] ?? data['NombreCompleto'],
        email: data['email'] ?? data['Email'],
        usuarioId: data['usuarioId'] ?? data['UsuarioId'],
      );
      return true;
    } on DioException catch (e) {
      final mensajeError = e.response?.data is Map
          ? (e.response?.data['mensaje'] ??
                'Error de conexión al iniciar sesión')
          : 'Error de conexión al iniciar sesión';
      throw Exception(mensajeError);
    }
  }

  /// Verifica si existe un token guardado e intenta refrescarlo en el backend.
  Future<bool> checkAndRefreshToken() async {
    final hasToken = await _tokenStorage.hasToken();
    if (!hasToken) {
      return false;
    }

    try {
      final response = await _dio.post('/Autenticacion/refresh-token');
      final data = response.data as Map<String, dynamic>;
      final newToken = data['token'] ?? data['Token'];
      final rol = (data['rol'] ?? data['Rol'] ?? '').toString();

      if (newToken != null && rol.toLowerCase() == 'operador') {
        await _tokenStorage.saveUserSession(
          token: newToken,
          nombreCompleto: data['nombreCompleto'] ?? data['NombreCompleto'],
          email: data['email'] ?? data['Email'],
          usuarioId: data['usuarioId'] ?? data['UsuarioId'],
        );
        return true;
      }

      await _tokenStorage.deleteToken();
      return false;
    } catch (_) {
      await _tokenStorage.deleteToken();
      return false;
    }
  }

  /// Cierra sesión eliminando el token y datos locales.
  Future<void> logout() async {
    await _tokenStorage.deleteToken();
  }

  /// Registra un nuevo operador con sus actividades habilitadas y datos bancarios.
  ///
  /// Contexto: App Prestador - Alta de operador en Backend .NET 10.
  /// Reglas UI/Negocio: Envía actividadIds (M:N), medioPagoId y numeroCuentaPago; inicia pendiente de KYC.
  Future<bool> registrarOperador({
    required String nombreCompleto,
    required String email,
    required String password,
    required String telefono,
    required int medioTransporteId,
    required List<int> actividadIds,
    required int medioPagoId,
    required String numeroCuentaPago,
    int? ciudadId,
  }) async {
    try {
      final response = await _dio.post(
        '/Usuarios/registro-operador',
        data: {
          'nombreCompleto': nombreCompleto,
          'email': email,
          'password': password,
          'telefono': telefono,
          'medioTransporteId': medioTransporteId,
          'actividadIds': actividadIds,
          'medioPagoId': medioPagoId,
          'numeroCuentaPago': numeroCuentaPago,
          'ciudadId': ciudadId,
        },
      );

      if (response.data is Map &&
          (response.data['token'] != null || response.data['Token'] != null)) {
        final token = response.data['token'] ?? response.data['Token'];
        await _tokenStorage.saveUserSession(
          token: token,
          nombreCompleto: nombreCompleto,
          email: email,
          usuarioId: response.data['usuarioId'] ?? response.data['UsuarioId'],
        );
        return true;
      }

      return await login(email, password);
    } on DioException catch (e) {
      final mensajeError = e.response?.data is Map
          ? (e.response?.data['mensaje'] ??
                e.response?.data['Mensaje'] ??
                'Error al registrar operador')
          : 'Error de conexión al registrar';
      throw Exception(mensajeError);
    }
  }
}
