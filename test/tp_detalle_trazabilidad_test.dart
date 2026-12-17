import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tpfinal_grupo2/models/cambio_tp.dart';
import 'package:tpfinal_grupo2/models/insumo.dart';
import 'package:tpfinal_grupo2/models/trabajo_practico.dart';
import 'package:tpfinal_grupo2/models/usuario.dart';
import 'package:tpfinal_grupo2/providers/insumo_providers.dart';
import 'package:tpfinal_grupo2/providers/role_provider.dart';
import 'package:tpfinal_grupo2/providers/trabajopractico_provider.dart';
import 'package:tpfinal_grupo2/providers/usuario_provider.dart';
import 'package:tpfinal_grupo2/screens/tp/tp_detalle_screen.dart';
import 'package:tpfinal_grupo2/services/trabajopractico_service.dart';

final _etanol = Insumo(
  id: 'i1',
  nombre: 'Etanol',
  tipo: InsumoTipo.comprado,
  stock: 10,
  ubicacion: 'Estante A',
  umbralMinimo: 2,
);

/// El servicio de TPs sin Firestore: devuelve el TP y su historial.
class _TpServiceFalso extends Fake implements TpService {
  _TpServiceFalso(this.tp, this.historial);

  final TrabajoPractico tp;
  final List<CambioTp> historial;

  @override
  Future<TrabajoPractico?> getById(String id) async => tp;

  @override
  Stream<List<CambioTp>> watchCambios(String tpId) => Stream.value(historial);

  @override
  DisponibilidadTP verificarDisponibilidad(
    TrabajoPractico tp,
    Map<String, num> stockPorInsumo,
  ) =>
      DisponibilidadTP(const {});
}

TrabajoPractico _tp({String procedimiento = '', String? creadoPor}) =>
    TrabajoPractico(
      id: 'tp1',
      nombre: 'TP Titulaciones',
      descripcion: '',
      fecha: DateTime(2026, 11, 20),
      docente: 'Ana',
      insumos: const [InsumoRequerido(insumoId: 'i1', cantidad: 2, unidad: 'u')],
      procedimiento: procedimiento,
      creadoPor: creadoPor,
    );

Future<void> _abrir(
  WidgetTester tester, {
  required TrabajoPractico tp,
  UserRole rol = UserRole.administrador,
  String usuarioId = 'u1',
  List<CambioTp> historial = const [],
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        roleProvider.overrideWithValue(rol),
        usuarioActualIdProvider.overrideWithValue(usuarioId),
        tpServiceProvider.overrideWithValue(_TpServiceFalso(tp, historial)),
        insumosProvider.overrideWith((ref) => Stream.value([_etanol])),
      ],
      child: const MaterialApp(home: TpDetalleScreen(tpId: 'tp1')),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('el procedimiento', () {
    testWidgets('se muestra cuando el TP lo tiene', (tester) async {
      await _abrir(tester, tp: _tp(procedimiento: '1. Pesar\n2. Mezclar'));

      expect(find.text('Procedimiento'), findsOneWidget);
      expect(find.text('1. Pesar\n2. Mezclar'), findsOneWidget);
    });

    testWidgets('si está vacío no se muestra la sección', (tester) async {
      await _abrir(tester, tp: _tp());

      expect(find.text('Procedimiento'), findsNothing);
    });

    testWidgets('lo ve también quien no puede editar', (tester) async {
      await _abrir(
        tester,
        tp: _tp(procedimiento: 'Pasos', creadoPor: 'otro'),
        rol: UserRole.docente,
      );

      expect(find.text('Pasos'), findsOneWidget);
    });
  });

  group('el historial de cambios', () {
    testWidgets('muestra quién, cuándo y qué cambió', (tester) async {
      await _abrir(
        tester,
        tp: _tp(),
        historial: [
          CambioTp(
            id: 'h2',
            usuarioId: 'u1',
            usuarioNombre: 'Ana Pérez',
            fecha: DateTime(2026, 12, 5, 9, 7),
            cambios: const [
              'Modificó el procedimiento',
              'Agregó el insumo Etanol (cantidad 2)',
            ],
          ),
          CambioTp(
            id: 'h1',
            usuarioId: 'u1',
            usuarioNombre: 'Ana Pérez',
            fecha: DateTime(2026, 12, 3, 18, 30),
            cambios: const ['Creó el trabajo práctico'],
          ),
        ],
      );

      expect(find.text('Historial de cambios'), findsOneWidget);
      expect(find.text('Ana Pérez · 05/12/2026 09:07'), findsOneWidget);
      expect(find.text('• Modificó el procedimiento'), findsOneWidget);
      expect(find.text('• Agregó el insumo Etanol (cantidad 2)'), findsOneWidget);
      expect(find.text('Ana Pérez · 03/12/2026 18:30'), findsOneWidget);
      expect(find.text('• Creó el trabajo práctico'), findsOneWidget);
    });

    testWidgets('sin cambios registrados lo dice', (tester) async {
      await _abrir(tester, tp: _tp());

      expect(find.text('Todavía no hay cambios registrados'), findsOneWidget);
    });

    testWidgets('lo ve cualquier rol, también quien no edita', (tester) async {
      await _abrir(tester, tp: _tp(creadoPor: 'otro'), rol: UserRole.ayudante);

      expect(find.text('Historial de cambios'), findsOneWidget);
    });
  });

  group('editar y eliminar', () {
    testWidgets('el docente que armó el TP ve editar y eliminar', (tester) async {
      await _abrir(
        tester,
        tp: _tp(creadoPor: 'u1'),
        rol: UserRole.docente,
      );

      expect(find.byTooltip('Editar trabajo práctico'), findsOneWidget);
      expect(find.byTooltip('Papelera'), findsOneWidget);
    });

    testWidgets('otro docente lo ve pero no lo puede editar', (tester) async {
      await _abrir(
        tester,
        tp: _tp(creadoPor: 'otro'),
        rol: UserRole.docente,
      );

      expect(find.text('TP Titulaciones'), findsOneWidget);
      expect(find.byTooltip('Editar trabajo práctico'), findsNothing);
      expect(find.byTooltip('Papelera'), findsNothing);
    });

    testWidgets('el administrador edita cualquiera', (tester) async {
      await _abrir(tester, tp: _tp(creadoPor: 'otro'));

      expect(find.byTooltip('Editar trabajo práctico'), findsOneWidget);
    });

    testWidgets('el ayudante no edita', (tester) async {
      await _abrir(
        tester,
        tp: _tp(creadoPor: 'u1'),
        rol: UserRole.ayudante,
      );

      expect(find.byTooltip('Editar trabajo práctico'), findsNothing);
    });
  });
}
