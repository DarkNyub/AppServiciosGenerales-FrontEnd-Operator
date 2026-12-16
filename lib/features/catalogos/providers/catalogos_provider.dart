import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalogos_repository.dart';

/// Agrupa los catálogos activos requeridos para el registro de un operador.
///
/// Contexto: App Prestador - Formulario de registro.
/// Reglas UI/Negocio: Incluye Actividades (M:N) y Ciudades activas (Bogotá D.C. en MVP).
class CatalogosRegistroOperador {
  final List<MedioTransporte> mediosTransporte;
  final List<Actividad> actividades;
  final List<MedioPago> mediosPago;
  final List<Ciudad> ciudades;

  const CatalogosRegistroOperador({
    required this.mediosTransporte,
    required this.actividades,
    required this.mediosPago,
    required this.ciudades,
  });
}

/// Carga en paralelo transporte, actividades, medios de pago y ciudades desde el Backend.
final catalogosRegistroOperadorProvider =
    FutureProvider.autoDispose<CatalogosRegistroOperador>((ref) async {
      final repository = ref.read(catalogosRepositoryProvider);

      final (mediosTransporte, actividades, mediosPago, ciudades) = await (
        repository.getMediosTransporte(),
        repository.getActividades(),
        repository.getMediosPago(),
        repository.getCiudades(),
      ).wait;

      return CatalogosRegistroOperador(
        mediosTransporte: mediosTransporte,
        actividades: actividades,
        mediosPago: mediosPago,
        ciudades: ciudades,
      );
    });
