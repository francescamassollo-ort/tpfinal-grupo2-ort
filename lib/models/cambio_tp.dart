import 'package:cloud_firestore/cloud_firestore.dart';

/// Una anotación del historial de cambios de un trabajo práctico: quién lo
/// tocó, cuándo y qué cambió. Se guarda en la subcolección `cambios` del TP y
/// nunca se edita ni se borra.
///
/// Dice **qué** cambió ("Modificó el procedimiento", "Agregó el insumo Etanol"),
/// no el contenido anterior.
class CambioTp {
  const CambioTp({
    required this.id,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.fecha,
    required this.cambios,
  });

  final String id;
  final String usuarioId;
  final String usuarioNombre;
  final DateTime fecha;

  /// Una línea por cada cosa que cambió en esa edición.
  final List<String> cambios;

  factory CambioTp.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return CambioTp(
      id: doc.id,
      usuarioId: (data['usuarioId'] as String?) ?? '',
      usuarioNombre: (data['usuarioNombre'] as String?) ?? '',
      fecha: (data['fecha'] as Timestamp).toDate(),
      cambios: [
        for (final c in (data['cambios'] as List?) ?? const []) c as String,
      ],
    );
  }

  Map<String, dynamic> toMap() => {
        'usuarioId': usuarioId,
        'usuarioNombre': usuarioNombre,
        'fecha': Timestamp.fromDate(fecha),
        'cambios': cambios,
      };
}
