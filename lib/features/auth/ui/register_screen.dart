import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/custom_back_button.dart';
import '../../catalogos/providers/catalogos_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/auth_state.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _cuentaPagoCtrl = TextEditingController();

  int? _tipoOperadorId;
  int? _medioTransporteId;
  int? _medioPagoId;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _cuentaPagoCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputStyle(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
    );
  }

  Widget _sectionLabel(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        titulo,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final catalogosAsync = ref.watch(catalogosRegistroOperadorProvider);

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!), backgroundColor: Colors.red),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.grey[50],
        elevation: 0,
        leading: const CustomBackButton(fallbackRoute: '/login'),
        title: const Text(
          'Registro de Operador',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: catalogosAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No se pudieron cargar los catálogos:\n${err.toString().replaceAll('Exception: ', '')}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () =>
                        ref.invalidate(catalogosRegistroOperadorProvider),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
          data: (catalogos) => SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            physics: const BouncingScrollPhysics(),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionLabel('Datos Personales'),
                  TextFormField(
                    controller: _nombreCtrl,
                    decoration: _inputStyle(
                      'Nombre Completo',
                      Icons.person_outline,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Ingresa tu nombre'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _telefonoCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: _inputStyle(
                      'Teléfono / WhatsApp',
                      Icons.phone_outlined,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Ingresa tu teléfono'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _inputStyle(
                      'Correo Electrónico',
                      Icons.email_outlined,
                    ),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Ingresa un correo válido'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: _inputStyle('Contraseña', Icons.lock_outline),
                    validator: (v) => v == null || v.length < 6
                        ? 'Mínimo 6 caracteres'
                        : null,
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel('Perfil de Trabajo'),
                  DropdownButtonFormField<int>(
                    initialValue: _tipoOperadorId,
                    decoration: _inputStyle(
                      'Especialidad / Tipo de Operador',
                      Icons.badge_outlined,
                    ),
                    items: catalogos.tiposOperador
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(item.nombre),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _tipoOperadorId = val),
                    validator: (v) =>
                        v == null ? 'Selecciona tu especialidad' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _medioTransporteId,
                    decoration: _inputStyle(
                      'Medio de Transporte',
                      Icons.two_wheeler_outlined,
                    ),
                    items: catalogos.mediosTransporte
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(item.nombre),
                          ),
                        )
                        .toList(),
                    onChanged: (val) =>
                        setState(() => _medioTransporteId = val),
                    validator: (v) =>
                        v == null ? 'Selecciona tu transporte' : null,
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel('Datos para Recibir Pagos'),
                  DropdownButtonFormField<int>(
                    initialValue: _medioPagoId,
                    decoration: _inputStyle(
                      'Medio de Pago Preferido',
                      Icons.account_balance_wallet_outlined,
                    ),
                    items: catalogos.mediosPago
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(
                              '${item.nombre} (${item.monedaPorDefecto})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _medioPagoId = val),
                    validator: (v) => v == null
                        ? 'Selecciona cómo deseas recibir tus pagos'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _cuentaPagoCtrl,
                    decoration: _inputStyle(
                      'Número de Cuenta o Celular',
                      Icons.numbers_rounded,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Ingresa el número donde recibirás tus pagos'
                        : null,
                  ),

                  const SizedBox(height: 28),
                  authState.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : FilledButton(
                          onPressed: () async {
                            if (_formKey.currentState!.validate()) {
                              final success = await ref
                                  .read(authProvider.notifier)
                                  .registrarOperador(
                                    nombreCompleto: _nombreCtrl.text.trim(),
                                    email: _emailCtrl.text.trim(),
                                    password: _passCtrl.text.trim(),
                                    telefono: _telefonoCtrl.text.trim(),
                                    medioTransporteId: _medioTransporteId!,
                                    tipoOperadorId: _tipoOperadorId!,
                                    medioPagoId: _medioPagoId!,
                                    numeroCuentaPago: _cuentaPagoCtrl.text
                                        .trim(),
                                  );

                              if (success && context.mounted) {
                                context.go('/home');
                              }
                            }
                          },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Registrarme y Empezar',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('¿Ya tienes cuenta? Inicia sesión aquí'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
