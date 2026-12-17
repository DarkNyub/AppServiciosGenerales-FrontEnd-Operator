import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_back_button.dart';
import '../data/citas_operador_repository.dart';
import '../providers/citas_operador_provider.dart';

/// Pantalla operativa de ejecución completa de un servicio asignado al operador.
///
/// Contexto: App Prestador - Flujo Asignada -> EnCamino -> EnSitio (ventana UTC) -> EnCurso (cierre dinámico) -> Finalizada (calificación).
/// Reglas UI/Negocio: Sincroniza la cuenta regresiva al UTC del servidor, valida formulario de cierre desde BD y protege Ley 1581.
class ServicioEnCursoScreen extends ConsumerStatefulWidget {
  final int citaId;

  const ServicioEnCursoScreen({super.key, required this.citaId});

  @override
  ConsumerState<ServicioEnCursoScreen> createState() =>
      _ServicioEnCursoScreenState();
}

class _ServicioEnCursoScreenState extends ConsumerState<ServicioEnCursoScreen> {
  final Map<int, TextEditingController> _textoControllers = {};
  final Map<int, String> _valoresCierre = {};
  Timer? _tickTimer;
  Timer? _syncEnSitioTimer;
  bool _reconciliacionDisparada = false;

  @override
  void initState() {
    super.initState();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _syncEnSitioTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      final actual = ref
          .read(detalleCitaOperadorProvider(widget.citaId))
          .asData
          ?.value
          .cita;
      if (actual != null && actual.estado == 'EnSitio') {
        ref.invalidate(detalleCitaOperadorProvider(widget.citaId));
      }
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _syncEnSitioTimer?.cancel();
    for (final ctrl in _textoControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerParaCampo(int campoId) {
    return _textoControllers.putIfAbsent(campoId, () {
      final ctrl = TextEditingController(text: _valoresCierre[campoId] ?? '');
      ctrl.addListener(() {
        _valoresCierre[campoId] = ctrl.text;
      });
      return ctrl;
    });
  }

  Future<void> _seleccionarFechaCampo(CampoCierreActividad campo) async {
    final ahora = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: ahora,
      firstDate: DateTime(1920),
      lastDate: ahora.add(const Duration(days: 365 * 2)),
    );
    if (elegida == null || !mounted) return;

    final iso =
        '${elegida.year.toString().padLeft(4, '0')}-${elegida.month.toString().padLeft(2, '0')}-${elegida.day.toString().padLeft(2, '0')}';
    setState(() => _valoresCierre[campo.id] = iso);
  }

  String _formatearFechaLocal(DateTime utc) {
    final local = utc.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} • $h:$min';
  }

  String _formatearCuentaRegresiva(Duration restante) {
    if (restante.isNegative) return '00:00';
    final min = restante.inMinutes.toString().padLeft(2, '0');
    final seg = (restante.inSeconds % 60).toString().padLeft(2, '0');
    return '$min:$seg';
  }

  Color _colorPorEstado(String estado) {
    switch (estado) {
      case 'Asignada':
        return Colors.blue;
      case 'EnCamino':
        return Colors.deepOrange;
      case 'EnSitio':
        return Colors.amber.shade800;
      case 'EnCurso':
        return Colors.teal;
      case 'Finalizada':
        return Colors.green;
      case 'Cancelada':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _etiquetaEstado(String estado) {
    switch (estado) {
      case 'EnCamino':
        return 'En camino';
      case 'EnSitio':
        return 'En sitio (esperando cliente)';
      case 'EnCurso':
        return 'En curso';
      default:
        return estado;
    }
  }

  List<RespuestaCampoInput>? _validarRespuestasCierre(
    List<CampoCierreActividad> campos,
  ) {
    final respuestas = <RespuestaCampoInput>[];
    for (final campo in campos) {
      var valor = (_valoresCierre[campo.id] ?? '').trim();
      if (campo.tipoDato == 'BOOLEANO' && valor.isEmpty) {
        valor = 'false';
      }

      if (campo.requerido && valor.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Completa el campo obligatorio de cierre: ${campo.etiqueta}',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return null;
      }

      if (valor.isNotEmpty) {
        respuestas.add(
          RespuestaCampoInput(campoActividadId: campo.id, valor: valor),
        );
      }
    }
    return respuestas;
  }

  Future<void> _confirmarFinalizacion(
    List<CampoCierreActividad> camposCierre,
  ) async {
    final respuestas = _validarRespuestasCierre(camposCierre);
    if (respuestas == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finalizar servicio'),
        content: const Text(
          '¿Confirmas que el servicio fue completado y deseas cerrar el reporte?',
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

    if (confirmar != true || !mounted) return;

    final ok = await ref
        .read(citasOperadorProvider.notifier)
        .finalizarServicio(widget.citaId, respuestasCampos: respuestas);
    if (ok && mounted) {
      ref.invalidate(detalleCitaOperadorProvider(widget.citaId));
    }
  }

  Future<void> _abrirDialogoCalificacion() async {
    int puntaje = 5;
    final comentarioCtrl = TextEditingController();

    final enviado = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Calificar al cliente'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Cómo fue tu experiencia prestando este servicio?'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final estrella = i + 1;
                  return IconButton(
                    icon: Icon(
                      estrella <= puntaje
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () => setModalState(() => puntaje = estrella),
                  );
                }),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: comentarioCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Comentario opcional sobre el servicio...',
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Enviar calificación'),
            ),
          ],
        ),
      ),
    );

    final comentario = comentarioCtrl.text.trim();
    comentarioCtrl.dispose();

    if (enviado != true || !mounted) return;

    final ok = await ref
        .read(citasOperadorProvider.notifier)
        .calificarCliente(
          citaId: widget.citaId,
          puntaje: puntaje,
          comentario: comentario,
        );
    if (ok && mounted) {
      ref.invalidate(detalleCitaOperadorProvider(widget.citaId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalleAsync = ref.watch(detalleCitaOperadorProvider(widget.citaId));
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
          'Servicio #${widget.citaId}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.invalidate(detalleCitaOperadorProvider(widget.citaId)),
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
                  onPressed: () => ref.invalidate(
                    detalleCitaOperadorProvider(widget.citaId),
                  ),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
        data: (data) => _buildContenido(data, opState),
      ),
    );
  }

  Widget _buildContenido(
    DetalleCitaOperadorData data,
    CitasOperadorState opState,
  ) {
    final cita = data.cita;
    final colorEstado = _colorPorEstado(cita.estado);

    // Cuando vence la cuenta regresiva en EnSitio, solicitamos al servidor la reconciliación oficial UTC
    if (cita.estado == 'EnSitio' && cita.fechaLimiteConfirmacionUtc != null) {
      final restante = cita.fechaLimiteConfirmacionUtc!.difference(
        DateTime.now().toUtc(),
      );
      if (restante.isNegative && !_reconciliacionDisparada) {
        _reconciliacionDisparada = true;
        Future.microtask(() {
          if (mounted) {
            ref.invalidate(detalleCitaOperadorProvider(widget.citaId));
          }
        });
      }
    } else {
      _reconciliacionDisparada = false;
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. BANNER DE VENTANA DE CONFIRMACIÓN UTC (cuando está EnSitio)
                if (cita.estado == 'EnSitio' &&
                    cita.fechaLimiteConfirmacionUtc != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.amber.shade400),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          color: Colors.amber[900],
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Esperando confirmación del cliente',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tiempo restante: ${_formatearCuentaRegresiva(cita.fechaLimiteConfirmacionUtc!.difference(DateTime.now().toUtc()))}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber[900],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 2. AVISO DE CANCELACIÓN POR NO CONFIRMACIÓN (SI APLICÓ PENALIZACIÓN)
                if (cita.estado == 'Cancelada' &&
                    cita.motivoCancelacion == 'NO_CONFIRMACION_LLEGADA') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Cancelada por vencimiento de confirmación',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Retención aplicada: ${CurrencyFormatter.format(cita.montoPenalizacion)} • Reembolso cliente: ${CurrencyFormatter.format(cita.montoReembolso)}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],

                // 3. CABECERA DE ESTADO Y SERVICIO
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
                              _etiquetaEstado(cita.estado),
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

                // 4. DATOS DEL CLIENTE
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

                // 5. REQUISITOS Y DATOS SENSIBLES LEY 1581 (solo mientras la cita está activa)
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

                // 6. FORMULARIO DINÁMICO DE CIERRE (ETAPA CIERRE DESDE BD - OCP)
                if (cita.estado == 'EnCurso' &&
                    data.camposCierre.isNotEmpty) ...[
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
                            Icon(Icons.fact_check_outlined, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Reporte de cierre del servicio',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...data.camposCierre.map(_buildCampoCierre),
                      ],
                    ),
                  ),
                ],

                // 7. ESTADO DE CALIFICACIÓN SI YA FINALIZÓ
                if (cita.estado == 'Finalizada' &&
                    cita.yaCalificadaPorUsuario) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.star_rounded, color: Colors.green[700]),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Ya enviaste tu calificación para este servicio.',
                            style: TextStyle(fontWeight: FontWeight.w600),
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

        // 8. BARRA INFERIOR DE ACCIONES OPERATIVAS SEGÚN ESTADO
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
                            if (ok && mounted) {
                              ref.invalidate(
                                detalleCitaOperadorProvider(widget.citaId),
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
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            final ok = await ref
                                .read(citasOperadorProvider.notifier)
                                .reportarLlegada(cita.citaId);
                            if (ok && mounted) {
                              ref.invalidate(
                                detalleCitaOperadorProvider(widget.citaId),
                              );
                            }
                          },
                          icon: const Icon(Icons.where_to_vote_outlined),
                          label: const Text('Ya llegué al sitio'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ] else if (cita.estado == 'EnCamino') ...[
                        FilledButton.icon(
                          onPressed: () async {
                            final ok = await ref
                                .read(citasOperadorProvider.notifier)
                                .reportarLlegada(cita.citaId);
                            if (ok && mounted) {
                              ref.invalidate(
                                detalleCitaOperadorProvider(widget.citaId),
                              );
                            }
                          },
                          icon: const Icon(Icons.where_to_vote_outlined),
                          label: const Text('Ya llegué al sitio'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ] else if (cita.estado == 'EnSitio') ...[
                        OutlinedButton.icon(
                          onPressed: () => ref.invalidate(
                            detalleCitaOperadorProvider(widget.citaId),
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text(
                            'Verificar confirmación del cliente',
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ] else if (cita.estado == 'EnCurso') ...[
                        FilledButton.icon(
                          onPressed: () =>
                              _confirmarFinalizacion(data.camposCierre),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Finalizar servicio'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ] else ...[
                        if (cita.estado == 'Finalizada' &&
                            !cita.yaCalificadaPorUsuario) ...[
                          FilledButton.icon(
                            onPressed: _abrirDialogoCalificacion,
                            icon: const Icon(Icons.star_outline_rounded),
                            label: const Text('Calificar al cliente'),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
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
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildCampoCierre(CampoCierreActividad campo) {
    final titulo = campo.requerido ? '${campo.etiqueta} *' : campo.etiqueta;
    final decoracion = InputDecoration(
      labelText: titulo,
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );

    Widget control;
    switch (campo.tipoDato) {
      case 'BOOLEANO':
        final activo = (_valoresCierre[campo.id] ?? 'false') == 'true';
        control = SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          tileColor: Colors.grey[100],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Text(titulo, style: const TextStyle(fontSize: 14)),
          value: activo,
          onChanged: (v) =>
              setState(() => _valoresCierre[campo.id] = v ? 'true' : 'false'),
        );
        break;

      case 'SELECCION':
        final opciones = campo.opciones;
        final actual = _valoresCierre[campo.id];
        control = DropdownButtonFormField<String>(
          initialValue: opciones.contains(actual) ? actual : null,
          decoration: decoracion,
          items: opciones
              .map((op) => DropdownMenuItem(value: op, child: Text(op)))
              .toList(),
          onChanged: (v) => setState(() => _valoresCierre[campo.id] = v ?? ''),
        );
        break;

      case 'FECHA':
        final valorFecha = _valoresCierre[campo.id] ?? '';
        control = InkWell(
          onTap: () => _seleccionarFechaCampo(campo),
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: decoracion,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  valorFecha.isEmpty ? 'Seleccionar fecha' : valorFecha,
                  style: TextStyle(
                    color: valorFecha.isEmpty ? Colors.grey[600] : Colors.black,
                  ),
                ),
                const Icon(Icons.calendar_today_outlined, size: 18),
              ],
            ),
          ),
        );
        break;

      case 'NUMERO':
        control = TextField(
          controller: _controllerParaCampo(campo.id),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: decoracion,
        );
        break;

      default:
        control = TextField(
          controller: _controllerParaCampo(campo.id),
          maxLines: 2,
          minLines: 1,
          decoration: decoracion,
        );
    }

    return Padding(padding: const EdgeInsets.only(bottom: 12), child: control);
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
