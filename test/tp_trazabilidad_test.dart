import 'package:flutter_test/flutter_test.dart';
import 'package:tpfinal_grupo2/core/permisos.dart';
import 'package:tpfinal_grupo2/models/trabajo_practico.dart';
import 'package:tpfinal_grupo2/models/usuario.dart';
import 'package:tpfinal_grupo2/services/cambios_de_tp.dart';

TrabajoPractico _tp({
  String nombre = 'TP de enzimas',
  String descripcion = 'Digestión',
  DateTime? fecha,
  String procedimiento = '',
  List<InsumoRequerido> insumos = const [
    InsumoRequerido(insumoId: 'i1', cantidad: 3, unidad: 'u'),
  ],
  String? creadoPor,
}) =>
    TrabajoPractico(
      id: 't1',
      nombre: nombre,
      descripcion: descripcion,
      fecha: fecha ?? DateTime(2026, 12, 3),
      docente: 'Ana',
      insumos: insumos,
      procedimiento: procedimiento,
      creadoPor: creadoPor,
    );

const _nombres = {'i1': 'Etanol', 'i2': 'Acetona'};

List<String> _cambios(TrabajoPractico antes, TrabajoPractico despues) =>
    CambiosDeTp.entre(antes, despues, nombresDeInsumos: _nombres);

void main() {
  group('qué cambió en un TP', () {
    test('sin cambios no hay nada que anotar', () {
      expect(_cambios(_tp(), _tp()), isEmpty);
    });

    test('el procedimiento', () {
      expect(
        _cambios(_tp(), _tp(procedimiento: 'Pesar y mezclar')),
        ['Modificó el procedimiento'],
      );
    });

    test('el nombre, la descripción y la fecha', () {
      expect(
        _cambios(
          _tp(),
          _tp(
            nombre: 'Otro nombre',
            descripcion: 'Otra',
            fecha: DateTime(2026, 12, 10),
          ),
        ),
        ['Cambió el nombre', 'Cambió la descripción', 'Cambió la fecha'],
      );
    });

    test('la hora de la fecha no cuenta, solo el día', () {
      expect(
        _cambios(_tp(), _tp(fecha: DateTime(2026, 12, 3, 18, 30))),
        isEmpty,
      );
    });

    test('un insumo agregado', () {
      final nuevo = _tp(insumos: const [
        InsumoRequerido(insumoId: 'i1', cantidad: 3, unidad: 'u'),
        InsumoRequerido(insumoId: 'i2', cantidad: 2, unidad: 'u'),
      ]);

      expect(_cambios(_tp(), nuevo), ['Agregó el insumo Acetona (cantidad 2)']);
    });

    test('un insumo quitado', () {
      expect(
        _cambios(_tp(), _tp(insumos: const [])),
        ['Quitó el insumo Etanol'],
      );
    });

    test('la cantidad de un insumo', () {
      final nuevo = _tp(insumos: const [
        InsumoRequerido(insumoId: 'i1', cantidad: 5, unidad: 'u'),
      ]);

      expect(
        _cambios(_tp(), nuevo),
        ['Cambió la cantidad de Etanol (de 3 a 5)'],
      );
    });

    test('cambiar el orden de los insumos no cuenta', () {
      final a = _tp(insumos: const [
        InsumoRequerido(insumoId: 'i1', cantidad: 3, unidad: 'u'),
        InsumoRequerido(insumoId: 'i2', cantidad: 1, unidad: 'u'),
      ]);
      final b = _tp(insumos: const [
        InsumoRequerido(insumoId: 'i2', cantidad: 1, unidad: 'u'),
        InsumoRequerido(insumoId: 'i1', cantidad: 3, unidad: 'u'),
      ]);

      expect(_cambios(a, b), isEmpty);
    });

    test('si no se sabe el nombre del insumo dice "un insumo"', () {
      final nuevo = _tp(insumos: const [
        InsumoRequerido(insumoId: 'i1', cantidad: 3, unidad: 'u'),
        InsumoRequerido(insumoId: 'desconocido', cantidad: 1, unidad: 'u'),
      ]);

      expect(_cambios(_tp(), nuevo), ['Agregó el insumo un insumo (cantidad 1)']);
    });

    test('varios cambios juntos, cada uno en su línea', () {
      final nuevo = _tp(
        procedimiento: 'Pasos',
        insumos: const [
          InsumoRequerido(insumoId: 'i2', cantidad: 4, unidad: 'u'),
        ],
      );

      expect(_cambios(_tp(), nuevo), [
        'Modificó el procedimiento',
        'Agregó el insumo Acetona (cantidad 4)',
        'Quitó el insumo Etanol',
      ]);
    });
  });

  group('el modelo', () {
    test('el procedimiento y el creador viajan a Firestore', () {
      final mapa = _tp(procedimiento: 'Pasos', creadoPor: 'u1').toFirestore();

      expect(mapa['procedimiento'], 'Pasos');
      expect(mapa['creadoPor'], 'u1');
    });

    test('un TP sin creador no escribe el campo creadoPor', () {
      expect(_tp().toFirestore().containsKey('creadoPor'), isFalse);
    });

    test('el procedimiento puede tener hasta 3000 caracteres', () {
      expect(TrabajoPractico.maxProcedimiento, 3000);
    });

    test('copyWith conserva el creador', () {
      expect(_tp(creadoPor: 'u1').copyWith(nombre: 'X').creadoPor, 'u1');
    });

    test('dos TP con distinto procedimiento no son iguales', () {
      expect(_tp(procedimiento: 'a') == _tp(procedimiento: 'b'), isFalse);
    });
  });

  group('quién puede editar un TP', () {
    final propio = _tp(creadoPor: 'u1');
    final ajeno = _tp(creadoPor: 'otro');
    final sinDueno = _tp();

    test('el administrador edita cualquiera', () {
      for (final tp in [propio, ajeno, sinDueno]) {
        expect(Permisos.puedeEditarTp(UserRole.administrador, 'admin', tp), isTrue);
      }
    });

    test('el docente edita solo los que armó', () {
      expect(Permisos.puedeEditarTp(UserRole.docente, 'u1', propio), isTrue);
      expect(Permisos.puedeEditarTp(UserRole.docente, 'u1', ajeno), isFalse);
    });

    test('un TP sin dueño no lo edita un docente', () {
      expect(Permisos.puedeEditarTp(UserRole.docente, 'u1', sinDueno), isFalse);
    });

    test('el ayudante nunca edita', () {
      expect(Permisos.puedeEditarTp(UserRole.ayudante, 'u1', propio), isFalse);
    });
  });
}
