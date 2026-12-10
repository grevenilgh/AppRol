import 'dart:io';

import 'package:approl/datos/compendio.dart';
import 'package:approl/iconos_compendio.dart';
import 'package:approl/iconos_datos.dart';
import 'package:flutter_test/flutter_test.dart';

// Que todo lo del Libro tenga un icono, que exista, y que los nombres lleven
// el suyo (el lobo, la ballesta, las botas…) sin confundirse.

final compendio = Compendio.deJson(
  File('assets/compendio/srd51.json').readAsStringSync(),
);

void main() {
  test('todo el Libro tiene un icono que existe', () {
    final usados = <String>{
      for (final c in compendio.criaturas) dibujoDeCriatura(c.nombre, c.tipo),
      for (final a in compendio.armas)
        dibujoDeArma(a.nombre, aDistancia: a.aDistancia),
      for (final a in compendio.armaduras) dibujoDeArmadura(a.nombre),
      for (final o in compendio.objetosMagicos)
        dibujoDeObjetoMagico(o.nombre, o.tipo),
    };
    expect(usados.where((i) => !trazadosDeIconos.containsKey(i)), isEmpty);
  });

  test('cada cosa lleva el suyo', () {
    String cr(String n) => dibujoDeCriatura(n, compendio.criatura(n)!.tipo);
    expect(cr('Lobo'), 'lorc-wolf-head');
    expect(cr('Lobo terrible'), 'lorc-wolf-head');
    expect(cr('Águila gigante'), 'delapouite-eagle-head'); // no un gigante
    expect(cr('Araña gigante'), 'lorc-angular-spider');
    expect(cr('Oso pardo'), 'delapouite-bear-head');
    expect(cr('Balor'), 'delapouite-devil-mask'); // por su tipo
    expect(dibujoDeArma('Ballesta de mano'), 'carl-olsen-crossbow');
    expect(dibujoDeArma('Hacha de mano'), 'lorc-battle-axe');
    expect(dibujoDeArma('Hacha de guerra'), 'delapouite-war-axe');
    expect(dibujoDeArmadura('Cuero tachonado'), 'lorc-leather-vest');
    expect(dibujoDeArmadura('Cota de malla'), 'lorc-mail-shirt');
    expect(
      dibujoDeObjetoMagico('Capa de protección', 'Objeto maravilloso'),
      'delapouite-cape',
    );
    expect(
      dibujoDeObjetoMagico('Botas aladas', 'Objeto maravilloso'),
      'lorc-leather-boot',
    );
    expect(
      dibujoDeObjetoMagico('Anillo de estrellas fugaces', 'Anillo'),
      'delapouite-ring',
    );
    // En la mochila: por el nombre si dice algo; si no, null (vale el tipo).
    expect(dibujoDeObjetoPorNombre('Botas Aladas', 'magico'), 'lorc-leather-boot');
    expect(dibujoDeObjetoPorNombre('Daga', 'arma'), 'lorc-plain-dagger');
    expect(dibujoDeObjetoPorNombre('Raciones', 'consumible'), isNull);
  });
}
