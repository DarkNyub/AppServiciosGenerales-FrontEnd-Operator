import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/citas/providers/citas_operador_provider.dart';
import '../router/app_router.dart';

/// Llave global para mostrar avisos push cuando la app del prestador está abierta.
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Provider del servicio transversal de notificaciones push FCM en App Prestador.
final fcmServiceProvider = Provider<FcmService>((ref) => FcmService(ref));

/// Gestiona permisos, token FCM, refresco en vivo de ofertas y navegación validada en servidor.
///
/// Contexto: App Prestador - Alertas inmediatas de nuevas ofertas cercanas y eventos de citas.
/// Reglas UI/Negocio: Al recibir NUEVA_OFERTA recarga el tablero desde el servidor (bloqueo atómico al aceptar).
class FcmService {
  final Ref _ref;
  bool _inicializado = false;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;

  FcmService(this._ref);

  /// Solicita permisos push, sincroniza el token actual y activa los listeners de FCM.
  Future<void> inicializar() async {
    if (_inicializado) return;
    _inicializado = true;

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      // Suscribir primero a onRegistered para capturar la emisión inicial de register() y futuras rotaciones
      _tokenSub = messaging.onRegistered.listen((token) {
        if (token.isNotEmpty) {
          _ref.read(authRepositoryProvider).registrarDispositivoFcm(token);
        }
      });

      await messaging.register();

      _foregroundSub = FirebaseMessaging.onMessage.listen(
        _manejarMensajeEnPrimerPlano,
      );
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(
        _manejarAperturaNotificacion,
      );

      final mensajeInicial = await messaging.getInitialMessage();
      if (mensajeInicial != null) {
        await _manejarAperturaNotificacion(mensajeInicial);
      }
    } catch (_) {
      // No bloquea el arranque si el dispositivo/emulador no tiene Google Play Services
    }
  }

  void _manejarMensajeEnPrimerPlano(RemoteMessage message) {
    final evento = (message.data['evento'] ?? '').toString();
    final titulo = message.notification?.title ?? 'Nueva notificación';
    final cuerpo = message.notification?.body ?? '';

    if (evento == 'NUEVA_OFERTA') {
      _ref.read(citasOperadorProvider.notifier).cargarTablero();
    }

    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(cuerpo.isEmpty ? titulo : '$titulo: $cuerpo'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Abrir',
          onPressed: () => _navegarSegunEvento(message),
        ),
      ),
    );
  }

  Future<void> _manejarAperturaNotificacion(RemoteMessage message) async {
    await _navegarSegunEvento(message);
  }

  Future<void> _navegarSegunEvento(RemoteMessage message) async {
    final evento = (message.data['evento'] ?? '').toString();
    final citaId = int.tryParse((message.data['citaId'] ?? '').toString());

    if (evento == 'NUEVA_OFERTA' || citaId == null) {
      await _ref.read(citasOperadorProvider.notifier).cargarTablero();
      _ref.read(appRouterProvider).go('/home');
      return;
    }

    _ref.read(appRouterProvider).push('/servicio/$citaId');
  }

  void dispose() {
    _tokenSub?.cancel();
    _foregroundSub?.cancel();
    _openedSub?.cancel();
  }
}
