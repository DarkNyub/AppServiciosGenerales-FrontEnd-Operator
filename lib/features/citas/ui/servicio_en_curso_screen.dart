import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_back_button.dart';
import '../providers/citas_operador_provider.dart';

/// Pantalla operativa de detalle y ejecución de un servicio asignado al operador.
///
/// Contexto: App Prestador - Ejecución de Cita (Asignada -> EnCamino -> Finalizada).
/// Reglas UI/Negocio: Muestra dirección y respuestas Ley 1581 solo para citas asignadas activas y valida transiciones en servidor.
class ServicioEnCursoScreen extends ConsumerWidget {
  final int citaId;

  const ServicioEnCursoScreen({super.key, required this.citaId});

  String _formatearFechaLocal(DateTime utc) {
    final local = utc.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} • $h:$min';
  }

  Color _colorPorEstado(String estado) {
    switch (estado) {
      case 'Asignada':
        return Colors.blue;
      case 'EnCamino':
        return Colors.deepOrange;
      case 'Finalizada':
        return Colors.green;
      case 'Cancelada':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _confirmarFinalizacion(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finalizar servicio'),
        content: const Text(
          '¿Confirmas que el servicio fue completado satisfactoriamente?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, finalizar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final ok = await ref
        .read(citasOperadorProvider.notifier)
        .finalizarServicio(citaId);
    if (ok) {
      ref.invalidate(detalleCitaOperadorProvider(citaId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detalleAsync = ref.watch(detalleCitaOperadorProvider(citaId));
    final opState = ref.watch(citasOperadorProvider);

    ref.listen<CitasOperadorState>(citasOperadorProvider, (previous, next) {
      if (next.error != null && next.error != previous?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!), backgroundColor: Colors.red),
        );
      }
      if (next.mensajeExito != null &&
          next.mensajeExito != previous?.mensajeExito) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.mensajeExito!),
            backgroundColor: Colors.green[700],
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const CustomBackButton(fallbackRoute: '/home'),
        title: Text(
          'Servicio #$citaId',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.invalidate(detalleCitaOperadorProvider(citaId)),
          ),
        ],
      ),
      body: detalleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err.toString().replaceAll('Exception: ', ''),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(detalleCitaOperadorProvider(citaId)),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
        data: (data) => _buildContenido(context, ref, data, opState),
      ),
    );
  }

  Widget _buildContenido(
    BuildContext context,
    WidgetRef ref,
    DetalleCitaOperadorData data,
    CitasOperadorState opState,
  ) {
    final cita = data.cita;
    final colorEstado = _colorPorEstado(cita.estado);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. CABECERA DE ESTADO Y SERVICIO
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: colorEstado.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              cita.estado,
                              style: TextStyle(
                                color: colorEstado,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            CurrencyFormatter.format(cita.precioTotal),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        cita.actividadNombre,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _filaInfo(
                        Icons.access_time_rounded,
                        'Programado',
                        _formatearFechaLocal(cita.fechaProgramadaUtc),
                      ),
                      const SizedBox(height: 10),
                      _filaInfo(
                        Icons.location_on_outlined,
                        'Dirección (${cita.ciudadNombre})',
                        cita.direccionServicio,
                      ),
                      if (cita.medioPagoNombre != null) ...[
                        const SizedBox(height: 10),
                        _filaInfo(
                          Icons.account_balance_wallet_outlined,
                          'Medio de pago',
                          cita.medioPagoNombre!,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. DATOS DEL CLIENTE
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cliente',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _filaInfo(
                        Icons.person_outline,
                        'Nombre',
                        cita.clienteNombre ?? 'Cliente',
                      ),
                      if (cita.clienteTelefono != null &&
                          cita.clienteTelefono!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _filaInfo(
                          Icons.phone_outlined,
                          'Teléfono',
                          cita.clienteTelefono!,
                        ),
                      ],
                    ],
                  ),
                ),

                // 3. REQUISITOS Y DATOS SENSIBLES LEY 1581 (solo mientras la cita está activa)
                if (data.respuestas.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.assignment_outlined, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Detalles del servicio',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...data.respuestas.map(
                          (r) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        r.etiqueta,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.grey[700],
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (r.esDatoSensible)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          'Ley 1581',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.amber[900],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  r.valor,
                                  style: const TextStyle(fontSize: 14.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // 4. BARRA INFERIOR DE ACCIONES OPERATIVAS
        SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: opState.isProcessingCita
                ? const SizedBox(
                    height: 50,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (cita.estado == 'Asignada') ...[
                        FilledButton.icon(
                          onPressed: () async {
                            final ok = await ref
                                .read(citasOperadorProvider.notifier)
                                .marcarEnCamino(cita.citaId);
                            if (ok) {
                              ref.invalidate(
                                detalleCitaOperadorProvider(citaId),
                              );
                            }
                          },
                          icon: const Icon(Icons.directions_run_rounded),
                          label: const Text('Voy en camino'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (cita.estaActiva)
                        FilledButton.tonalIcon(
                          onPressed: () => _confirmarFinalizacion(context, ref),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Finalizar servicio'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        )
                      else
                        OutlinedButton(
                          onPressed: () => context.go('/home'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Volver al tablero'),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _filaInfo(IconData icono, String etiqueta, String valor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 19, color: Colors.black54),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
