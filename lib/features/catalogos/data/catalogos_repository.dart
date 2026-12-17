import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';

/// Modelo de medio de transporte activo devuelto por el Backend con su ícono en BD.
class MedioTransporte {
  final int id;
  final String nombre;
  final String? imagenUrl;
  final bool activo;

  const MedioTransporte({
    required this.id,
    required this.nombre,
    this.imagenUrl,
    this.activo = true,
  });

  factory MedioTransporte.fromJson(Map<String, dynamic> json) {
    return MedioTransporte(
      id: json['id'] ?? json['Id'],
      nombre: json['nombre'] ?? json['Nombre'] ?? '',
      imagenUrl: json['imagenUrl'] ?? json['ImagenUrl'],
      activo: json['activo'] ?? json['Activo'] ?? true,
    );
  }
}

/// Modelo de actividad de servicio disponible para vinculación M:N del operador.
///
/// Contexto: App Prestador - Selección de actividades en registro y perfil.
/// Reglas UI/Negocio: Reemplaza TipoOperador para cumplir soporte multi-vertical OCP.
class Actividad {
  final int id;
  final int categoriaId;
  final String nombre;
  final int precioBase;
  final bool requiereEquipo;
  final String? imagenUrl;

  const Actividad({
    required this.id,
    required this.categoriaId,
    required this.nombre,
    required this.precioBase,
    required this.requiereEquipo,
    this.imagenUrl,
  });

  factory Actividad.fromJson(Map<String, dynamic> json) {
    return Actividad(
      id: json['id'] ?? json['Id'],
      categoriaId: json['categoriaId'] ?? json['CategoriaId'] ?? 0,
      nombre: json['nombre'] ?? json['Nombre'] ?? '',
      precioBase: ((json['precioBase'] ?? json['PrecioBase'] ?? 0) as num)
          .toInt(),
      requiereEquipo: json['requiereEquipo'] ?? json['RequiereEquipo'] ?? false,
      imagenUrl: json['imagenUrl'] ?? json['ImagenUrl'],
    );
  }
}

/// Modelo de medio de pago activo para dispersión de ganancias al prestador.
class MedioPago {
  final int id;
  final String nombre;
  final String codigo;
  final bool esPorApi;
  final String tipoIntegracion;
  final bool aceptaMultiplesMonedas;
  final String monedaPorDefecto;
  final String? imagenUrl;

  const MedioPago({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.esPorApi,
    required this.tipoIntegracion,
    required this.aceptaMultiplesMonedas,
    required this.monedaPorDefecto,
    this.imagenUrl,
  });

  factory MedioPago.fromJson(Map<String, dynamic> json) {
    return MedioPago(
      id: json['id'] ?? json['Id'],
      nombre: json['nombre'] ?? json['Nombre'] ?? '',
      codigo: json['codigo'] ?? json['Codigo'] ?? '',
      esPorApi: json['esPorApi'] ?? json['EsPorApi'] ?? false,
      tipoIntegracion: json['tipoIntegracion'] ?? json['TipoIntegracion'] ?? '',
      aceptaMultiplesMonedas:
          json['aceptaMultiplesMonedas'] ??
          json['AceptaMultiplesMonedas'] ??
          false,
      monedaPorDefecto:
          json['monedaPorDefecto'] ?? json['MonedaPorDefecto'] ?? 'COP',
      imagenUrl: json['imagenUrl'] ?? json['ImagenUrl'],
    );
  }
}

/// Modelo de ciudad con cobertura activa donde puede operar el prestador.
class Ciudad {
  final int id;
  final String nombre;
  final String codigoDane;
  final String departamentoNombre;
  final String paisNombre;
  final String moneda;

  const Ciudad({
    required this.id,
    required this.nombre,
    required this.codigoDane,
    required this.departamentoNombre,
    required this.paisNombre,
    required this.moneda,
  });

  factory Ciudad.fromJson(Map<String, dynamic> json) {
    return Ciudad(
      id: json['id'] ?? json['Id'],
      nombre: json['nombre'] ?? json['Nombre'] ?? '',
      codigoDane: json['codigoDane'] ?? json['CodigoDane'] ?? '',
      departamentoNombre:
          json['departamentoNombre'] ?? json['DepartamentoNombre'] ?? '',
      paisNombre: json['paisNombre'] ?? json['PaisNombre'] ?? '',
      moneda: json['moneda'] ?? json['Moneda'] ?? 'COP',
    );
  }
}

/// Provider del repositorio de catálogos para App Prestador.
final catalogosRepositoryProvider = Provider<CatalogosRepository>((ref) {
  return CatalogosRepository(ref.read(dioProvider));
});

/// Consume los catálogos dinámicos activos del Backend para el registro del prestador.
///
/// Contexto: App Prestador - Carga inicial de registro.
/// Reglas UI/Negocio: Solo muestra elementos activos gobernados desde PostgreSQL (Cero Hardcode).
class CatalogosRepository {
  final Dio _dio;

  CatalogosRepository(this._dio);

  /// GET /api/Catalogos/medios-transporte
  Future<List<MedioTransporte>> getMediosTransporte() async {
    try {
      final response = await _dio.get('/Catalogos/medios-transporte');
      return (response.data as List)
          .map((e) => MedioTransporte.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'Error al cargar medios de transporte'));
    }
  }

  /// GET /api/Catalogos/actividades
  Future<List<Actividad>> getActividades() async {
    try {
      final response = await _dio.get('/Catalogos/actividades');
      return (response.data as List)
          .map((e) => Actividad.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        _extraerError(e, 'Error al cargar actividades disponibles'),
      );
    }
  }

  /// GET /api/Catalogos/medios-pago
  Future<List<MedioPago>> getMediosPago() async {
    try {
      final response = await _dio.get('/Catalogos/medios-pago');
      return (response.data as List)
          .map((e) => MedioPago.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'Error al cargar medios de pago'));
    }
  }

  /// GET /api/Catalogos/ciudades
  Future<List<Ciudad>> getCiudades() async {
    try {
      final response = await _dio.get('/Catalogos/ciudades');
      return (response.data as List)
          .map((e) => Ciudad.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'Error al cargar ciudades activas'));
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