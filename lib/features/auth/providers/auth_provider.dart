import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import 'auth_state.dart';

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(() => checkAuthStatus());
    return AuthState(status: AuthStatus.checking);
  }

  /// Revisa si hay sesión activa al abrir la app y refresca el JWT.
  Future<void> checkAuthStatus() async {
    final repository = ref.read(authRepositoryProvider);
    final isTokenValid = await repository.checkAndRefreshToken();

    if (isTokenValid) {
      state = state.copyWith(status: AuthStatus.authenticated);
    } else {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  /// Login manual desde la pantalla de inicio de sesión.
  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repository = ref.read(authRepositoryProvider);
      final success = await repository.login(email, password);

      if (success) {
        state = state.copyWith(
          isLoading: false,
          status: AuthStatus.authenticated,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Credenciales inválidas',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  /// Cierra sesión y devuelve el estado a no autenticado.
  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.logout();

    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      clearError: true,
    );
  }

  /// Registro completo de operador y cambio automático a estado autenticado.
  /// Ejecuta el registro de operador con múltiples actividades y actualiza el estado de sesión.
  ///
  /// Contexto: App Prestador - Gestión de autenticación.
  /// Reglas UI/Negocio: Delega la validación de catálogos y checks KYC al Backend.
  Future<bool> registrarOperador({
    required String nombreCompleto,
    required String email,
    required String password,
    required String telefono,
    required int medioTransporteId,
    required List<int> actividadIds,
    required int medioPagoId,
    required String numeroCuentaPago,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repository = ref.read(authRepositoryProvider);
      final success = await repository.registrarOperador(
        nombreCompleto: nombreCompleto,
        email: email,
        password: password,
        telefono: telefono,
        medioTransporteId: medioTransporteId,
        actividadIds: actividadIds,
        medioPagoId: medioPagoId,
        numeroCuentaPago: numeroCuentaPago,
      );

      state = state.copyWith(
        isLoading: false,
        status: success ? AuthStatus.authenticated : AuthStatus.unauthenticated,
      );
      return success;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
