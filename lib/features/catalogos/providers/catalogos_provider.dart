import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalogos_repository.dart';

/// Agrupa los 3 catálogos necesarios para el formulario de registro del operador.
class CatalogosRegistroOperador {
  final List<MedioTransporte> mediosTransporte;
  final List<TipoOperador> tiposOperador;
  final List<MedioPago> mediosPago;

  const CatalogosRegistroOperador({
    required this.mediosTransporte,
    required this.tiposOperador,
    required this.mediosPago,
  });
}

/// Carga en paralelo las 3 listas desde el backend en Azure.
final catalogosRegistroOperadorProvider =
    FutureProvider.autoDispose<CatalogosRegistroOperador>((ref) async {
      final repository = ref.read(catalogosRepositoryProvider);

      final resultados = await Future.wait([
        repository.getMediosTransporte(),
        repository.getTiposOperador(),
        repository.getMediosPago(),
      ]);

      return CatalogosRegistroOperador(
        mediosTransporte: resultados[0] as List<MedioTransporte>,
        tiposOperador: resultados[1] as List<TipoOperador>,
        mediosPago: resultados[2] as List<MedioPago>,
      );
    });
