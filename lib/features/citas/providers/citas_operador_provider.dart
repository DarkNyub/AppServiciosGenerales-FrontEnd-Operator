import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../data/citas_operador_repository.dart';

/// Estado inmutable del tablero operativo del prestador.
class CitasOperadorState {
  final bool isLoading;
  final bool isUpdatingEstado;
  final bool isProcessingCita;
  final PerfilOperador? perfil;
  final ParametrosRadio? parametrosRadio;
  final List<CitaDisponible> ofertas;
  final List<CitaOperador> misCitas;
  final String? error;
  final String? mensajeExito;

  const CitasOperadorState({
    this.isLoading = false,
    this.isUpdatingEstado = false,
    this.isProcessingCita = false,
    this.perfil,
    this.parametrosRadio,
    this.ofertas = const [],
    this.misCitas = const [],
    this.error,
    this.mensajeExito,
  });

  CitasOperadorState copyWith({
    bool? isLoading,
    bool? isUpdatingEstado,
    bool? isProcessingCita,
    PerfilOperador? perfil,
    ParametrosRadio? parametrosRadio,
    List<CitaDisponible>? ofertas,
    List<CitaOperador>? misCitas,
    String? error,
    String? mensajeExito,
    bool clearError = false,
    bool clearMensaje = false,
  }) {
    return CitasOperadorState(
      isLoading: isLoading ?? this.isLoading,
      isUpdatingEstado: isUpdatingEstado ?? this.isUpdatingEstado,
      isProcessingCita: isProcessingCita ?? this.isProcessingCita,
      perfil: perfil ?? this.perfil,
      parametrosRadio: parametrosRadio ?? this.parametrosRadio,
      ofertas: ofertas ?? this.ofertas,
      misCitas: misCitas ?? this.misCitas,
      error: clearError ? null : (error ?? this.error),
      mensajeExito: clearMensaje ? null : (mensajeExito ?? this.mensajeExito),
    );
  }
}

/// Notifier que orquesta disponibilidad GPS, radio dinámico, ofertas y ciclo completo de servicios asignados.
///
/// Contexto: App Prestador - HomeScreen y ServicioEnCursoScreen.
/// Reglas UI/Negocio: Exige GPS activo para conectarse, delega ventana UTC/cierre al servidor y refresca bandejas.
class CitasOperadorNotifier extends Notifier<CitasOperadorState> {
  @override
  CitasOperadorState build() => const CitasOperadorState();

  /// Carga en paralelo el perfil KYC, rango de radio desde BD, mis servicios y ofertas si está conectado.
  Future<void> cargarTablero() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final (perfil, parametrosRadio, misCitas) = await (
        repo.getPerfilOperador(),
        repo.getParametrosRadio(),
        repo.getMisCitas(),
      ).wait;

      List<CitaDisponible> ofertas = const [];
      if (perfil.puedeOperar && perfil.disponible) {
        try {
          ofertas = await repo.getCitasDisponibles();
        } catch (_) {
          ofertas = const [];
        }
      }

      state = state.copyWith(
        isLoading: false,
        perfil: perfil,
        parametrosRadio: parametrosRadio,
        misCitas: misCitas,
        ofertas: ofertas,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Activa o desactiva disponibilidad capturando ubicación GPS real cuando el prestador se conecta.
  Future<void> cambiarDisponibilidad(bool activar) async {
    final perfilActual = state.perfil;
    if (perfilActual == null) return;

    state = state.copyWith(
      isUpdatingEstado: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      double? lat;
      double? lng;
      if (activar) {
        final pos = await _obtenerPosicionGps();
        lat = pos.latitude;
        lng = pos.longitude;
      }

      final repo = ref.read(citasOperadorRepositoryProvider);
      final resp = await repo.actualizarEstadoOperador(
        disponible: activar,
        latitud: lat,
        longitud: lng,
        radioCoberturaKm: perfilActual.radioCoberturaKm,
      );

      final perfilActualizado = perfilActual.copyWith(
        disponible: resp['disponible'] ?? resp['Disponible'] ?? activar,
        radioCoberturaKm:
            ((resp['radioCoberturaKm'] ??
                        resp['RadioCoberturaKm'] ??
                        perfilActual.radioCoberturaKm)
                    as num)
                .toInt(),
        latitudActual:
            ((resp['latitudActual'] ?? resp['LatitudActual'] ?? lat) as num?)
                ?.toDouble(),
        longitudActual:
            ((resp['longitudActual'] ?? resp['LongitudActual'] ?? lng) as num?)
                ?.toDouble(),
      );

      final ofertas = perfilActualizado.disponible
          ? await repo.getCitasDisponibles()
          : const <CitaDisponible>[];

      state = state.copyWith(
        isUpdatingEstado: false,
        perfil: perfilActualizado,
        ofertas: ofertas,
        mensajeExito:
            (resp['mensaje'] ?? resp['Mensaje'] ?? 'Estado actualizado')
                .toString(),
      );
    } catch (e) {
      state = state.copyWith(
        isUpdatingEstado: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Actualiza el radio de cobertura en kilómetros (validado por servidor contra ParametrosSistema).
  Future<void> actualizarRadio(int nuevoRadioKm) async {
    final perfilActual = state.perfil;
    if (perfilActual == null) return;

    state = state.copyWith(
      isUpdatingEstado: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      await repo.actualizarEstadoOperador(
        disponible: perfilActual.disponible,
        radioCoberturaKm: nuevoRadioKm,
      );

      final perfilActualizado = perfilActual.copyWith(
        radioCoberturaKm: nuevoRadioKm,
      );
      final ofertas = perfilActualizado.disponible
          ? await repo.getCitasDisponibles()
          : const <CitaDisponible>[];

      state = state.copyWith(
        isUpdatingEstado: false,
        perfil: perfilActualizado,
        ofertas: ofertas,
        mensajeExito: 'Radio de cobertura actualizado a $nuevoRadioKm km.',
      );
    } catch (e) {
      state = state.copyWith(
        isUpdatingEstado: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Acepta una oferta con bloqueo atómico en servidor y actualiza ambas bandejas.
  Future<bool> aceptarOferta(int citaId) async {
    state = state.copyWith(
      isProcessingCita: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final mensaje = await repo.aceptarCita(citaId);
      final (misCitas, ofertas) = await (
        repo.getMisCitas(),
        repo.getCitasDisponibles(),
      ).wait;

      state = state.copyWith(
        isProcessingCita: false,
        misCitas: misCitas,
        ofertas: ofertas,
        mensajeExito: mensaje,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingCita: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  /// Marca el desplazamiento en camino hacia el destino del servicio.
  Future<bool> marcarEnCamino(int citaId) async {
    state = state.copyWith(
      isProcessingCita: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final mensaje = await repo.marcarEnCamino(citaId);
      final misCitas = await repo.getMisCitas();

      state = state.copyWith(
        isProcessingCita: false,
        misCitas: misCitas,
        mensajeExito: mensaje,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingCita: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  /// Reporta llegada del operador al sitio y abre la ventana UTC de confirmación del cliente.
  Future<bool> reportarLlegada(int citaId) async {
    state = state.copyWith(
      isProcessingCita: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final mensaje = await repo.reportarLlegada(citaId);
      final misCitas = await repo.getMisCitas();

      state = state.copyWith(
        isProcessingCita: false,
        misCitas: misCitas,
        mensajeExito: mensaje,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingCita: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  /// Finaliza el servicio en curso enviando las respuestas del formulario dinámico de cierre.
  Future<bool> finalizarServicio(
    int citaId, {
    List<RespuestaCampoInput>? respuestasCampos,
  }) async {
    state = state.copyWith(
      isProcessingCita: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final mensaje = await repo.finalizarCita(
        citaId,
        respuestasCampos: respuestasCampos,
      );
      final misCitas = await repo.getMisCitas();

      state = state.copyWith(
        isProcessingCita: false,
        misCitas: misCitas,
        mensajeExito: mensaje,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingCita: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  /// Envía la calificación del operador hacia el cliente sobre una cita finalizada.
  Future<bool> calificarCliente({
    required int citaId,
    required int puntaje,
    String? comentario,
  }) async {
    state = state.copyWith(
      isProcessingCita: true,
      clearError: true,
      clearMensaje: true,
    );

    try {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final mensaje = await repo.calificarCita(
        citaId: citaId,
        puntaje: puntaje,
        comentario: comentario,
      );
      final misCitas = await repo.getMisCitas();

      state = state.copyWith(
        isProcessingCita: false,
        misCitas: misCitas,
        mensajeExito: mensaje,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingCita: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  Future<Position> _obtenerPosicionGps() async {
    final servicioActivo = await Geolocator.isLocationServiceEnabled();
    if (!servicioActivo) {
      throw Exception('Activa el GPS de tu dispositivo para conectarte.');
    }

    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied) {
        throw Exception(
          'Debes conceder permiso de ubicación para recibir ofertas.',
        );
      }
    }

    if (permiso == LocationPermission.deniedForever) {
      throw Exception(
        'Permiso de ubicación bloqueado. Habilítalo desde los ajustes del dispositivo.',
      );
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }
}

/// Provider global del tablero operativo de App Prestador.
final citasOperadorProvider =
    NotifierProvider<CitasOperadorNotifier, CitasOperadorState>(() {
      return CitasOperadorNotifier();
    });

/// Agrupa detalle, respuestas Ley 1581 y campos dinámicos de etapa Cierre para ServicioEnCursoScreen.
class DetalleCitaOperadorData {
  final CitaOperador cita;
  final List<RespuestaCampoCita> respuestas;
  final List<CampoCierreActividad> camposCierre;

  const DetalleCitaOperadorData({
    required this.cita,
    required this.respuestas,
    required this.camposCierre,
  });
}

/// Carga detalle, respuestas autorizadas y campos dinámicos de cierre de una Cita asignada.
final detalleCitaOperadorProvider = FutureProvider.autoDispose
    .family<DetalleCitaOperadorData, int>((ref, citaId) async {
      final repo = ref.read(citasOperadorRepositoryProvider);
      final cita = await repo.getDetalleCita(citaId);

      final respuestasFuture = cita.estaActiva
          ? repo.getRespuestasCita(citaId)
          : Future.value(const <RespuestaCampoCita>[]);
      final camposCierreFuture = cita.estado == 'EnCurso'
          ? repo.getCamposCierreActividad(cita.actividadId)
          : Future.value(const <CampoCierreActividad>[]);

      final (respuestas, camposCierre) = await (
        respuestasFuture,
        camposCierreFuture,
      ).wait;

      return DetalleCitaOperadorData(
        cita: cita,
        respuestas: respuestas,
        camposCierre: camposCierre,
      );
    });
