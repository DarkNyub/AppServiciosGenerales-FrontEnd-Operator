import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';

// --- MODELOS REALES DEL BACKEND ---

class MedioTransporte {
  final int id;
  final String nombre;
  final bool activo;

  const MedioTransporte({
    required this.id,
    required this.nombre,
    this.activo = true,
  });

  factory MedioTransporte.fromJson(Map<String, dynamic> json) {
    return MedioTransporte(
      id: json['id'] ?? json['Id'],
      nombre: json['nombre'] ?? json['Nombre'] ?? '',
      activo: json['activo'] ?? json['Activo'] ?? true,
    );
  }
}

class TipoOperador {
  final int id;
  final String nombre;
  final bool activo;

  const TipoOperador({
    required this.id,
    required this.nombre,
    this.activo = true,
  });

  factory TipoOperador.fromJson(Map<String, dynamic> json) {
    return TipoOperador(
      id: json['id'] ?? json['Id'],
      nombre: json['nombre'] ?? json['Nombre'] ?? '',
      activo: json['activo'] ?? json['Activo'] ?? true,
    );
  }
}

class MedioPago {
  final int id;
  final String nombre;
  final String codigo;
  final bool esPorApi;
  final String tipoIntegracion;
  final bool aceptaMultiplesMonedas;
  final String monedaPorDefecto;

  const MedioPago({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.esPorApi,
    required this.tipoIntegracion,
    required this.aceptaMultiplesMonedas,
    required this.monedaPorDefecto,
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
    );
  }
}

// --- REPOSITORIO ---

final catalogosRepositoryProvider = Provider<CatalogosRepository>((ref) {
  return CatalogosRepository(ref.read(dioProvider));
});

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

  /// GET /api/Catalogos/tipos-operador
  Future<List<TipoOperador>> getTiposOperador() async {
    try {
      final response = await _dio.get('/Catalogos/tipos-operador');
      return (response.data as List)
          .map((e) => TipoOperador.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extraerError(e, 'Error al cargar tipos de operador'));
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
