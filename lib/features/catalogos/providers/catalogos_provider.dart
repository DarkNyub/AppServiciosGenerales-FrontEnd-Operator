import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalogos_repository.dart';

/// Agrupa los catálogos activos requeridos para el registro de un operador.
///
/// Contexto: App Prestador - Formulario de registro.
/// Reglas UI/Negocio: Usa Actividades (M:N) en lugar de TiposOperador.
class CatalogosRegistroOperador {
  final List<MedioTransporte> mediosTransporte;
  final List<Actividad> actividades;
  final List<MedioPago> mediosPago;

  const CatalogosRegistroOperador({
    required this.mediosTransporte,
    required this.actividades,
    required this.mediosPago,
  });
}

/// Carga en paralelo transporte, actividades y medios de pago desde el Backend.
final catalogosRegistroOperadorProvider =
    FutureProvider.autoDispose<CatalogosRegistroOperador>((ref) async {
      final repository = ref.read(catalogosRepositoryProvider);

      final (mediosTransporte, actividades, mediosPago) = await (
        repository.getMediosTransporte(),
        repository.getActividades(),
        repository.getMediosPago(),
      ).wait;

      return CatalogosRegistroOperador(
        mediosTransporte: mediosTransporte,
        actividades: actividades,
        mediosPago: mediosPago,
      );
    });
