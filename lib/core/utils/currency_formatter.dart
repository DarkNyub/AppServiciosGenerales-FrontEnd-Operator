/// Utilidad para formatear valores enteros en pesos colombianos (COP) con separador de miles.
///
/// Contexto: App Prestador - Visualización de tarifas oficiales calculadas por el Backend.
/// Reglas UI/Negocio: Solo formatea montos entregados por el servidor; nunca realiza cálculos de precios.
class CurrencyFormatter {
  /// Convierte un monto numérico a formato COP legible (ej. 75000 -> '$ 75.000').
  static String format(num valor) {
    final entero = valor.round();
    final esNegativo = entero < 0;
    final texto = entero.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < texto.length; i++) {
      final posDesdeDerecha = texto.length - i;
      buffer.write(texto[i]);
      if (posDesdeDerecha > 1 && posDesdeDerecha % 3 == 1) {
        buffer.write('.');
      }
    }

    return '${esNegativo ? '- ' : ''}\$ ${buffer.toString()}';
  }
}
