import '../models/trabajo_practico.dart';

/// Compara dos versiones de un trabajo práctico y dice, en frases cortas, qué
/// cambió. Es lo que queda escrito en el historial de cambios del TP.
///
/// Solo dice **qué** cambió, no el contenido anterior. Es una cuenta pura (no
/// toca Firestore) para poder probarla sola.
class CambiosDeTp {
  CambiosDeTp._();

  static const String creo = 'Creó el trabajo práctico';
  static const String diosDeBaja = 'Dio de baja el trabajo práctico';
  static const String nombre = 'Cambió el nombre';
  static const String descripcion = 'Cambió la descripción';
  static const String fecha = 'Cambió la fecha';
  static const String procedimiento = 'Modificó el procedimiento';

  /// Lo que cambió entre [antes] y [despues]. Vacío si no cambió nada.
  /// [nombresDeInsumos] es id → nombre, para decir qué insumo se tocó; si falta
  /// alguno se escribe "un insumo".
  static List<String> entre(
    TrabajoPractico antes,
    TrabajoPractico despues, {
    Map<String, String> nombresDeInsumos = const {},
  }) {
    String insumo(String id) => nombresDeInsumos[id] ?? 'un insumo';

    final cambios = <String>[];
    if (antes.nombre != despues.nombre) cambios.add(nombre);
    if (antes.descripcion != despues.descripcion) cambios.add(descripcion);
    if (_dia(antes.fecha) != _dia(despues.fecha)) cambios.add(fecha);
    if (antes.procedimiento != despues.procedimiento) cambios.add(procedimiento);

    final antesPorId = {for (final i in antes.insumos) i.insumoId: i};
    final despuesPorId = {for (final i in despues.insumos) i.insumoId: i};

    for (final i in despues.insumos) {
      final anterior = antesPorId[i.insumoId];
      if (anterior == null) {
        cambios.add('Agregó el insumo ${insumo(i.insumoId)} '
            '(cantidad ${_numero(i.cantidad)})');
      } else if (anterior.cantidad != i.cantidad) {
        cambios.add('Cambió la cantidad de ${insumo(i.insumoId)} '
            '(de ${_numero(anterior.cantidad)} a ${_numero(i.cantidad)})');
      }
    }
    for (final i in antes.insumos) {
      if (!despuesPorId.containsKey(i.insumoId)) {
        cambios.add('Quitó el insumo ${insumo(i.insumoId)}');
      }
    }
    return cambios;
  }

  static DateTime _dia(DateTime f) => DateTime(f.year, f.month, f.day);

  static String _numero(double n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();
}
