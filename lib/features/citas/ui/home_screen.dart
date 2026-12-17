import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/citas_operador_repository.dart';
import '../providers/citas_operador_provider.dart';
import 'cartera_operador_tab.dart';

/// Tablero operativo principal del prestador con control KYC, GPS, ofertas y servicios asignados.
///
/// Contexto: App Prestador - Pantalla inicial tras autenticación.
/// Reglas UI/Negocio: Lee rangos de radio desde BD (cero hardcode), bloquea conexión sin KYC y usa asignación atómica en servidor.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int? _radioArrastrandoKm;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(citasOperadorProvider.notifier).cargarTablero();
    });
  }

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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(citasOperadorProvider);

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

    final nombre = state.perfil?.nombreCompleto ?? 'Operador';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $nombre',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              if (state.perfil?.ciudadNombre != null)
                Text(
                  '${state.perfil!.ciudadNombre!} •${state.perfil!.medioTransporteNombre}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Actualizar tablero',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: state.isLoading
                  ? null
                  : () => ref
                        .read(citasOperadorProvider.notifier)
                        .cargarTablero(),
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) {
                  context.go('/login');
                }
              },
            ),
          ],
        ),
        body: state.isLoading && state.perfil == null
            ? const Center(child: CircularProgressIndicator())
            : state.perfil == null
            ? _buildErrorInicial(state.error)
            : Column(
                children: [
                  _buildPanelControl(state),
                  Container(
                    color: Colors.white,
                    child: TabBar(
                      labelColor: Colors.blue[800],
                      unselectedLabelColor: Colors.grey[600],
                      indicatorColor: Colors.blue[800],
                      tabs: [
                        Tab(text: 'Ofertas (${state.ofertas.length})'),
                        Tab(text: 'Servicios (${state.misCitas.length})'),
                        const Tab(text: 'Mi cartera'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildTabOfertas(state),
                        _buildTabMisServicios(state),
                        const CarteraOperadorTab(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildErrorInicial(String? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              error ?? 'No se pudo cargar tu perfil operativo.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  ref.read(citasOperadorProvider.notifier).cargarTablero(),
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPanelControl(CitasOperadorState state) {
    final perfil = state.perfil!;
    final paramsRadio = state.parametrosRadio;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!perfil.puedeOperar)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: Colors.amber,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Verificación KYC y bancaria en proceso',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _chipCheck('Identidad', perfil.kycIdentidadAprobado),
                      _chipCheck(
                        'Antecedentes',
                        perfil.kycAntecedentesAprobado,
                      ),
                      _chipCheck('Cuenta bancaria', perfil.cuentaPagoValidada),
                    ],
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: perfil.disponible
                  ? Colors.green.withValues(alpha: 0.08)
                  : Colors.grey[100],
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: perfil.disponible
                    ? Colors.green.shade300
                    : Colors.grey.shade300,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  perfil.disponible
                      ? Icons.wifi_tethering_rounded
                      : Icons.wifi_tethering_off_rounded,
                  color: perfil.disponible ? Colors.green[700] : Colors.grey,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        perfil.disponible ? 'Conectado' : 'Desconectado',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: perfil.disponible
                              ? Colors.green[800]
                              : Colors.black87,
                        ),
                      ),
                      Text(
                        perfil.puedeOperar
                            ? (perfil.disponible
                                  ? 'Recibiendo ofertas en un radio de ${perfil.radioCoberturaKm} km'
                                  : 'Activa tu GPS para ver ofertas en tu zona')
                            : 'Disponible al aprobar tus 3 checks obligatorios',
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
                if (state.isUpdatingEstado)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Switch(
                    value: perfil.disponible,
                    onChanged: perfil.puedeOperar
                        ? (val) => ref
                              .read(citasOperadorProvider.notifier)
                              .cambiarDisponibilidad(val)
                        : null,
                  ),
              ],
            ),
          ),
          if (paramsRadio != null && paramsRadio.maxKm > paramsRadio.minKm) ...[
            const SizedBox(height: 6),
            Builder(
              builder: (_) {
                final valorBase =
                    _radioArrastrandoKm ?? perfil.radioCoberturaKm;
                final valorClamped = valorBase
                    .clamp(paramsRadio.minKm, paramsRadio.maxKm)
                    .toDouble();
                return Row(
                  children: [
                    Text(
                      'Radio GPS: ${valorClamped.round()} km',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        min: paramsRadio.minKm.toDouble(),
                        max: paramsRadio.maxKm.toDouble(),
                        divisions: paramsRadio.maxKm - paramsRadio.minKm,
                        value: valorClamped,
                        onChanged: state.isUpdatingEstado
                            ? null
                            : (v) => setState(
                                () => _radioArrastrandoKm = v.round(),
                              ),
                        onChangeEnd: state.isUpdatingEstado
                            ? null
                            : (v) {
                                final km = v.round();
                                setState(() => _radioArrastrandoKm = null);
                                ref
                                    .read(citasOperadorProvider.notifier)
                                    .actualizarRadio(km);
                              },
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _chipCheck(String texto, bool aprobado) {
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(
        aprobado ? Icons.check_circle : Icons.schedule,
        size: 16,
        color: aprobado ? Colors.green[700] : Colors.amber[800],
      ),
      label: Text(texto, style: const TextStyle(fontSize: 11.5)),
      backgroundColor: Colors.white,
    );
  }

  Widget _buildTabOfertas(CitasOperadorState state) {
    final perfil = state.perfil!;
    if (!perfil.puedeOperar) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Cuando se aprueben tus validaciones KYC y bancaria podrás ver y aceptar ofertas aquí.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (!perfil.disponible) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Activa el interruptor "Conectado" arriba para buscar ofertas cercanas a tu ubicación GPS.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(citasOperadorProvider.notifier).cargarTablero(),
      child: state.ofertas.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                Icon(Icons.radar_rounded, size: 52, color: Colors.grey),
                SizedBox(height: 12),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'No hay ofertas disponibles dentro de tu radio actual.\nDesliza hacia abajo para actualizar.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.ofertas.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final oferta = state.ofertas[index];
                return _buildCardOferta(oferta, state.isProcessingCita);
              },
            ),
    );
  }

  Widget _buildCardOferta(CitaDisponible oferta, bool procesando) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  oferta.actividadNombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.format(oferta.precioTotal),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: Colors.green[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Colors.grey[700],
              ),
              const SizedBox(width: 6),
              Text(
                '${oferta.ciudadNombre} • a ${oferta.distanciaKm.toStringAsFixed(1)} km',
                style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 16,
                color: Colors.grey[700],
              ),
              const SizedBox(width: 6),
              Text(
                _formatearFechaLocal(oferta.fechaProgramadaUtc),
                style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              ),
            ],
          ),
          if (oferta.requiereEquipo || oferta.esRecurrente) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (oferta.requiereEquipo)
                  const Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      'Requiere equipo',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                if (oferta.esRecurrente)
                  const Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      'Serie recurrente',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: procesando
                  ? null
                  : () async {
                      final ok = await ref
                          .read(citasOperadorProvider.notifier)
                          .aceptarOferta(oferta.citaId);
                      if (ok && mounted) {
                        context.push('/servicio/${oferta.citaId}');
                      }
                    },
              icon: const Icon(Icons.check_rounded),
              label: const Text('Aceptar servicio'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabMisServicios(CitasOperadorState state) {
    return RefreshIndicator(
      onRefresh: () => ref.read(citasOperadorProvider.notifier).cargarTablero(),
      child: state.misCitas.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                Icon(Icons.assignment_outlined, size: 52, color: Colors.grey),
                SizedBox(height: 12),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Aún no tienes servicios asignados.\nAcepta una oferta para gestionarla aquí.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.misCitas.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final cita = state.misCitas[index];
                final color = _colorPorEstado(cita.estado);

                return InkWell(
                  onTap: () => context.push('/servicio/${cita.citaId}'),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                cita.estado,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              CurrencyFormatter.format(cita.precioTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          cita.actividadNombre,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatearFechaLocal(cita.fechaProgramadaUtc),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          cita.direccionServicio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
