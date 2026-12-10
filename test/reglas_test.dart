import 'package:approl/datos/partida.dart';
import 'package:approl/datos/reglas.dart';
import 'package:flutter_test/flutter_test.dart';

// Las cuentas de la ficha (SRD 5.1). Los números son los de Mamacita, la
// bardo de nivel 7 del usuario: sus cuentas tienen que cuadrar con su hoja.

Partida mamacita() {
  final p = Partida(AlmacenMemoria())
    ..importar({
      'PERSONAJES': [
        {'Nombre': 'Mamacita'},
      ],
    });
  void d(String b, String c, String v) => p.ponerDato('Mamacita', b, c, v);
  d('Identidad', 'Clase y nivel', 'Bardo Lvl. 7');
  d('Atributos', 'Fuerza', '8 (-1)');
  d('Atributos', 'Destreza', '16 (+3)');
  d('Atributos', 'Constitución', '10 (+0)');
  d('Atributos', 'Inteligencia', '15 (+2)');
  d('Atributos', 'Sabiduría', '14 (+2)');
  d('Atributos', 'Carisma', '17 (+3)');
  d('Tiradas de salvación', 'Destreza', '+6  · competente;+1 capa');
  d('Tiradas de salvación', 'Inteligencia', '2;+1 capa');
  d('Habilidades', 'Percepción (Sab)', '+5 · competente; +3');
  d('Habilidades', 'Acrobacias (Des)', '3;+1');
  d('Conjuros', 'Aptitud mágica', 'CAR');
  return p;
}

void main() {
  test('el modificador redondea hacia abajo, también en negativo', () {
    expect(modificador(10), 0);
    expect(modificador(11), 0);
    expect(modificador(8), -1);
    expect(modificador(9), -1);
    expect(modificador(1), -5);
    expect(modificador(17), 3);
    expect(modificador(20), 5);
  });

  test('la competencia sale del nivel', () {
    expect([1, 4, 5, 8, 9, 13, 17, 20].map(competenciaPorNivel), [
      2,
      2,
      3,
      3,
      4,
      5,
      6,
      6,
    ]);
    expect(nivelDe('Bardo Lvl. 7'), 7);
    expect(nivelDe('Guerrero 3 / Mago 2'), 5);
    expect(nivelDe('Bardo'), isNull);
  });

  test('las cuentas de Mamacita cuadran con su hoja', () {
    final r = Reglas(mamacita(), 'Mamacita');
    expect(r.competencia, 3);
    expect(r.mod('Destreza'), 3);
    final des = r.salvacion('Destreza');
    expect(
      (des.valor, des.competente, des.extra, des.noCuadra),
      (6, true, '+1 capa', false),
    );
    expect(r.salvacion('Inteligencia').valor, 2);
    expect(r.salvacion('Fuerza').valor, -1); // sin apuntar: sale igual
    expect(r.habilidad('Percepción (Sab)').valor, 5);
    expect(r.habilidad('Acrobacias (Des)').extra, '+1');
    expect(r.iniciativa, 3);
    expect(r.percepcionPasiva, 15);
    expect(r.cdConjuros, 14);
    expect(r.ataqueConjuros, 6);
  });

  test('la pericia dobla la competencia y se guarda como «pericia»', () {
    final p = mamacita()
      ..ponerDato(
        'Mamacita',
        'Habilidades',
        'Persuasión (Car)',
        '+9 · pericia',
      );
    final t = Reglas(p, 'Mamacita').habilidad('Persuasión (Car)');
    expect(
      (t.pericia, t.competente, t.valor, t.noCuadra),
      (true, true, 9, false),
    );
    expect(t.texto(), '+9 · pericia');
  });

  test('si lo escrito no cuadra se avisa, salvo que esté fijado a mano', () {
    final p = mamacita()
      ..ponerDato(
        'Mamacita',
        'Tiradas de salvación',
        'Carisma',
        '+4 · competente',
      );
    final r = Reglas(p, 'Mamacita');
    expect(r.salvacion('Carisma').noCuadra, isTrue);
    expect(r.salvacion('Carisma').valor, 6); // manda la cuenta
    p.ponerDato(
      'Mamacita',
      'Tiradas de salvación',
      'Carisma',
      '+4 · competente;fijo',
    );
    final fija = Reglas(p, 'Mamacita').salvacion('Carisma');
    expect((fija.fija, fija.noCuadra, fija.valor), (true, false, 4));
    expect(fija.texto(), '+4 · competente;fijo');
  });

  test('subir la Destreza cambia todo lo que sale de ella', () {
    final p = mamacita()..ponerDato('Mamacita', 'Atributos', 'Destreza', '18');
    final r = Reglas(p, 'Mamacita');
    expect(r.iniciativa, 4);
    expect(r.salvacion('Destreza').valor, 7);
    expect(r.habilidad('Sigilo (Des)').valor, 4);
  });
}
