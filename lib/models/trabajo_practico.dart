import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class InsumoRequerido {
  const InsumoRequerido({
    required this.insumoId,
    required this.cantidad,
    required this.unidad,
  });

  final String insumoId;
  final double cantidad;
  final String unidad;

  factory InsumoRequerido.fromMap(Map<String, dynamic> map) => InsumoRequerido(
        insumoId: map['insumoId'] as String,
        cantidad: (map['cantidad'] as num).toDouble(),
        unidad: map['unidad'] as String,
      );

  Map<String, dynamic> toMap() =>
      {'insumoId': insumoId, 'cantidad': cantidad, 'unidad': unidad};

  @override
  bool operator ==(Object other) =>
      other is InsumoRequerido &&
      other.insumoId == insumoId &&
      other.cantidad == cantidad &&
      other.unidad == unidad;
 
  @override
  int get hashCode => Object.hash(insumoId, cantidad, unidad);
}
 
class TrabajoPractico {
  const TrabajoPractico({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.fecha,
    required this.docente,
    required this.insumos,
    this.activo = true,
    this.procedimiento = '',
    this.creadoPor,
  });

  /// Largo máximo del procedimiento. Las reglas de Firestore lo exigen también.
  static const int maxProcedimiento = 3000;

  final String id;
  final String nombre;
  final String descripcion;
  final DateTime fecha;

  /// Nombre del docente que armó el TP (para mostrar).
  final String docente;
  final List<InsumoRequerido> insumos;
  final bool activo;

  /// Los pasos del trabajo práctico. Texto largo; vacío si no se completó.
  final String procedimiento;

  /// Id de la cuenta de quien creó el TP: es lo que decide quién puede
  /// editarlo (el docente que lo armó y los administradores). Es null en los TP
  /// anteriores a este campo: esos solo los edita un administrador.
  final String? creadoPor;

  factory TrabajoPractico.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data()!;
    return TrabajoPractico(
      id: snapshot.id,
      nombre: data['nombre'] as String,
      descripcion: (data['descripcion'] as String?) ?? '',
      fecha: (data['fecha'] as Timestamp).toDate(),
      docente: (data['docente'] as String?) ?? '',
      insumos: ((data['insumos'] as List?) ?? [])
          .map((e) =>
              InsumoRequerido.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      activo: (data['activo'] as bool?) ?? true,
      procedimiento: (data['procedimiento'] as String?) ?? '',
      creadoPor: data['creadoPor'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'nombre': nombre,
        'descripcion': descripcion,
        'fecha': Timestamp.fromDate(fecha),
        'docente': docente,
        'insumos': insumos.map((e) => e.toMap()).toList(),
        'activo': activo,
        'procedimiento': procedimiento,
        // Sin creador (TP viejos) no se escribe el campo.
        if (creadoPor != null) 'creadoPor': creadoPor,
      };

  TrabajoPractico copyWith({
    String? nombre,
    String? descripcion,
    DateTime? fecha,
    String? docente,
    List<InsumoRequerido>? insumos,
    bool? activo,
    String? procedimiento,
    String? creadoPor,
  }) =>
      TrabajoPractico(
        id: id,
        nombre: nombre ?? this.nombre,
        descripcion: descripcion ?? this.descripcion,
        fecha: fecha ?? this.fecha,
        docente: docente ?? this.docente,
        insumos: insumos ?? this.insumos,
        activo: activo ?? this.activo,
        procedimiento: procedimiento ?? this.procedimiento,
        creadoPor: creadoPor ?? this.creadoPor,
      );

  @override
  bool operator ==(Object other) =>
      other is TrabajoPractico &&
      other.id == id &&
      other.nombre == nombre &&
      other.descripcion == descripcion &&
      other.fecha == fecha &&
      other.docente == docente &&
      other.activo == activo &&
      other.procedimiento == procedimiento &&
      other.creadoPor == creadoPor &&
      listEquals(other.insumos, insumos);

  @override
  int get hashCode => Object.hash(id, nombre, descripcion, fecha, activo,
      docente, procedimiento, creadoPor, Object.hashAll(insumos));
}