import 'dart:math';

import 'package:approl/dados/poliedros.dart';
import 'package:approl/dados/tirada.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('La fórmula', () {
    test('se escribe como en la mesa', () {
      const f = Formula(dados: {8: 4}, modificador: 2);
      expect(f.texto, '4d8 + 2');
      expect(
        const Formula(dados: {20: 1, 4: 1}, modificador: -1).texto,
        '1d4 + 1d20 − 1',
      );
      expect(const Formula().texto, 'Elige los dados');
    });

    test('añadir y quitar dados', () {
      var f = const Formula().mas(6).mas(6).mas(20);
      expect(f.cuantos(6), 2);
      expect(f.total, 3);
      f = f.menos(6).menos(6).menos(6);
      expect(f.cuantos(6), 0);
      expect(f.dados.containsKey(6), isFalse);
    });

    test('no caben más dados de los que entran en la bandeja', () {
      var f = const Formula();
      for (var i = 0; i < 40; i++) {
        f = f.mas(6);
      }
      expect(f.total, maxDados);
    });

    test('ventaja sin d20 lo añade; pulsarla otra vez la quita', () {
      var f = const Formula().conModo(Modo.ventaja);
      expect(f.cuantos(20), 1);
      expect(f.modo, Modo.ventaja);
      f = f.conModo(Modo.ventaja);
      expect(f.modo, Modo.normal);
      // De ventaja a desventaja, directo.
      f = f.conModo(Modo.ventaja).conModo(Modo.desventaja);
      expect(f.modo, Modo.desventaja);
    });

    test('al quitar el último d20 se va la ventaja', () {
      final f = const Formula(dados: {20: 1, 6: 1}, modo: Modo.ventaja)
          .menos(20);
      expect(f.modo, Modo.normal);
    });

    test('se guarda y se recupera', () {
      const f = Formula(dados: {6: 8}, modificador: 3, modo: Modo.normal);
      final g = Formula.deJson(f.aJson());
      expect(g.texto, f.texto);
      // Lo que no se entiende no rompe nada.
      expect(Formula.deJson({'dados': {'7': 2, 'x': 1}, 'mod': 'a'}).vacia,
          isTrue);
    });
  });

  group('Tirar', () {
    test('cada dado sale entre 1 y sus caras, y el total suma', () {
      final azar = Random(1);
      const f = Formula(dados: {4: 2, 6: 2, 8: 2, 10: 1, 12: 1, 100: 1},
          modificador: 5);
      for (var i = 0; i < 300; i++) {
        final r = f.tirar(azar);
        expect(r.dados.length, 9);
        for (final d in r.dados) {
          expect(d.valor, inInclusiveRange(1, d.caras));
        }
        expect(r.total, r.dados.fold<int>(0, (a, d) => a + d.valor) + 5);
      }
    });

    test('salen todos los valores, también el 1 y el máximo', () {
      final azar = Random(7);
      for (final caras in dadosDeRol) {
        final vistos = <int>{};
        final f = Formula(dados: {caras: 1});
        for (var i = 0; i < caras * 60; i++) {
          vistos.add(f.tirar(azar).dados.single.valor);
        }
        expect(vistos.length, caras, reason: 'd$caras');
      }
    });

    test('con ventaja se tiran dos d20 y vale el mayor', () {
      final azar = Random(3);
      const f = Formula(dados: {20: 1}, modificador: 2, modo: Modo.ventaja);
      for (var i = 0; i < 200; i++) {
        final r = f.tirar(azar);
        expect(r.dados.length, 2);
        expect(r.dados.where((d) => d.cuenta).length, 1);
        final mayor = r.dados.map((d) => d.valor).reduce(max);
        expect(r.total, mayor + 2);
      }
    });

    test('con desventaja vale el menor, y solo afecta a los d20', () {
      final azar = Random(4);
      const f = Formula(dados: {20: 1, 6: 2}, modo: Modo.desventaja);
      for (var i = 0; i < 200; i++) {
        final r = f.tirar(azar);
        final d20 = r.dados.where((d) => d.caras == 20).toList();
        final d6 = r.dados.where((d) => d.caras == 6).toList();
        expect(d20.length, 2);
        expect(d6.length, 2);
        expect(d6.every((d) => d.cuenta), isTrue);
        final menor = d20.map((d) => d.valor).reduce(min);
        expect(r.total, menor + d6[0].valor + d6[1].valor);
      }
    });

    test('el desglose pone entre paréntesis el d20 descartado', () {
      final r = Resultado(
        const Formula(dados: {20: 1}, modificador: 3, modo: Modo.ventaja),
        const [DadoTirado(20, 17), DadoTirado(20, 4, cuenta: false)],
      );
      expect(r.desglose, '17 + (4)  + 3');
      expect(r.total, 20);
    });

    test('crítico y pifia: solo con un único d20 que cuente', () {
      Resultado con(List<DadoTirado> dados) =>
          Resultado(const Formula(dados: {20: 1}), dados);
      expect(con(const [DadoTirado(20, 20)]).critico, isTrue);
      expect(con(const [DadoTirado(20, 1)]).pifia, isTrue);
      // Con ventaja, cuenta el que vale.
      final ventaja = con(
        const [DadoTirado(20, 20), DadoTirado(20, 1, cuenta: false)],
      );
      expect(ventaja.critico, isTrue);
      expect(ventaja.pifia, isFalse);
      // Dos d20 que cuentan: no hay «el» crítico.
      expect(
        con(const [DadoTirado(20, 20), DadoTirado(20, 20)]).critico,
        isFalse,
      );
      // Un 20 en un d100 o un 1 en un d6 no son nada.
      expect(con(const [DadoTirado(100, 20)]).critico, isFalse);
      expect(con(const [DadoTirado(6, 1)]).pifia, isFalse);
    });
  });

  group('Los dados en 3D', () {
    const esperado = {4: (4, 4), 6: (8, 6), 8: (6, 8), 10: (12, 10), 12: (20, 12), 20: (12, 20)};

    test('cada dado tiene sus vértices y sus caras', () {
      for (final e in esperado.entries) {
        final p = Poliedro.de(e.key);
        expect(p.vertices.length, e.value.$1, reason: 'vértices del d${e.key}');
        expect(p.lados.length, e.value.$2, reason: 'caras del d${e.key}');
        // Euler: vértices − aristas + caras = 2.
        final aristas =
            p.lados.fold<int>(0, (a, c) => a + c.vertices.length) ~/ 2;
        expect(p.vertices.length - aristas + p.lados.length, 2);
      }
    });

    test('las caras miran hacia fuera y tienen los lados que tocan', () {
      const lados = {4: 3, 6: 4, 8: 3, 10: 4, 12: 5, 20: 3};
      for (final e in lados.entries) {
        final p = Poliedro.de(e.key);
        for (final c in p.lados) {
          expect(c.vertices.length, e.value, reason: 'd${e.key}');
          expect(c.normal.dot(c.centro), greaterThan(0));
          expect(c.normal.largo, closeTo(1, 1e-9));
        }
      }
    });

    test('caiga como caiga, el número que sale queda mirando al frente', () {
      final azar = Random(5);
      for (final caras in esperado.keys) {
        final p = Poliedro.de(caras);
        for (var valor = 1; valor <= caras; valor++) {
          final giro = p.giroPara(valor, azar.nextDouble() * 2 * pi);
          final mira = giro.girar(p.direccionDe(valor));
          expect(mira.z, closeTo(1, 1e-9), reason: 'd$caras, valor $valor');
          // Y ningún otro mira más al frente que él.
          for (var otro = 1; otro <= caras; otro++) {
            if (otro == valor) continue;
            expect(
              giro.girar(p.direccionDe(otro)).z,
              lessThan(1 - 1e-6),
              reason: 'd$caras: el $otro tapa al $valor',
            );
          }
        }
      }
    });

    test('girar no deforma: las distancias se conservan', () {
      final giro = Giro.eje(const V3(1, 2, 3), 1.234) *
          Giro.de(const V3(0, 1, 0), const V3(1, 0, 1));
      const a = V3(0.3, -0.7, 0.2);
      const b = V3(-0.5, 0.1, 0.9);
      expect(
        (giro.girar(a) - giro.girar(b)).largo,
        closeTo((a - b).largo, 1e-9),
      );
      // Media vuelta exacta (direcciones opuestas) también funciona.
      final media = Giro.de(const V3(0, 0, 1), const V3(0, 0, -1));
      expect(media.girar(const V3(0, 0, 1)).z, closeTo(-1, 1e-9));
    });
  });
}
