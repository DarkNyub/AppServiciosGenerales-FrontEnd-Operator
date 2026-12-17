import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/ui/login_screen.dart';
import '../../features/auth/ui/register_screen.dart';
import '../../features/citas/ui/home_screen.dart';
import '../../features/citas/ui/servicio_en_curso_screen.dart';

/// Enrutador principal de App Prestador con entrada obligatoria por autenticación.
///
/// Contexto: App Prestador - Navegación entre login, registro, tablero operativo y servicio en curso.
/// Reglas UI/Negocio: Recibe el citaId en la ruta /servicio/:id para permitir recarga segura desde el servidor.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/servicio/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return ServicioEnCursoScreen(citaId: id);
        },
      ),
    ],
  );
});
