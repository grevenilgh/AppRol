import 'dart:io';

import 'package:approl/datos/compendio.dart';
import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:flutter_test/flutter_test.dart';

// El compendio del SRD 5.1 (el que va en la app) y las restricciones para
// añadir cosas a un personaje.

final compendio = Compendio.deJson(
  File('assets/compendio/srd51.json').readAsStringSync(),
);

Partida bardo() {
  final p = Partida(AlmacenMemoria())
    ..importar({
      'PERSONAJES': [
        {'Nombre': 'Mamacita'},
      ],
    });
  void d(String b, String c, String v) => p.ponerDato('Mamacita', b, c, v);
  d('Identidad', 'Clase y nivel', 'Bardo Lvl. 7');
  d('Atributos', 'Fuerza', '8');
  d('Atributos', 'Destreza', '16');
  d(
    'Competencias e idiomas',
    'Armas',
    'simples, ballestas de mano, espadas largas, estoques, espadas cortas',
  );
  d('Competencias e idiomas', 'Armaduras', 'Armadura ligera');
  return p;
}

void main() {
  test('el compendio trae todo el SRD 5.1', () {
    expect(compendio.armas, hasLength(37));
    expect(compendio.armaduras, hasLength(13));
    expect(compendio.conjuros, hasLength(319));
    expect(compendio.criaturas.length, greaterThan(300));
    final lobo = compendio.criatura('Lobo')!;
    expect(
      (lobo.ca, lobo.pg, lobo.dadosPG, lobo.nd),
      ('13', '11', '2d8+2', 0.25),
    );
    final mordisco = lobo.acciones.single;
    expect(
      (mordisco.bonificador, mordisco.dano, mordisco.cd),
      ('+4', '2d4+2', '11'),
    );
    expect(lobo.invocableCon, contains('Conjurar animales'));
  });

  test('los conjuros: de su clase y de un nivel que pueda lanzar', () {
    final perfil = Perfil(bardo(), 'Mamacita');
    expect(perfil.clases, ['Bardo']);
    expect(perfil.nivelMaximoDeConjuro, 4); // bardo de nivel 7
    Iterable<String> avisos(String n) => perfil
        .avisosDeConjuro(compendio.conjuros.firstWhere((c) => c.nombre == n))
        .map((a) => a.texto);
    expect(avisos('Curar heridas'), isEmpty);
    expect(avisos('Bola de fuego').single, contains('No es de su clase'));
    expect(avisos('Cono de frío'), isNotEmpty);
  });

  test('las armas: competencia y su ataque y daño como en la hoja', () {
    final perfil = Perfil(bardo(), 'Mamacita');
    Arma arma(String n) => compendio.armas.firstWhere((a) => a.nombre == n);
    expect(perfil.competenteCon(arma('Estoque')), isTrue); // «estoques»
    expect(perfil.competenteCon(arma('Daga')), isTrue); // «simples»
    expect(perfil.competenteCon(arma('Hacha a dos manos')), isFalse);
    // Sutil: usa la Destreza (+3) y suma la competencia (+3).
    expect(perfil.bonusDeArma(arma('Estoque'), competente: true), '+6 1d8+3');
    // A dos manos de Fuerza (−1), sin competencia.
    expect(
      perfil.bonusDeArma(arma('Hacha a dos manos'), competente: false),
      '-1 1d12-1',
    );
  });

  test('las armaduras: competencia y fuerza mínima', () {
    final perfil = Perfil(bardo(), 'Mamacita');
    Armadura a(String n) =>
        compendio.armaduras.firstWhere((x) => x.nombre == n);
    expect(perfil.avisosDeArmadura(a('Cuero tachonado')), isEmpty);
    final placas = perfil
        .avisosDeArmadura(a('Armadura de placas'))
        .map((x) => x.texto);
    expect(placas.length, 3); // no competente, Fuerza 15 y sigilo
  });

  test('invocar: hace falta el conjuro, y la invocación lleva sus PG', () {
    final p = bardo();
    final perfil = Perfil(p, 'Mamacita');
    final lobo = compendio.criatura('Lobo')!;
    expect(perfil.puedeInvocar(lobo).conjuro, isNull);
    p.darConjuro(
      'Mamacita',
      compendio.conjuros.firstWhere((c) => c.nombre == 'Conjurar animales'),
    );
    expect(
      Perfil(p, 'Mamacita').puedeInvocar(lobo).conjuro,
      'Conjurar animales',
    );
    p.invocar('Mamacita', 'Lobo', 'Conjurar animales', 11);
    final f = p.invocacionesDe('Mamacita').single;
    p.pgDeInvocacion(f, -5);
    expect(f['PG'], 6);
    p.pgDeInvocacion(f, 20);
    expect(f['PG'], 11); // no pasa de su máximo
    p.despedir(f);
    expect(p.invocacionesDe('Mamacita'), isEmpty);
  });

  test('enlazar sus conjuros con los oficiales, sin inventar parejas', () {
    final p = bardo();
    p.conjuros.addAll([
      Conjuro(
        personaje: 'Mamacita',
        nombre: 'Bola de Fuego',
        nivel: 3,
        preparado: true,
      ),
      Conjuro(
        personaje: 'Mamacita',
        nombre: 'Risa Horrible de Tasha',
        nivel: 1,
      ),
      // No están en el SRD: no deben acabar en otro que se parezca.
      Conjuro(
        personaje: 'Mamacita',
        nombre: 'Tronada',
        nombreEN: 'Thunderclap',
      ),
      Conjuro(personaje: 'Mamacita', nombre: 'Susurros Discordantes', nivel: 1),
    ]);
    final enlaces = enlacesDeConjuros(p, 'Mamacita', compendio);
    expect(
      {for (final e in enlaces) e.suyo.nombre: e.oficial?.nombre},
      {
        'Bola de Fuego': 'Bola de fuego',
        'Risa Horrible de Tasha': 'Risa horrible',
        'Tronada': null,
        'Susurros Discordantes': null,
      },
    );
    p.enlazarConjuros([
      for (final e in enlaces)
        if (e.oficial != null) (e.suyo, e.oficial!),
    ]);
    final bola = p.conjurosDe('Mamacita').firstWhere((c) => c.nivel == 3);
    expect(bola.nombre, 'Bola de fuego');
    expect(bola.preparado, isTrue); // lo suyo se queda
    expect(bola.descripcion, contains('8d6'));
    expect(
      enlacesDeConjuros(p, 'Mamacita', compendio).where((e) => e.yaEsta),
      hasLength(2),
    );
  });
}
