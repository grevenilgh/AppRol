import 'dart:math';

import 'package:approl/dados/mesa.dart';
import 'package:approl/dados/poliedros.dart';
import 'package:approl/dados/tirada.dart';
import 'package:flutter_test/flutter_test.dart';

List<DadoFisico> dadosDe(List<int> caras) => [
  for (final c in caras)
    DadoFisico(Poliedro.de(c), DadoDeMesa(c).etiquetas),
];

/// Deja correr la física hasta que todo se para. Devuelve los segundos que
/// ha tardado, o falla si no se para nunca.
double hastaParar(Mesa mesa, {double tope = 20}) {
  var t = 0.0;
  while (mesa.paso(1 / 60)) {
    t += 1 / 60;
    if (t > tope) fail('Los dados no se paran en $tope segundos');
  }
  return t;
}

void main() {
  group('La física de la bandeja', () {
    test('un dado que gira como una peonza se para enseguida', () {
      final mesa = Mesa(azar: Random(3))
        ..medir(300, 420)
        ..poner(dadosDe([20]));
      // De pie en el suelo, sin avanzar, girando sobre sí mismo a seis
      // vueltas por segundo: antes se quedaba así varios segundos.
      mesa.dados.single
        ..dormido = false
        ..w = const V3(0, 0, 40);
      expect(hastaParar(mesa), lessThan(1.6));
    });

    test('tras lanzarlos, los dados acaban parándose y dentro de la caja', () {
      final mesa = Mesa(azar: Random(1))
        ..medir(300, 420)
        ..poner(dadosDe([4, 6, 8, 10, 12, 20, 20, 6]));
      for (var tirada = 0; tirada < 40; tirada++) {
        mesa.lanzar();
        expect(mesa.todosDormidos, isFalse);
        final t = hastaParar(mesa);
        expect(t, lessThan(12), reason: 'una tirada no puede eternizarse');
        for (final d in mesa.dados) {
          expect(d.x, inInclusiveRange(mesa.radio - 0.01, 300 - mesa.radio + 0.01));
          expect(d.y, inInclusiveRange(mesa.radio - 0.01, 420 - mesa.radio + 0.01));
          expect(d.z, 0);
          expect(d.valor, inInclusiveRange(1, d.poliedro.caras));
        }
      }
    });

    test('al pararse, la cara que cuenta queda bien plana hacia arriba', () {
      final mesa = Mesa(azar: Random(2))
        ..medir(300, 420)
        ..poner(dadosDe([4, 6, 8, 10, 12, 20]));
      for (var tirada = 0; tirada < 25; tirada++) {
        mesa.lanzar();
        hastaParar(mesa);
        for (final d in mesa.dados) {
          final arriba = d.giro.girar(d.poliedro.direccionDe(d.valor));
          expect(arriba.z, closeTo(1, 1e-6), reason: 'd${d.poliedro.caras}');
        }
      }
    });

    test('parados no se montan unos encima de otros', () {
      final mesa = Mesa(azar: Random(3))
        ..medir(300, 420)
        ..poner(dadosDe(List.filled(12, 6)));
      for (var tirada = 0; tirada < 15; tirada++) {
        mesa.lanzar();
        hastaParar(mesa);
        for (var i = 0; i < 12; i++) {
          for (var j = i + 1; j < 12; j++) {
            final a = mesa.dados[i];
            final b = mesa.dados[j];
            final dist = sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));
            expect(dist, greaterThan(mesa.radio * 1.7));
          }
        }
      }
    });

    test('el d6 no está cargado: las seis caras salen parecido', () {
      final mesa = Mesa(azar: Random(4))
        ..medir(300, 420)
        ..poner(dadosDe([6, 6, 6, 6]));
      final veces = List.filled(7, 0);
      for (var tirada = 0; tirada < 450; tirada++) {
        mesa.lanzar();
        hastaParar(mesa);
        for (final d in mesa.dados) {
          veces[d.valor]++;
        }
      }
      // 1800 dados: 300 por cara de media. Se deja un margen amplio.
      for (var cara = 1; cara <= 6; cara++) {
        expect(veces[cara], inInclusiveRange(230, 370), reason: 'cara $cara: $veces');
      }
    });

    test('en el d20 salen las veinte caras, también el 1 y el 20', () {
      final mesa = Mesa(azar: Random(5))
        ..medir(300, 420)
        ..poner(dadosDe([20, 20, 20, 20]));
      final vistas = <int>{};
      for (var tirada = 0; tirada < 250; tirada++) {
        mesa.lanzar();
        hastaParar(mesa);
        vistas.addAll(mesa.dados.map((d) => d.valor));
      }
      expect(vistas.length, 20);
    });

    test('el d4 y el d10 también se paran en un número válido', () {
      final mesa = Mesa(azar: Random(6))
        ..medir(300, 420)
        ..poner(dadosDe([4, 4, 10, 10]));
      final d4 = <int>{};
      final d10 = <int>{};
      for (var tirada = 0; tirada < 200; tirada++) {
        mesa.lanzar();
        hastaParar(mesa);
        d4.addAll(mesa.dados.take(2).map((d) => d.valor));
        d10.addAll(mesa.dados.skip(2).map((d) => d.valor));
      }
      expect(d4, {1, 2, 3, 4});
      expect(d10.length, 10);
    });
  });

  group('El sensor del móvil', () {
    test('quietos y con el móvil quieto, los dados no se mueven', () {
      final mesa = Mesa(azar: Random(7))
        ..medir(300, 420)
        ..poner(dadosDe([20, 6]));
      mesa.sentir(const V3(0.3, -0.2, 0.4), const V3(0, 5, 8));
      expect(mesa.todosDormidos, isTrue);
      expect(mesa.enTirada, isFalse);
      expect(mesa.paso(1 / 60), isFalse);
    });

    test('una sacudida los despierta, cuenta como tirada y luego se paran',
        () {
      final mesa = Mesa(azar: Random(8))
        ..medir(300, 420)
        ..poner(dadosDe([20, 6, 8]));
      // Medio segundo sacudiendo a derecha e izquierda.
      for (var i = 0; i < 30; i++) {
        mesa.sentir(V3(i.isEven ? 18 : -18, 6, 3), const V3(0, 0, 9.8));
        mesa.paso(1 / 60);
      }
      expect(mesa.enTirada, isTrue);
      expect(mesa.todosDormidos, isFalse);
      // Mientras se sacude no se duermen.
      // Se deja de sacudir: se paran.
      mesa.sentir(V3.zero, const V3(0, 0, 9.8));
      hastaParar(mesa);
      expect(mesa.todosDormidos, isTrue);
    });

    test('el dado se queda atrás cuando la mano tira hacia un lado', () {
      final mesa = Mesa(azar: Random(9))
        ..medir(400, 400)
        ..poner(dadosDe([6]));
      final d = mesa.dados.single
        ..x = 200
        ..y = 200;
      // La mano acelera el móvil a la derecha: el dado se va a la izquierda.
      for (var i = 0; i < 12; i++) {
        mesa.sentir(const V3(15, 0, 0), const V3(0, 0, 9.8));
        mesa.paso(1 / 60);
      }
      expect(d.x, lessThan(200));
    });

    test('con el móvil inclinado, los dados sueltos resbalan cuesta abajo',
        () {
      final mesa = Mesa(azar: Random(10))
        ..medir(400, 400)
        // Dos, que caben los dos en la fila de abajo.
        ..poner(dadosDe([6, 20]));
      mesa.lanzar();
      // El móvil de pie: la gravedad mira hacia arriba de la pantalla en el
      // sensor, así que en la pantalla los dados caen hacia abajo.
      for (var i = 0; i < 600 && !mesa.todosDormidos; i++) {
        mesa.sentir(V3.zero, const V3(0, 9.8, 0.5));
        mesa.paso(1 / 60);
      }
      for (final d in mesa.dados) {
        expect(d.y, greaterThan(200), reason: 'tendría que estar abajo');
      }
    });
  });

  group('Del dado a la tirada', () {
    test('un d100 son dos d10: decenas y unidades', () {
      const f = Formula(dados: {100: 1});
      expect(f.deMesa.map((d) => d.caras), [10, 10]);
      expect(f.deMesa.first.etiquetas.take(3), ['00', '10', '20']);
      expect(f.deMesa.last.etiquetas.take(3), ['0', '1', '2']);
      // Cara 8 de las decenas (70) y cara 4 de las unidades (3) = 73.
      expect(f.resultadoDe([8, 4]).total, 73);
      // 00 y 0 es el cien.
      expect(f.resultadoDe([1, 1]).total, 100);
      expect(f.resultadoDe([1, 2]).total, 1);
      expect(f.resultadoDe([10, 10]).total, 99);
    });

    test('con ventaja hay dos d20 y se apaga el que no vale', () {
      const f = Formula(dados: {20: 1, 6: 1}, modo: Modo.ventaja);
      // El orden de la mesa es el de siempre: d6 antes que d20.
      expect(f.deMesa.map((d) => d.caras), [6, 20, 20]);
      final r = f.resultadoDe([3, 5, 17]);
      expect(r.total, 20);
      expect(r.descartados, {1});
      expect(r.desglose, '3 + (5) + 17');
      final otra = f.resultadoDe([3, 17, 5]);
      expect(otra.descartados, {2});
    });

    test('sin ventaja ni d100, cada dado es un dado', () {
      const f = Formula(dados: {8: 4}, modificador: 2);
      expect(f.deMesa.length, 4);
      final r = f.resultadoDe([7, 3, 8, 1]);
      expect(r.total, 21);
      expect(r.descartados, isEmpty);
    });
  });
}
