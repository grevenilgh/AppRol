import 'dart:convert';
import 'dart:io';

import 'package:approl/ajustes.dart';
import 'package:approl/ajustes_page.dart';
import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:approl/datos/compendio.dart' show clasesDeLaHoja;
import 'package:approl/estilo.dart';
import 'package:approl/inicio.dart';
import 'package:approl/piezas.dart';
import 'package:approl/updater.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lo que devuelve la API de GitHub para la última release.
Map<String, Object?> publicada(String tag, {bool apk = true}) => {
  'tag_name': tag,
  'assets': [
    if (apk)
      {
        'name': 'AppRol.apk',
        'browser_download_url': 'https://example.com/$tag/AppRol.apk',
        'size': 6,
      },
  ],
};

Updater updaterCon(Object? respuesta, {int actual = 50, int codigo = 200}) =>
    Updater(
      client: MockClient(
        (_) async => http.Response(jsonEncode(respuesta), codigo),
      ),
      currentBuild: () async => actual,
      install: (_) async {},
    );

Future<Ajustes> ajustesCon(Map<String, Object> guardado) async {
  SharedPreferences.setMockInitialValues(guardado);
  return Ajustes.cargar();
}

/// Una partida en memoria con los datos de ejemplo.
Partida partidaDeEjemploEnMemoria() =>
    Partida(AlmacenMemoria())..importar(partidaDeEjemplo());

Future<Partida> montar(
  WidgetTester tester,
  Estilo e,
  Ajustes ajustes, {
  Size pantalla = const Size(375, 812),
  Partida? partida,
}) async {
  final p = partida ?? partidaDeEjemploEnMemoria();
  tester.view.physicalSize = pantalla;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => Tema(estilo: e, child: child!),
      home: Inicio(
        estilo: e,
        ajustes: ajustes,
        updater: updaterCon(null),
        partida: p,
      ),
    ),
  );
  // Que se guarde lo importado y no quede un temporizador pendiente.
  await tester.pump(const Duration(milliseconds: 400));
  return p;
}

/// Las letras de verdad: con la de los tests (todo cuadrados, más ancha) los
/// desbordamientos que salieran no dirían nada de la app.
Future<void> cargarLetras() async {
  const familias = {
    'Cinzel': ['Cinzel-500', 'Cinzel-700', 'Cinzel-900'],
    'Cinzel Decorative': [
      'CinzelDecorative-400',
      'CinzelDecorative-700',
      'CinzelDecorative-900',
    ],
    'EB Garamond': ['EBGaramond-500', 'EBGaramond-700', 'EBGaramond-500i'],
    'Cormorant Garamond': [
      'CormorantGaramond-500',
      'CormorantGaramond-700',
      'CormorantGaramond-500i',
    ],
  };
  for (final MapEntry(key: familia, value: ficheros) in familias.entries) {
    final letra = FontLoader(familia);
    for (final f in ficheros) {
      final bytes = File('assets/fonts/$f.ttf').readAsBytesSync();
      letra.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await letra.load();
  }
}

void main() {
  setUpAll(cargarLetras);

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'AppRol',
      packageName: 'com.grevenil.approl',
      version: '0.1.0',
      buildNumber: '50',
      buildSignature: '',
    );
  });

  group('Ajustes', () {
    test('por defecto: tema del móvil y pantalla encendida', () async {
      final a = await ajustesCon({});
      expect(a.tema, ModoTema.sistema);
      expect(a.pantallaEncendida, isTrue);
      expect(a.estilo(Brightness.light), pergamino);
      expect(a.estilo(Brightness.dark), grimorio);
    });

    test('un tema fijo manda sobre el del móvil', () async {
      final a = await ajustesCon({});
      a.tema = ModoTema.oscuro;
      expect(a.estilo(Brightness.light), grimorio);
      a.tema = ModoTema.claro;
      expect(a.estilo(Brightness.dark), pergamino);
    });

    test('lo elegido se guarda y se recupera al volver a abrir', () async {
      final a = await ajustesCon({});
      a.tema = ModoTema.oscuro;
      a.pantallaEncendida = false;
      final otra = await Ajustes.cargar();
      expect(otra.tema, ModoTema.oscuro);
      expect(otra.pantallaEncendida, isFalse);
    });

    test('un valor guardado que no se entiende no rompe nada', () async {
      final a = await ajustesCon({'tema': 'fucsia'});
      expect(a.tema, ModoTema.sistema);
    });
  });

  group('Actualizaciones', () {
    test('lee la versión y el número de la etiqueta', () {
      final r = Release.fromGitHub(publicada('v0.1.0-57'))!;
      expect(r.name, '0.1.0');
      expect(r.build, 57);
      expect(r.apkUrl, 'https://example.com/v0.1.0-57/AppRol.apk');
    });

    test('sin APK o con otra etiqueta no hay versión', () {
      expect(Release.fromGitHub(publicada('v0.1.0-57', apk: false)), isNull);
      expect(Release.fromGitHub(publicada('ultima')), isNull);
    });

    test('avisa solo si el número publicado es mayor', () async {
      final nueva = updaterCon(publicada('v0.1.0-57'));
      await nueva.check();
      expect(nueva.available?.build, 57);

      final igual = updaterCon(publicada('v0.1.0-50'));
      await igual.check();
      expect(igual.available, isNull);
      expect(igual.checkFailed, isFalse);
    });

    test('sin ninguna publicada (404) no es un fallo', () async {
      final u = updaterCon({'message': 'Not Found'}, codigo: 404);
      await u.check();
      expect(u.available, isNull);
      expect(u.checkFailed, isFalse);
    });

    test('si GitHub falla, se dice', () async {
      final u = updaterCon({}, codigo: 500);
      await u.check();
      expect(u.checkFailed, isTrue);
    });
  });

  test('Según el personaje: el tema de su clase', () async {
    final a = await ajustesCon({});
    a.temaFijo = segunPersonaje;
    expect(a.estilo(Brightness.light, clase: 'Bardo').nombre, 'Bardo');
    // Sin clase conocida, como el móvil.
    expect(a.estilo(Brightness.dark).id, grimorio.id);
    expect(temasDeClase.map((t) => t.nombre), clasesDeLaHoja);
  });

  group('La app', () {
    for (final e in temas) {
      for (final pantalla in const [Size(320, 568), Size(375, 812)]) {
        testWidgets(
          '${e.nombre} en ${pantalla.width.round()}x${pantalla.height.round()}: '
          'las cinco secciones se pintan sin desbordarse',
          (tester) async {
            await montar(tester, e, await ajustesCon({}), pantalla: pantalla);
            for (final s in secciones) {
              await tester.tap(find.bySemanticsLabel(s.rotulo));
              await tester.pump();
              expect(tester.takeException(), isNull, reason: s.rotulo);
            }
          },
        );
      }
    }

    testWidgets('la barra cambia de sección', (tester) async {
      await montar(tester, pergamino, await ajustesCon({}));
      expect(find.text('Espacios de conjuro').hitTestable(), findsNothing);
      await tester.tap(find.bySemanticsLabel('Conjuros'));
      await tester.pump();
      expect(find.text('Espacios de conjuro').hitTestable(), findsOneWidget);
    });

    testWidgets('Conjuros: gastar un espacio, lanzar y descansar', (
      tester,
    ) async {
      final partida = await montar(tester, pergamino, await ajustesCon({}));
      await tester.tap(find.bySemanticsLabel('Conjuros'));
      await tester.pump();
      // El ejemplo trae a Mamacita con 4 espacios de nivel 1 y uno gastado.
      expect(find.text('3/4'), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel('Gastar un espacio de nivel 1').first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('2/4'), findsOneWidget);

      // Lanzar un conjuro de nivel 1 gasta otro.
      await tester.scrollUntilVisible(
        find.text('Hechizar persona'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Hechizar persona'));
      await tester.pump();
      await tester.tap(find.text('Hechizar persona'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.bySemanticsLabel('Lanzar'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Lanzar'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(partida.ranurasDe('Mamacita').first.libres, 1);

      partida.descansoLargo('Mamacita');
      await tester.pump(const Duration(milliseconds: 400));
      expect(partida.ranurasDe('Mamacita').every((r) => r.usadas == 0), isTrue);
      // Que el aviso de abajo se vaya antes de acabar.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Ficha: los puntos de golpe y las salvaciones contra muerte', (
      tester,
    ) async {
      final partida = await montar(
        tester,
        grimorio,
        await ajustesCon({}),
        pantalla: const Size(320, 568),
      );
      await tester.tap(find.bySemanticsLabel('Ficha'));
      await tester.pump();
      // La CA «15+1»: la suma grande y lo escrito, pequeño, debajo.
      expect(find.text('16'), findsOneWidget);
      expect(find.text('15 +1'), findsOneWidget);
      // Sin puntos actuales apuntados, se parte de los máximos (63).
      await tester.tap(find.bySemanticsLabel('Quitar un punto de golpe'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(partida.dato('Mamacita', pgActuales), '62');
      // El corazón cuenta de 63 a 62: hay que dejarle acabar.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('62'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.bySemanticsLabel('Fallos contra muerte: 2'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.bySemanticsLabel('Fallos contra muerte: 2'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(partida.contador('Mamacita', fallosMuerte), 2);
      // Tocar la que ya está encendida la apaga.
      await tester.tap(find.bySemanticsLabel('Fallos contra muerte: 2'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(partida.contador('Mamacita', fallosMuerte), 1);

      // Las otras pestañas se pintan sin desbordarse.
      for (final pestana in ['Atributos', 'Perfil', 'Rasgos', 'Combate']) {
        await tester.tap(find.bySemanticsLabel(pestana));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: pestana);
      }
    });

    testWidgets('Notas: las del personaje y las del grupo', (tester) async {
      final partida = await montar(tester, pergamino, await ajustesCon({}));
      await tester.tap(find.bySemanticsLabel('Notas'));
      await tester.pump();
      expect(find.text('El amuleto del obispo'), findsOneWidget);
      expect(find.text('Quién nos debe qué'), findsNothing);
      await tester.tap(find.bySemanticsLabel(RegExp('^Del grupo')));
      await tester.pump();
      expect(find.text('Quién nos debe qué'), findsOneWidget);
      // Fijada va antes que la más nueva sin fijar.
      expect(
        partida.notasDe(Partida.grupo).map((n) => n.fijada).toList(),
        [true, true, false],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Ajustes: cambiar el tema y la pantalla encendida', (
      tester,
    ) async {
      final ajustes = await ajustesCon({});
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: AjustesPage(
            ajustes: ajustes,
            updater: updaterCon(null),
            partida: partidaDeEjemploEnMemoria(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      // Los temas van plegados: se abre la hoja y se elige.
      await tester.tap(find.bySemanticsLabel(RegExp('^Cambiar el tema')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('^Tema Grimorio')));
      await tester.pumpAndSettle();
      expect(ajustes.temaFijo, grimorio.id);
      expect(find.bySemanticsLabel(RegExp('^Tema Grimorio')), findsNothing); // se cierra

      // La versión queda abajo del todo: hay que bajar hasta verla.
      await tester.scrollUntilVisible(
        find.text('Versión 0.1.0 (50)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Versión 0.1.0 (50)'), findsOneWidget);

      // Con más opciones encima, el interruptor queda fuera de la vista.
      await tester.ensureVisible(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(ajustes.pantallaEncendida, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Objetos: pestañas, desplegar una tarjeta y sumar uno', (
      tester,
    ) async {
      final partida = await montar(tester, pergamino, await ajustesCon({}));
      // Se abre en Equipado: el estoque sí, las antorchas no.
      expect(find.text('Estoque'), findsOneWidget);
      expect(find.text('Antorchas'), findsNothing);

      await tester.tap(find.bySemanticsLabel(RegExp('^Mochila, ')));
      await tester.pump();
      expect(find.text('Antorchas'), findsOneWidget);
      expect(find.text('×10'), findsOneWidget);

      // Un toque la despliega y salen los botones.
      await tester.tap(find.text('Antorchas'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('+1'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('×11'), findsOneWidget);
      expect(
        partida.objetos.firstWhere((o) => o.nombre == 'Antorchas').cantidad,
        11,
      );

      // Equiparla la saca de la mochila: es la misma lista filtrada.
      await tester.tap(find.bySemanticsLabel('Equipar'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Antorchas'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin personajes se ofrece crear uno o cargar el ejemplo', (
      tester,
    ) async {
      final partida = await montar(
        tester,
        grimorio,
        await ajustesCon({}),
        partida: Partida(AlmacenMemoria()),
      );
      expect(find.text('Aún no hay nadie'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Cargar datos de ejemplo'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(partida.actual?.nombre, 'Mamacita');
      expect(find.text('Estoque'), findsOneWidget);
    });
  });
}
