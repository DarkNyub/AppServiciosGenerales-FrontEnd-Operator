/// Estados globales posibles de la sesión del operador.
enum AuthStatus {
  checking, // Verificando o refrescando token al abrir la app
  authenticated, // Token válido y rol Operador confirmado
  unauthenticated, // Sin sesión o token expirado
}

/// Estado inmutable de autenticación para lógica global y de UI.
class AuthState {
  final AuthStatus status;
  final bool isLoading;
  final String? error;

  AuthState({
    this.status = AuthStatus.checking,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
