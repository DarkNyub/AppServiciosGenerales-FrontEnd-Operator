import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';

/// Actividad habilitada dentro del perfil del operador autenticado.
class ActividadHabilitada {
  final int actividadId;
  final String nombre;

  const ActividadHabilitada({required this.actividadId, required this.nombre});

  factory ActividadHabilitada.fromJson(Map<String, dynamic> json) {
    return ActividadHabilitada(
      actividadId: ((json['actividadId'] ?? json['ActividadId'] ?? 0) as num)
          .toInt(),
      nombre: (json['nombre'] ?? json['Nombre'] ?? '').toString(),
    );
  }
}

/// Perfil operativo completo del prestador con estado real de checks KYC y zona GPS.
///
/// Contexto: App Prestador - Encabezado operativo y control de disponibilidad.
/// Reglas UI/Negocio: Refleja puedeOperar y checks desde el Backend; no permite operar sin KYC aprobado.
class PerfilOperador {
  final int operadorId;
  final int usuarioId;
  final String nombreCompleto;
  final String email;
  final String telefono;
  final bool disponible;
  final bool kycIdentidadAprobado;
  final bool kycAntecedentesAprobado;
  final bool cuentaPagoValidada;
  final bool puedeOperar;
  final int? ciudadId;
  final String? ciudadNombre;
  final int medioTransporteId;
  final String medioTransporteNombre;
  final int? medioPagoId;
  final String? medioPagoNombre;
  final String numeroCuentaPago;
  final int radioCoberturaKm;
  final double? latitudActual;
  final double? longitudActual;
  final DateTime? ultimaUbicacionUtc;
  final List<ActividadHabilitada> actividades;

  const PerfilOperador({
    required this.operadorId,
    required this.usuarioId,
    required this.nombreCompleto,
    required this.email,
    required this.telefono,
    required this.disponible,
    required this.kycIdentidadAprobado,
    required this.kycAntecedentesAprobado,
    required this.cuentaPagoValidada,
    required this.puedeOperar,
    this.ciudadId,
    this.ciudadNombre,
    required this.medioTransporteId,
    required this.medioTransporteNombre,
    this.medioPagoId,
    this.medioPagoNombre,
    required this.numeroCuentaPago,
    required this.radioCoberturaKm,
    this.latitudActual,
    this.longitudActual,
    this.ultimaUbicacionUtc,
    required this.actividades,
  });

  PerfilOperador copyWith({
    bool? disponible,
    int? radioCoberturaKm,
    double? latitudActual,
    double? longitudActual,
    DateTime? ultimaUbicacionUtc,
  }) {
    return PerfilOperador(
      operadorId: operadorId,
      usuarioId: usuarioId,
      nombreCompleto: nombreCompleto,
      email: email,
      telefono: telefono,
      disponible: disponible ?? this.disponible,
      kycIdentidadAprobado: kycIdentidadAprobado,
      kycAntecedentesAprobado: kycAntecedentesAprobado,
      cuentaPagoValidada: cuentaPagoValidada,
      puedeOperar: puedeOperar,
      ciudadId: ciudadId,
      ciudadNombre: ciudadNombre,
      medioTransporteId: medioTransporteId,
      medioTransporteNombre: medioTransporteNombre,
      medioPagoId: medioPagoId,
      medioPagoNombre: medioPagoNombre,
      numeroCuentaPago: numeroCuentaPago,
      radioCoberturaKm: radioCoberturaKm ?? this.radioCoberturaKm,
      latitudActual: latitudActual ?? this.latitudActual,
      longitudActual: longitudActual ?? this.longitudActual,
      ultimaUbicacionUtc: ultimaUbicacionUtc ?? this.ultimaUbicacionUtc,
      actividades: actividades,
    );
  }

  factory PerfilOperador.fromJson(Map<String, dynamic> json) {
    final rawActividades =
        (json['actividades'] ?? json['Actividades'] ?? []) as List;
    final rawUbicacionUtc =
        json['ultimaUbicacionUtc'] ?? json['UltimaUbicacionUtc'];

    return PerfilOperador(
      operadorId: ((json['operadorId'] ?? json['OperadorId'] ?? 0) as num)
          .toInt(),
      usuarioId: ((json['usuarioId'] ?? json['UsuarioId'] ?? 0) as num).toInt(),
      nombreCompleto: (json['nombreCompleto'] ?? json['NombreCompleto'] ?? '')
          .toString(),
      email: (json['email'] ?? json['Email'] ?? '').toString(),
      telefono: (json['telefono'] ?? json['Telefono'] ?? '').toString(),
      disponible: json['disponible'] ?? json['Disponible'] ?? false,
      kycIdentidadAprobado:
          json['kycIdentidadAprobado'] ?? json['KycIdentidadAprobado'] ?? false,
      kycAntecedentesAprobado:
          json['kycAntecedentesAprobado'] ??
          json['KycAntecedentesAprobado'] ??
          false,
      cuentaPagoValidada:
          json['cuentaPagoValidada'] ?? json['CuentaPagoValidada'] ?? false,
      puedeOperar: json['puedeOperar'] ?? json['PuedeOperar'] ?? false,
      ciudadId: (json['ciudadId'] ?? json['CiudadId']) as int?,
      ciudadNombre: (json['ciudadNombre'] ?? json['CiudadNombre'])?.toString(),
      medioTransporteId:
          ((json['medioTransporteId'] ?? json['MedioTransporteId'] ?? 0) as num)
              .toInt(),
      medioTransporteNombre:
          (json['medioTransporteNombre'] ?? json['MedioTransporteNombre'] ?? '')
              .toString(),
      medioPagoId: (json['medioPagoId'] ?? json['MedioPagoId']) as int?,
      medioPagoNombre: (json['medioPagoNombre'] ?? json['MedioPagoNombre'])
          ?.toString(),
      numeroCuentaPago:
          (json['numeroCuentaPago'] ?? json['NumeroCuentaPago'] ?? '')
              .toString(),
      radioCoberturaKm:
          ((json['radioCoberturaKm'] ?? json['RadioCoberturaKm'] ?? 0) as num)
              .toInt(),
      latitudActual: ((json['latitudActual'] ?? json['LatitudActual']) as num?)
          ?.toDouble(),
      longitudActual:
          ((json['longitudActual'] ?? json['LongitudActual']) as num?)
              ?.toDouble(),
      ultimaUbicacionUtc: rawUbicacionUtc != null
          ? DateTime.tryParse(rawUbicacionUtc.toString())
          : null,
      actividades: rawActividades
          .map((e) => ActividadHabilitada.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Rangos del slider de radio GPS gobernados 100 % desde ParametrosSistema (Cero Hardcode).
class ParametrosRadio {
  final int minKm;
  final int defaultKm;
  final int maxKm;

  const ParametrosRadio({
    required this.minKm,
    required this.defaultKm,
    required this.maxKm,
  });

  factory ParametrosRadio.fromParametrosList(List<dynamic> items) {
    final mapa = <String, String>{};
    for (final raw in items) {
      if (raw is Map<String, dynamic>) {
        final clave = (raw['clave'] ?? raw['Clave'] ?? '')
            .toString()
            .trim()
            .toUpperCase();
        final valor = (raw['valor'] ?? raw['Valor'] ?? '').toString().trim();
        if (clave.isNotEmpty) mapa[clave] = valor;
      }
    }

    int parseObligatorio(String clave) {
      final raw = mapa[clave];
      final valor = raw != null ? int.tryParse(raw) : null;
      if (valor == null) {
        throw Exception(
          'Parámetro del sistema faltante o inválido en BD: $clave',
        );
      }
      return valor;
    }

    return ParametrosRadio(
      minKm: parseObligatorio('RADIO_COBERTURA_MIN_KM'),
      defaultKm: parseObligatorio('RADIO_COBERTURA_DEFAULT_KM'),
      maxKm: parseObligatorio('RADIO_COBERTURA_MAX_KM'),
    );
  }
}

/// Oferta de Cita filtrada por ciudad, actividades, movilidad y radio GPS (sin dirección exacta ni Ley 1581).
class CitaDisponible {
  final int citaId;
  final int actividadId;
  final String actividadNombre;
  final bool requiereEquipo;
  final String ciudadNombre;
  final DateTime fechaProgramadaUtc;
  final double distanciaKm;
  final int precioTotal;
  final String moneda;
  final bool esRecurrente;

  const CitaDisponible({
    required this.citaId,
    required this.actividadId,
    required this.actividadNombre,
    required this.requiereEquipo,
    required this.ciudadNombre,
    required this.fechaProgramadaUtc,
    required this.distanciaKm,
    required this.precioTotal,
    required this.moneda,
    required this.esRecurrente,
  });

  factory CitaDisponible.fromJson(Map<String, dynamic> json) {
    final fechaRaw =
        (json['fechaProgramadaUtc'] ?? json['FechaProgramadaUtc'] ?? '')
            .toString();
    return CitaDisponible(
      citaId: ((json['citaId'] ?? json['CitaId'] ?? 0) as num).toInt(),
      actividadId: ((json['actividadId'] ?? json['ActividadId'] ?? 0) as num)
          .toInt(),
      actividadNombre:
          (json['actividadNombre'] ?? json['ActividadNombre'] ?? '').toString(),
      requiereEquipo: json['requiereEquipo'] ?? json['RequiereEquipo'] ?? false,
      ciudadNombre: (json['ciudadNombre'] ?? json['CiudadNombre'] ?? '')
          .toString(),
      fechaProgramadaUtc: DateTime.tryParse(fechaRaw) ?? DateTime.now().toUtc(),
      distanciaKm: ((json['distanciaKm'] ?? json['DistanciaKm'] ?? 0) as num)
          .toDouble(),
      precioTotal: ((json['precioTotal'] ?? json['PrecioTotal'] ?? 0) as num)
          .toInt(),
      moneda: (json['moneda'] ?? json['Moneda'] ?? 'COP').toString(),
      esRecurrente: json['esRecurrente'] ?? json['EsRecurrente'] ?? false,
    );
  }
}

/// Resumen operativo completo de una Cita asignada al operador con trazabilidad UTC de llegada y cierre.
class CitaOperador {
  final int citaId;
  final int estadoId;
  final String estado;
  final int actividadId;
  final String actividadNombre;
  final String ciudadNombre;
  final DateTime fechaSolicitudUtc;
  final DateTime fechaProgramadaUtc;
  final String direccionServicio;
  final double latitudServicio;
  final double longitudServicio;
  final int precioTotal;
  final String desgloseJson;
  final String? medioPagoNombre;
  final String? clienteNombre;
  final String? clienteTelefono;
  final DateTime? fechaLlegadaOperadorUtc;
  final DateTime? fechaLimiteConfirmacionUtc;
  final DateTime? fechaConfirmacionClienteUtc;
  final DateTime? fechaFinalizacionUtc;
  final bool tieneDiscrepanciaHorario;
  final String? motivoCancelacion;
  final int montoPenalizacion;
  final int montoReembolso;
  final bool yaCalificadaPorUsuario;

  const CitaOperador({
    required this.citaId,
    required this.estadoId,
    required this.estado,
    required this.actividadId,
    required this.actividadNombre,
    required this.ciudadNombre,
    required this.fechaSolicitudUtc,
    required this.fechaProgramadaUtc,
    required this.direccionServicio,
    required this.latitudServicio,
    required this.longitudServicio,
    required this.precioTotal,
    required this.desgloseJson,
    this.medioPagoNombre,
    this.clienteNombre,
    this.clienteTelefono,
    this.fechaLlegadaOperadorUtc,
    this.fechaLimiteConfirmacionUtc,
    this.fechaConfirmacionClienteUtc,
    this.fechaFinalizacionUtc,
    this.tieneDiscrepanciaHorario = false,
    this.motivoCancelacion,
    this.montoPenalizacion = 0,
    this.montoReembolso = 0,
    this.yaCalificadaPorUsuario = false,
  });

  /// Indica si el operador mantiene acceso autorizado a requisitos Ley 1581.
  bool get estaActiva =>
      estado == 'Asignada' ||
      estado == 'EnCamino' ||
      estado == 'EnSitio' ||
      estado == 'EnCurso';

  factory CitaOperador.fromJson(Map<String, dynamic> json) {
    DateTime? parseOpcional(String camel, String pascal) {
      final raw = json[camel] ?? json[pascal];
      return raw != null ? DateTime.tryParse(raw.toString()) : null;
    }

    final solicitudRaw =
        (json['fechaSolicitudUtc'] ?? json['FechaSolicitudUtc'] ?? '')
            .toString();
    final programadaRaw =
        (json['fechaProgramadaUtc'] ?? json['FechaProgramadaUtc'] ?? '')
            .toString();

    return CitaOperador(
      citaId: ((json['citaId'] ?? json['CitaId'] ?? 0) as num).toInt(),
      estadoId: ((json['estadoId'] ?? json['EstadoId'] ?? 0) as num).toInt(),
      estado: (json['estado'] ?? json['Estado'] ?? '').toString(),
      actividadId: ((json['actividadId'] ?? json['ActividadId'] ?? 0) as num)
          .toInt(),
      actividadNombre:
          (json['actividadNombre'] ?? json['ActividadNombre'] ?? '').toString(),
      ciudadNombre: (json['ciudadNombre'] ?? json['CiudadNombre'] ?? '')
          .toString(),
      fechaSolicitudUtc:
          DateTime.tryParse(solicitudRaw) ?? DateTime.now().toUtc(),
      fechaProgramadaUtc:
          DateTime.tryParse(programadaRaw) ?? DateTime.now().toUtc(),
      direccionServicio:
          (json['direccionServicio'] ?? json['DireccionServicio'] ?? '')
              .toString(),
      latitudServicio:
          ((json['latitudServicio'] ?? json['LatitudServicio'] ?? 0) as num)
              .toDouble(),
      longitudServicio:
          ((json['longitudServicio'] ?? json['LongitudServicio'] ?? 0) as num)
              .toDouble(),
      precioTotal: ((json['precioTotal'] ?? json['PrecioTotal'] ?? 0) as num)
          .toInt(),
      desgloseJson: (json['desgloseJson'] ?? json['DesgloseJson'] ?? '{}')
          .toString(),
      medioPagoNombre: (json['medioPagoNombre'] ?? json['MedioPagoNombre'])
          ?.toString(),
      clienteNombre: (json['clienteNombre'] ?? json['ClienteNombre'])
          ?.toString(),
      clienteTelefono: (json['clienteTelefono'] ?? json['ClienteTelefono'])
          ?.toString(),
      fechaLlegadaOperadorUtc: parseOpcional(
        'fechaLlegadaOperadorUtc',
        'FechaLlegadaOperadorUtc',
      ),
      fechaLimiteConfirmacionUtc: parseOpcional(
        'fechaLimiteConfirmacionUtc',
        'FechaLimiteConfirmacionUtc',
      ),
      fechaConfirmacionClienteUtc: parseOpcional(
        'fechaConfirmacionClienteUtc',
        'FechaConfirmacionClienteUtc',
      ),
      fechaFinalizacionUtc: parseOpcional(
        'fechaFinalizacionUtc',
        'FechaFinalizacionUtc',
      ),
      tieneDiscrepanciaHorario:
          json['tieneDiscrepanciaHorario'] ??
          json['TieneDiscrepanciaHorario'] ??
          false,
      motivoCancelacion:
          (json['motivoCancelacion'] ?? json['MotivoCancelacion'])?.toString(),
      montoPenalizacion:
          ((json['montoPenalizacion'] ?? json['MontoPenalizacion'] ?? 0) as num)
              .toInt(),
      montoReembolso:
          ((json['montoReembolso'] ?? json['MontoReembolso'] ?? 0) as num)
              .toInt(),
      yaCalificadaPorUsuario:
          json['yaCalificadaPorUsuario'] ??
          json['YaCalificadaPorUsuario'] ??
          false,
    );
  }
}

/// Respuesta de formulario diligenciada previamente (acceso aislado Ley 1581).
class RespuestaCampoCita {
  final int campoActividadId;
  final String clave;
  final String etiqueta;
  final String tipoDato;
  final String valor;
  final bool esDatoSensible;

  const RespuestaCampoCita({
    required this.campoActividadId,
    required this.clave,
    required this.etiqueta,
    required this.tipoDato,
    required this.valor,
    required this.esDatoSensible,
  });

  factory RespuestaCampoCita.fromJson(Map<String, dynamic> json) {
    return RespuestaCampoCita(
      campoActividadId:
          ((json['campoActividadId'] ?? json['CampoActividadId'] ?? 0) as num)
              .toInt(),
      clave: (json['clave'] ?? json['Clave'] ?? '').toString(),
      etiqueta: (json['etiqueta'] ?? json['Etiqueta'] ?? '').toString(),
      tipoDato: (json['tipoDato'] ?? json['TipoDato'] ?? 'TEXTO').toString(),
      valor: (json['valor'] ?? json['Valor'] ?? '').toString(),
      esDatoSensible: json['esDatoSensible'] ?? json['EsDatoSensible'] ?? false,
    );
  }
}

/// Campo dinámico configurable de la etapa Cierre gobernado desde PostgreSQL (OCP).
class CampoCierreActividad {
  final int id;
  final int actividadId;
  final String clave;
  final String etiqueta;
  final String tipoDato;
  final String? opcionesJson;
  final bool requerido;
  final bool esDatoSensible;
  final int orden;

  const CampoCierreActividad({
    required this.id,
    required this.actividadId,
    required this.clave,
    required this.etiqueta,
    required this.tipoDato,
    this.opcionesJson,
    required this.requerido,
    required this.esDatoSensible,
    required this.orden,
  });

  List<String> get opciones {
    if (opcionesJson == null || opcionesJson!.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(opcionesJson!);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  factory CampoCierreActividad.fromJson(Map<String, dynamic> json) {
    return CampoCierreActividad(
      id: ((json['id'] ?? json['Id'] ?? 0) as num).toInt(),
      actividadId: ((json['actividadId'] ?? json['ActividadId'] ?? 0) as num)
          .toInt(),
      clave: (json['clave'] ?? json['Clave'] ?? '').toString(),
      etiqueta: (json['etiqueta'] ?? json['Etiqueta'] ?? '').toString(),
      tipoDato: (json['tipoDato'] ?? json['TipoDato'] ?? 'TEXTO')
          .toString()
          .toUpperCase(),
      opcionesJson: (json['opcionesJson'] ?? json['OpcionesJson'])?.toString(),
      requerido: json['requerido'] ?? json['Requerido'] ?? false,
      esDatoSensible: json['esDatoSensible'] ?? json['EsDatoSensible'] ?? false,
      orden: ((json['orden'] ?? json['Orden'] ?? 0) as num).toInt(),
    );
  }
}

/// Respuesta enviada por el prestador para un campo dinámico de cierre.
class RespuestaCampoInput {
  final int campoActividadId;
  final String valor;

  const RespuestaCampoInput({
    required this.campoActividadId,
    required this.valor,
  });

  Map<String, dynamic> toJson() => {
    'campoActividadId': campoActividadId,
    'valor': valor,
  };
}

/// Asiento contable inmutable del ledger de cartera del prestador.
class MovimientoCartera {
  final int id;
  final int? citaId;
  final String tipoMovimiento;
  final int montoBruto;
  final int porcentajeComisionAplicado;
  final int comisionPlataforma;
  final int montoNeto;
  final String moneda;
  final String referenciaIdempotencia;
  final String descripcion;
  final DateTime fechaRegistroUtc;

  const MovimientoCartera({
    required this.id,
    this.citaId,
    required this.tipoMovimiento,
    required this.montoBruto,
    required this.porcentajeComisionAplicado,
    required this.comisionPlataforma,
    required this.montoNeto,
    required this.moneda,
    required this.referenciaIdempotencia,
    required this.descripcion,
    required this.fechaRegistroUtc,
  });

  factory MovimientoCartera.fromJson(Map<String, dynamic> json) {
    final fechaRaw =
        (json['fechaRegistroUtc'] ?? json['FechaRegistroUtc'] ?? '').toString();
    return MovimientoCartera(
      id: ((json['id'] ?? json['Id'] ?? 0) as num).toInt(),
      citaId: ((json['citaId'] ?? json['CitaId']) as num?)?.toInt(),
      tipoMovimiento: (json['tipoMovimiento'] ?? json['TipoMovimiento'] ?? '')
          .toString(),
      montoBruto: ((json['montoBruto'] ?? json['MontoBruto'] ?? 0) as num)
          .toInt(),
      porcentajeComisionAplicado:
          ((json['porcentajeComisionAplicado'] ??
                      json['PorcentajeComisionAplicado'] ??
                      0)
                  as num)
              .toInt(),
      comisionPlataforma:
          ((json['comisionPlataforma'] ?? json['ComisionPlataforma'] ?? 0)
                  as num)
              .toInt(),
      montoNeto: ((json['montoNeto'] ?? json['MontoNeto'] ?? 0) as num).toInt(),
      moneda: (json['moneda'] ?? json['Moneda'] ?? 'COP').toString(),
      referenciaIdempotencia:
          (json['referenciaIdempotencia'] ??
                  json['ReferenciaIdempotencia'] ??
                  '')
              .toString(),
      descripcion: (json['descripcion'] ?? json['Descripcion'] ?? '')
          .toString(),
      fechaRegistroUtc: DateTime.tryParse(fechaRaw) ?? DateTime.now().toUtc(),
    );
  }
}

/// Resumen financiero de la cartera digital del operador derivado del ledger ACID.
///
/// Contexto: App Prestador - Pestaña Mi cartera.
/// Reglas UI/Negocio: Muestra saldo, comisiones e historial calculados 100 % en el servidor.
class CarteraOperador {
  final int operadorId;
  final String moneda;
  final int saldoDisponible;
  final int totalGanadoHistorico;
  final int totalComisionesPlataforma;
  final int cantidadServiciosLiquidados;
  final String? medioPagoNombre;
  final String numeroCuentaPago;
  final List<MovimientoCartera> movimientos;

  const CarteraOperador({
    required this.operadorId,
    required this.moneda,
    required this.saldoDisponible,
    required this.totalGanadoHistorico,
    required this.totalComisionesPlataforma,
    required this.cantidadServiciosLiquidados,
    this.medioPagoNombre,
    required this.numeroCuentaPago,
    required this.movimientos,
  });

  factory CarteraOperador.fromJson(Map<String, dynamic> json) {
    final rawMovs = (json['movimientos'] ?? json['Movimientos'] ?? []) as List;
    return CarteraOperador(
      operadorId: ((json['operadorId'] ?? json['OperadorId'] ?? 0) as num)
          .toInt(),
      moneda: (json['moneda'] ?? json['Moneda'] ?? 'COP').toString(),
      saldoDisponible:
          ((json['saldoDisponible'] ?? json['SaldoDisponible'] ?? 0) as num)
              .toInt(),
      totalGanadoHistorico:
          ((json['totalGanadoHistorico'] ?? json['TotalGanadoHistorico'] ?? 0)
                  as num)
              .toInt(),
      totalComisionesPlataforma:
          ((json['totalComisionesPlataforma'] ??
                      json['TotalComisionesPlataforma'] ??
                      0)
                  as num)
              .toInt(),
      cantidadServiciosLiquidados:
          ((json['cantidadServiciosLiquidados'] ??
                      json['CantidadServiciosLiquidados'] ??
                      0)
                  as num)
              .toInt(),
      medioPagoNombre: (json['medioPagoNombre'] ?? json['MedioPagoNombre'])
          ?.toString(),
      numeroCuentaPago:
          (json['numeroCuentaPago'] ?? json['NumeroCuentaPago'] ?? '')
              .toString(),
      movimientos: rawMovs
          .map((e) => MovimientoCartera.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Provider del repositorio operativo del prestador.
final citasOperadorRepositoryProvider = Provider<CitasOperadorRepository>((
  ref,
) {
  return CitasOperadorRepository(ref.read(dioProvider));
});

/// Repositorio HTTP para la operación diaria del prestador contra el Backend .NET 10.
///
/// Contexto: App Prestador - Perfil KYC, disponibilidad GPS, matching, llegada UTC, cierre dinámico y calificación.
/// Reglas UI/Negocio: Delega filtros geográficos, tiempos UTC, validación de formularios y bloqueo atómico al servidor.
class CitasOperadorRepository {
  final Dio _dio;

  CitasOperadorRepository(this._dio);

  /// GET /api/Usuarios/operador/perfil
  Future<PerfilOperador> getPerfilOperador() async {
    try {
      final response = await _dio.get('/Usuarios/operador/perfil');
      return PerfilOperador.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudo cargar tu perfil operativo'),
      );
    }
  }

  /// GET /api/Catalogos/parametros-publicos (extrae rango de radio GPS desde BD)
  Future<ParametrosRadio> getParametrosRadio() async {
    try {
      final response = await _dio.get('/Catalogos/parametros-publicos');
      return ParametrosRadio.fromParametrosList(response.data as List);
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudieron cargar los parámetros de cobertura'),
      );
    }
  }

  /// PUT /api/Usuarios/operador/estado
  Future<Map<String, dynamic>> actualizarEstadoOperador({
    required bool disponible,
    double? latitud,
    double? longitud,
    int? radioCoberturaKm,
  }) async {
    try {
      final response = await _dio.put(
        '/Usuarios/operador/estado',
        data: {
          'disponible': disponible,
          'latitud': ?latitud,
          'longitud': ?longitud,
          'radioCoberturaKm': ?radioCoberturaKm,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudo actualizar tu disponibilidad'),
      );
    }
  }

  /// GET /api/Citas/disponibles
  Future<List<CitaDisponible>> getCitasDisponibles() async {
    try {
      final response = await _dio.get('/Citas/disponibles');
      return (response.data as List)
          .map((e) => CitaDisponible.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudieron consultar las ofertas disponibles'),
      );
    }
  }

  /// GET /api/Citas/mis-citas
  Future<List<CitaOperador>> getMisCitas() async {
    try {
      final response = await _dio.get('/Citas/mis-citas');
      return (response.data as List)
          .map((e) => CitaOperador.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'No se pudieron cargar tus servicios'));
    }
  }

  /// GET /api/Citas/{id}
  Future<CitaOperador> getDetalleCita(int citaId) async {
    try {
      final response = await _dio.get('/Citas/$citaId');
      return CitaOperador.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudo obtener el detalle del servicio'),
      );
    }
  }

  /// GET /api/Citas/{id}/respuestas (acceso aislado Ley 1581 solo si la cita está activa)
  Future<List<RespuestaCampoCita>> getRespuestasCita(int citaId) async {
    try {
      final response = await _dio.get('/Citas/$citaId/respuestas');
      return (response.data as List)
          .map((e) => RespuestaCampoCita.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        return const [];
      }
      throw Exception(
        _extraerError(e, 'No se pudieron cargar los requisitos del servicio'),
      );
    }
  }

  /// GET /api/Catalogos/actividades/{actividadId}/campos?etapa=Cierre
  Future<List<CampoCierreActividad>> getCamposCierreActividad(
    int actividadId,
  ) async {
    try {
      final response = await _dio.get(
        '/Catalogos/actividades/$actividadId/campos',
        queryParameters: {'etapa': 'Cierre'},
      );
      return (response.data as List)
          .map((e) => CampoCierreActividad.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudo cargar el formulario de cierre'),
      );
    }
  }

  /// PUT /api/Citas/{id}/asignar (bloqueo atómico en servidor)
  Future<String> aceptarCita(int citaId) async {
    try {
      final response = await _dio.put('/Citas/$citaId/asignar');
      final data = response.data as Map<String, dynamic>;
      return (data['mensaje'] ?? data['Mensaje'] ?? 'Servicio asignado')
          .toString();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'No se pudo aceptar este servicio'));
    }
  }

  /// PUT /api/Citas/{id}/en-camino
  Future<String> marcarEnCamino(int citaId) async {
    try {
      final response = await _dio.put('/Citas/$citaId/en-camino');
      final data = response.data as Map<String, dynamic>;
      return (data['mensaje'] ?? data['Mensaje'] ?? 'Estado actualizado')
          .toString();
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'No se pudo marcar el inicio de desplazamiento'),
      );
    }
  }

  /// PUT /api/Citas/{id}/llegada (abre ventana UTC de confirmación del cliente)
  Future<String> reportarLlegada(int citaId) async {
    try {
      final response = await _dio.put('/Citas/$citaId/llegada');
      final data = response.data as Map<String, dynamic>;
      return (data['mensaje'] ?? data['Mensaje'] ?? 'Llegada reportada')
          .toString();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'No se pudo reportar tu llegada'));
    }
  }

  /// PUT /api/Citas/{id}/finalizar (con respuestas dinámicas de cierre si aplican)
  Future<String> finalizarCita(
    int citaId, {
    List<RespuestaCampoInput>? respuestasCampos,
  }) async {
    try {
      final response = await _dio.put(
        '/Citas/$citaId/finalizar',
        data: {
          if (respuestasCampos != null && respuestasCampos.isNotEmpty)
            'respuestasCampos': respuestasCampos
                .map((r) => r.toJson())
                .toList(),
        },
      );
      final data = response.data as Map<String, dynamic>;
      return (data['mensaje'] ?? data['Mensaje'] ?? 'Servicio finalizado')
          .toString();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'No se pudo finalizar el servicio'));
    }
  }

  /// POST /api/Citas/{id}/calificar (calificación bidireccional al cliente)
  Future<String> calificarCita({
    required int citaId,
    required int puntaje,
    String? comentario,
  }) async {
    try {
      final comentarioLimpio = comentario?.trim();
      final response = await _dio.post(
        '/Citas/$citaId/calificar',
        data: {
          'puntaje': puntaje,
          if (comentarioLimpio != null && comentarioLimpio.isNotEmpty)
            'comentario': comentarioLimpio,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return (data['mensaje'] ?? data['Mensaje'] ?? 'Calificación registrada')
          .toString();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'No se pudo registrar la calificación'));
    }
  }

  /// GET /api/Pagos/cartera (saldo disponible e historial inmutable del ledger ACID).
  Future<CarteraOperador> getMiCartera() async {
    try {
      final response = await _dio.get('/Pagos/cartera');
      return CarteraOperador.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'No se pudo consultar tu cartera'));
    }
  }

  String _extraerError(DioException e, String fallback) {
    if (e.response?.data is Map) {
      return (e.response?.data['mensaje'] ??
              e.response?.data['Mensaje'] ??
              fallback)
          .toString();
    }
    return fallback;
  }
}
