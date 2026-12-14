import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Botón de regreso estándar para pantallas secundarias.
class CustomBackButton extends StatelessWidget {
  final String fallbackRoute;

  const CustomBackButton({super.key, this.fallbackRoute = '/login'});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.1),
        child: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Colors.black87,
          ),
          tooltip: 'Volver',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(fallbackRoute);
            }
          },
        ),
      ),
    );
  }
}
