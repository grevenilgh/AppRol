import 'dart:convert';
import 'dart:typed_data';

import 'package:approl/ajustes.dart';
import 'package:approl/dados/tirada.dart';
import 'package:approl/datos/partida.dart';
import 'package:approl/estilo.dart';
import 'package:approl/ficha_adornos.dart';
import 'package:approl/ficha_page.dart';
import 'package:approl/iconos.dart';
import 'package:approl/iconos_datos.dart';
import 'package:approl/piezas.dart';
import 'package:approl/tirar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_test.dart' show cargarLetras, montar;

// Las mejoras de estilo: iconos de rol, cabecera según la clase, retrato,
// corazón que se vacía con la vida y tirar los dados desde la ficha.

/// Un PNG de 1x1, para hacer de retrato.
final unPunto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmM'
  'IQAAAABJRU5ErkJggg==',
);

void main() {
  setUpAll(cargarLetras);

  group('Iconos de rol', () {
    test('cada tipo de objeto y cada escuela tiene su dibujo, y existe', () {
      for (final dibujo in [
        ...dibujoDeTipo.values,
        ...dibujoDeEscuela.values,
      ]) {
        expect(trazadosDeIconos.containsKey(dibujo), isTrue, reason: dibujo);
      }
      expect(dibujoDeTipo.length, 11);
      expect(dibujoDeEscuela.length, 9);
    });

    test('la clase se reconoce en lo que ponga la ficha', () {
      expect(dibujoDeClase('Bardo Lvl. 7'), 'lorc-lyre');
      expect(dibujoDeClase('Clériga 5'), 'lorc-holy-symbol');
      expect(dibujoDeClase('PÍCARO 3'), 'lorc-daggers');
      expect(dibujoDeClase('Bárbaro nivel 6'), 'lorc-battle-axe');
      // Con dos clases, la que se escribió primero.
      expect(dibujoDeClase('Guerrero 2 / Mago 5'), 'lorc-crossed-swords');
      // «Mago» no es cualquier palabra que lleve «mag» dentro.
      expect(dibujoDeClase('Imaginero'), isNull);
      expect(dibujoDeClase(''), isNull);
      for (final clase in [
        'Bardo',
        'Guerrero',
        'Mago',
        'Pícaro',
        'Clérigo',
        'Paladín',
        'Bárbaro',
        'Explorador',
        'Druida',
        'Monje',
        'Hechicero',
        'Brujo',
      ]) {
        final dibujo = dibujoDeClase(clase);
        expect(dibujo, isNotNull, reason: clase);
        expect(trazadosDeIconos.containsKey(dibujo), isTrue, reason: clase);
      }
    });
  });

  group('Tirar con un arma', () {
    test('se lee el ataque y el daño si están escritos como en la hoja', () {
      final daga = TiradaDeArma.de('+6 1d4+3')!;
      expect(daga.ataque, 6);
      expect(daga.dano.dados, {4: 1});
      expect(daga.dano.modificador, 3);

      final estoque = TiradaDeArma.de('+5 1d8 + 3 perforante')!;
      expect(estoque.ataque, 5);
      expect(estoque.dano.dados, {8: 1});
      expect(estoque.dano.modificador, 3);
      final mandoble = TiradaDeArma.de('+7, 2d6+4')!;
      expect(mandoble.ataque, 7);
      expect(mandoble.dano.dados, {6: 2});
      final llama = TiradaDeArma.de('+5 1d8+1d6+3')!;
      expect(llama.dano.dados, {8: 1, 6: 1});
      expect(TiradaDeArma.de('-1 d4')!.ataque, -1);
    });

    test('si el bonus dice otra cosa, no hay tirada: no se inventa', () {
      for (final bonus in [
        '+1  ataque  y CD conjuros',
        '+1 CA',
        '12+3',
        '+5 Destreza',
        '#ERROR!',
        '1d8+3', // falta el ataque
        '+5', // falta el daño
        '+5 1d7+3', // no hay dados de siete caras
        '',
      ]) {
        expect(TiradaDeArma.de(bonus), isNull, reason: bonus);
      }
    });
  });

  group('Retrato', () {
    Partida deEjemplo() =>
        Partida(AlmacenMemoria())..importar(partidaDeEjemplo());

    test('se pone, se cambia y se quita; cada uno el suyo', () {
      final p = deEjemplo();
      expect(p.fotoDe('Mamacita'), isNull);
      p.ponerFoto('Mamacita', unPunto);
      expect(p.fotoDe('mamacita'), unPunto);
      expect(p.fotoDe('Irles'), isNull);
      p.ponerFoto('Mamacita', Uint8List.fromList([1, 2, 3]));
      expect(p.fotoDe('Mamacita'), [1, 2, 3]);
      expect((p.otras['FOTOS'] as List).length, 1);
      p.ponerFoto('Mamacita', null);
      expect(p.fotoDe('Mamacita'), isNull);
      expect(p.otras['FOTOS'], isEmpty);
    });

    test('entra en la copia, sigue al renombrar y no impide borrar', () async {
      final almacen = AlmacenMemoria();
      final p = Partida(almacen)
        ..importar({
          'PERSONAJES': [
            {'Nombre': 'Ana'},
            {'Nombre': 'Luis'},
          ],
        });
      p.ponerFoto('Ana', unPunto);
      p.guardarPersonaje(p.porNombre('Ana'), nombre: 'Anita', tipo: 'personaje');
      expect(p.fotoDe('Anita'), unPunto);
      expect(p.fotoDe('Ana'), isNull);
      await p.guardarYa();
      final otra = await Partida.cargar(almacen);
      expect(otra.fotoDe('Anita'), unPunto);
      // Quien solo tiene retrato se puede borrar, y el retrato se va con él.
      expect(otra.borrarPersonaje(otra.porNombre('Anita')!), isTrue);
      expect(otra.otras['FOTOS'], isEmpty);
    });
  });

  group('En la ficha', () {
    Future<Ajustes> ajustes() async {
      SharedPreferences.setMockInitialValues({});
      return Ajustes.cargar();
    }

    testWidgets('el corazón se vacía con la vida que queda', (tester) async {
      final partida = await montar(tester, grimorio, await ajustes());
      await tester.tap(find.bySemanticsLabel('Ficha'));
      await tester.pump();
      double nivel() => tester
          .widgetList<Corazon>(find.byType(Corazon))
          .firstWhere((c) => c.size == 84)
          .nivel;
      // Sin puntos actuales apuntados, entero.
      expect(nivel(), 1);
      // El ejemplo tiene 63 de máximo: con 21 queda un tercio.
      partida.ponerContador('Mamacita', 'Puntos de golpe actuales', 21);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(nivel(), closeTo(1 / 3, 0.001));
      partida.ponerContador('Mamacita', 'Puntos de golpe actuales', 0);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(nivel(), 0);
      // Con más vida que el máximo no se sale del corazón.
      partida.ponerContador('Mamacita', 'Puntos de golpe actuales', 90);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(nivel(), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la cabecera lleva el emblema de la clase y el retrato', (
      tester,
    ) async {
      final partida = await montar(
        tester,
        pergamino,
        await ajustes(),
        pantalla: const Size(320, 568),
      );
      await tester.tap(find.bySemanticsLabel('Ficha'));
      await tester.pump();
      // Mamacita es barda: la lira, grande al fondo y pequeña junto al texto.
      expect(
        tester
            .widgetList<IconoRol>(find.byType(IconoRol))
            .where((i) => i.nombre == 'lorc-lyre')
            .length,
        2,
      );
      // Sin foto, la silueta; con foto, la foto.
      expect(find.byType(Image), findsNothing);
      partida.ponerFoto('Mamacita', unPunto);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(Image).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tocar el dado de una habilidad pide la tirada a Dados', (
      tester,
    ) async {
      final partida = Partida(AlmacenMemoria())..importar(partidaDeEjemplo());
      partida.ponerDato(
        'Mamacita',
        'Habilidades',
        'Sigilo (Des)',
        '+6 · competente; +1 capa',
      );
      Formula? pedida;
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => Tema(estilo: pergamino, child: child!),
          home: Scaffold(
            body: FichaPage(
              partida: partida,
              engranaje: const SizedBox(),
              alTirar: (f) => pedida = f,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.bySemanticsLabel('Atributos'));
      await tester.pump();
      final dado = find.bySemanticsLabel('Tirar Sigilo (Des)');
      await tester.scrollUntilVisible(
        dado,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(dado);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      // Lo escrito es «+6 · competente» y «+1 capa»: la tirada es 1d20 + 7.
      expect(find.text('1d20 + 7'), findsOneWidget);
      // El modificador se puede cambiar antes de tirar.
      await tester.tap(find.bySemanticsLabel('Modificador más uno'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Modificador más uno'));
      await tester.pump();
      expect(find.text('1d20 + 9'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Modificador menos uno'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Ventaja'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(pedida?.dados, {20: 1});
      expect(pedida?.modificador, 8);
      expect(pedida?.modo, Modo.ventaja);
      expect(tester.takeException(), isNull);
    });
  });
}
