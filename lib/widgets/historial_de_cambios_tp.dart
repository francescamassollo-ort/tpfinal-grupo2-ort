import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_strings.dart';
import '../core/app_text_styles.dart';
import '../core/formatters.dart';
import '../models/cambio_tp.dart';
import '../providers/trabajopractico_provider.dart';

/// El historial de cambios de un trabajo práctico: quién lo tocó, cuándo y qué
/// cambió, del más nuevo al más viejo. Lo ve cualquier persona que pueda ver el
/// TP. Se actualiza solo (es un stream).
class HistorialDeCambiosTp extends ConsumerWidget {
  const HistorialDeCambiosTp({required this.tpId, super.key});

  final String tpId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cambios = ref.watch(cambiosDeTpProvider(tpId));

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.tpHistorialTitulo,
            style: AppTextStyles.listItemSubtitle
                .copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          cambios.when(
            data: (lista) => lista.isEmpty
                ? const Text(AppStrings.tpHistorialVacio)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final c in lista) _Anotacion(cambio: c)],
                  ),
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            error: (error, stack) =>
                const Text(AppStrings.tpHistorialError),
          ),
        ],
      ),
    );
  }
}

class _Anotacion extends StatelessWidget {
  const _Anotacion({required this.cambio});

  final CambioTp cambio;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.tpHistorialQuien(
              cambio.usuarioNombre.isEmpty ? '—' : cambio.usuarioNombre,
              formatearFechaYHora(cambio.fecha),
            ),
            style: AppTextStyles.listItemSubtitle
                .copyWith(fontWeight: FontWeight.w600),
          ),
          for (final linea in cambio.cambios)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 2),
              child: Text('• $linea', style: AppTextStyles.itemDetail),
            ),
        ],
      ),
    );
  }
}
