import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cambio_tp.dart';
import '../models/trabajo_practico.dart';
import '../models/usuario_actual.dart';
import '../providers/insumo_providers.dart';
import '../providers/usuario_provider.dart';
import '../services/cambios_de_tp.dart';
import '../services/trabajopractico_service.dart';

final tpServiceProvider =
    Provider((ref) => TpService(FirebaseFirestore.instance));

// ---- Versión Future: lista + acciones de escritura -----------------------

class TpNotifier extends AsyncNotifier<List<TrabajoPractico>> {
  @override
  Future<List<TrabajoPractico>> build() => ref.read(tpServiceProvider).getAll();

  // Quién hace el cambio, para dejarlo anotado en el historial del TP.
  Future<UsuarioActual> _usuario() =>
      ref.read(usuarioActualServiceProvider).obtener();

  Future<void> crear(TrabajoPractico tp) async {
    await ref
        .read(tpServiceProvider)
        .create(tp, usuario: await _usuario());
    ref.invalidateSelf();
  }

  /// Guarda [nuevo] y anota en el historial qué cambió respecto de [original].
  /// Si no cambió nada, no escribe.
  Future<void> actualizar(
    TrabajoPractico original,
    TrabajoPractico nuevo,
  ) async {
    final insumos = ref.read(insumosProvider).value ?? const [];
    final cambios = CambiosDeTp.entre(
      original,
      nuevo,
      nombresDeInsumos: {for (final i in insumos) i.id: i.nombre},
    );
    await ref.read(tpServiceProvider).update(
          nuevo,
          usuario: await _usuario(),
          cambios: cambios,
        );
    // El detalle y la edición leen el TP una sola vez y lo guardan en caché:
    // sin esto seguirían mostrando la copia vieja.
    ref.invalidate(tpPorIdProvider(nuevo.id));
    ref.invalidateSelf();
  }

  Future<void> desactivar(String id) async {
    await ref
        .read(tpServiceProvider)
        .desactivar(id, usuario: await _usuario());
    ref.invalidate(tpPorIdProvider(id));
    ref.invalidateSelf();
  }
}
 
final tpProvider =
    AsyncNotifierProvider<TpNotifier, List<TrabajoPractico>>(TpNotifier.new);
 
// ---- Versión Stream: lista en tiempo real (solo lectura) -----------------
// Se redibuja sola ante cambios en Firestore; no hace falta invalidar.
 
final tpsStreamProvider = StreamProvider<List<TrabajoPractico>>(
  (ref) => ref.watch(tpServiceProvider).watchAll(),
);
 
// ---- Un TP por id (Detalle y precarga de Editar) -------------------------
 
final tpPorIdProvider = FutureProvider.family<TrabajoPractico?, String>(
  (ref, id) => ref.watch(tpServiceProvider).getById(id),
);
 
// ---- Historial de cambios de un TP (en tiempo real) ----------------------

final cambiosDeTpProvider = StreamProvider.family<List<CambioTp>, String>(
  (ref, id) => ref.watch(tpServiceProvider).watchCambios(id),
);

// ---- Disponibilidad de insumos de un TP ----------------------------------
// Cruza el TP con el stock que emite insumosProvider.
// SUPUESTO: el modelo Insumo expone `id` y `stock` (numérico). Ajustar si
// los campos se llaman distinto.
 
final disponibilidadTpProvider =
    Provider.family<AsyncValue<DisponibilidadTP>, TrabajoPractico>((ref, tp) {
  final service = ref.watch(tpServiceProvider);
  return ref.watch(insumosProvider).whenData((insumos) {
    final stock = {for (final i in insumos) i.id: i.stock};
    return service.verificarDisponibilidad(tp, stock);
  });
});