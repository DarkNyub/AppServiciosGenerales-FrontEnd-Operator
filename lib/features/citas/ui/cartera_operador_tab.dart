import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/currency_formatter.dart';
import '../data/citas_operador_repository.dart';

/// Pestaña de cartera digital del prestador conectada al ledger ACID del Backend.
///
/// Contexto: App Prestador - Consulta de saldo acumulado y desglose de abonos por servicio.
/// Reglas UI/Negocio: Nunca calcula saldos ni comisiones localmente; muestra los asientos oficiales del servidor.
class CarteraOperadorTab extends ConsumerStatefulWidget {
  const CarteraOperadorTab({super.key});

  @override
  ConsumerState<CarteraOperadorTab> createState() => _CarteraOperadorTabState();
}

class _CarteraOperadorTabState extends ConsumerState<CarteraOperadorTab> {
  bool _cargando = true;
  String? _error;
  CarteraOperador? _cartera;

  @override
  void initState() {
    super.initState();
    Future.microtask(_cargarCartera);
  }

  Future<void> _cargarCartera() async {
    if (!mounted) return;
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final data = await ref
          .read(citasOperadorRepositoryProvider)
          .getMiCartera();
      if (!mounted) return;
      setState(() {
        _cartera = data;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _cargando = false;
      });
    }
  }

  String _formatearFechaLocal(DateTime utc) {
    final local = utc.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} • $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando && _cartera == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _cartera == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _cargarCartera,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final cartera = _cartera!;

    return RefreshIndicator(
      onRefresh: _cargarCartera,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          // 1. TARJETA PRINCIPAL DE SALDO DISPONIBLE
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade800, Colors.blue.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saldo disponible (${cartera.moneda})',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(cartera.saldoDisponible),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _metricaResumen(
                        'Servicios liquidados',
                        '${cartera.cantidadServiciosLiquidados}',
                      ),
                    ),
                    Expanded(
                      child: _metricaResumen(
                        'Ganado histórico',
                        CurrencyFormatter.format(cartera.totalGanadoHistorico),
                      ),
                    ),
                  ],
                ),
                if (cartera.numeroCuentaPago.isNotEmpty) ...[
                  const Divider(color: Colors.white24, height: 22),
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white70,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cuenta de dispersión: ${cartera.medioPagoNombre ?? 'Medio registrado'} • ${cartera.numeroCuentaPago}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. HISTORIAL DE MOVIMIENTOS DEL LEDGER
          const Text(
            'Movimientos recientes',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (cartera.movimientos.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 42,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Aún no tienes movimientos registrados.\nTus abonos netos aparecerán aquí al finalizar cada servicio.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...cartera.movimientos.map(_buildItemMovimiento),
        ],
      ),
    );
  }

  Widget _metricaResumen(String etiqueta, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(color: Colors.white70, fontSize: 11.5),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildItemMovimiento(MovimientoCartera mov) {
    final esPositivo = mov.montoNeto >= 0;
    final colorMonto = esPositivo ? Colors.green[800] : Colors.red[700];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: (esPositivo ? Colors.green : Colors.red)
                .withValues(alpha: 0.12),
            child: Icon(
              esPositivo
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              size: 18,
              color: colorMonto,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mov.descripcion,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Bruto: ${CurrencyFormatter.format(mov.montoBruto)} • Comisión (${mov.porcentajeComisionAplicado}%): ${CurrencyFormatter.format(mov.comisionPlataforma)}',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatearFechaLocal(mov.fechaRegistroUtc),
                  style: TextStyle(fontSize: 11.5, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${esPositivo ? '+' : ''}${CurrencyFormatter.format(mov.montoNeto)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.5,
              color: colorMonto,
            ),
          ),
        ],
      ),
    );
  }
}
