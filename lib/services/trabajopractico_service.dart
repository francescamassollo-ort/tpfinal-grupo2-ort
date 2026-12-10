import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cambio_tp.dart';
import '../models/trabajo_practico.dart';
import '../models/usuario_actual.dart';
import 'cambios_de_tp.dart';

/// Resultado de comparar los insumos de un TP contra el stock actual.
class DisponibilidadTP {
  const DisponibilidadTP(this.faltantes);
 
  /// insumoId -> cantidad que falta (solo los insumos con faltante).
  final Map<String, double> faltantes;
 
  bool get completo => faltantes.isEmpty;
}
 
class TpService {
  TpService(FirebaseFirestore db)
      : _db = db,
        _ref = db.collection('listasTP').withConverter<TrabajoPractico>(
              fromFirestore: TrabajoPractico.fromFirestore,
              toFirestore: (tp, _) => tp.toFirestore(),
            );

  // Nombre de colección acordado: listasTP.
  // Tiene que coincidir con las reglas de Firestore (issue #44).
  final FirebaseFirestore _db;
  final CollectionReference<TrabajoPractico> _ref;

  // El historial de cambios de cada TP vive en esta subcolección.
  static const String subcoleccionCambios = 'cambios';

  CollectionReference<Map<String, dynamic>> _cambios(String tpId) =>
      _ref.doc(tpId).collection(subcoleccionCambios);

  // Anota en el lote quién hizo qué. Va en el mismo lote que el cambio del TP:
  // o se guardan los dos o ninguno, así no puede haber un cambio sin anotar.
  void _anotar(
    WriteBatch lote,
    String tpId,
    UsuarioActual usuario,
    List<String> cambios,
  ) {
    lote.set(
      _cambios(tpId).doc(),
      CambioTp(
        id: '',
        usuarioId: usuario.id,
        usuarioNombre: usuario.nombre,
        fecha: DateTime.now(),
        cambios: cambios,
      ).toMap(),
    );
  }
 
  // ---- Versión Future (una sola lectura) ---------------------------------
 
  Future<List<TrabajoPractico>> getAll() async {
    final snap = await _ref.orderBy('fecha').get();
    // Filtro en Dart para no exigir un índice compuesto en Firestore.
    return snap.docs.map((d) => d.data()).where((tp) => tp.activo).toList();
  }
 
  // ---- Versión Stream (tiempo real) --------------------------------------
 
  Stream<List<TrabajoPractico>> watchAll() {
    return _ref.orderBy('fecha').snapshots().map(
          (snap) =>
              snap.docs.map((d) => d.data()).where((tp) => tp.activo).toList(),
        );
  }
 
  // ---- CRUD --------------------------------------------------------------
 
  Future<TrabajoPractico?> getById(String id) async =>
      (await _ref.doc(id).get()).data();
 
  /// Crea el TP con id autogenerado y devuelve ese id. Queda a nombre de
  /// [usuario] (es quien puede editarlo después) y con la primera anotación del
  /// historial de cambios.
  Future<String> create(
    TrabajoPractico tp, {
    required UsuarioActual usuario,
  }) async {
    final doc = _ref.doc(); // id único generado por Firestore
    final lote = _db.batch()
      ..set(doc, tp.copyWith(creadoPor: usuario.id));
    _anotar(lote, doc.id, usuario, const [CambiosDeTp.creo]);
    await lote.commit();
    return doc.id;
  }

  /// Guarda el TP editado y anota en el historial qué [cambios] hizo [usuario].
  /// Si no hay cambios que anotar, no escribe nada.
  Future<void> update(
    TrabajoPractico tp, {
    required UsuarioActual usuario,
    required List<String> cambios,
  }) async {
    if (cambios.isEmpty) return;
    final lote = _db.batch()..set(_ref.doc(tp.id), tp);
    _anotar(lote, tp.id, usuario, cambios);
    await lote.commit();
  }

  /// Borrado lógico, no se elimina el documento. Queda anotado quién lo hizo.
  Future<void> desactivar(String id, {required UsuarioActual usuario}) async {
    final lote = _db.batch()..update(_ref.doc(id), {'activo': false});
    _anotar(lote, id, usuario, const [CambiosDeTp.diosDeBaja]);
    await lote.commit();
  }

  /// El historial de cambios de un TP, en tiempo real, del más nuevo al más
  /// viejo.
  Stream<List<CambioTp>> watchCambios(String tpId) {
    return _cambios(tpId).orderBy('fecha', descending: true).snapshots().map(
          (snap) => snap.docs.map(CambioTp.fromFirestore).toList(),
        );
  }
 
  // ---- Reglas de negocio -------------------------------------------------
 
  /// Compara los insumos requeridos del TP contra el stock actual.
  /// [stockPorInsumo]: insumoId -> stock disponible. Se recibe por parámetro
  /// para no acoplar este servicio al de insumos.
  DisponibilidadTP verificarDisponibilidad(
    TrabajoPractico tp,
    Map<String, num> stockPorInsumo,
  ) {
    final faltantes = <String, double>{};
    for (final insumo in tp.insumos) {
      final stock = stockPorInsumo[insumo.insumoId] ?? 0;
      if (stock < insumo.cantidad) {
        faltantes[insumo.insumoId] = insumo.cantidad - stock;
      }
    }
    return DisponibilidadTP(faltantes);
  }
}
