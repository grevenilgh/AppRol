import 'dart:convert';
import 'dart:typed_data';

import 'package:approl/datos/ficha_pdf.dart';
import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

// El lector de la hoja rellenable en PDF. Los casos de los rasgos y de los
// conjuros son los de la app web (copiados de la ficha real del usuario).

/// Escapa una cadena para meterla en un PDF entre paréntesis.
String _cad(String s) => s
    .replaceAll(r'\', r'\\')
    .replaceAll('(', r'\(')
    .replaceAll(')', r'\)')
    .replaceAll('\n', r'\n');

/// Un objeto de campo de formulario, como los escribe Acrobat.
String _campo(int n, String nombre, String valor) =>
    '$n 0 obj\n<< /FT /Tx /T (${_cad(nombre)}) /V (${_cad(valor)}) '
    '/Type /Annot /Subtype /Widget >>\nendobj\n';

String _casilla(int n, String nombre, bool marcada) =>
    '$n 0 obj\n<< /FT /Btn /T (${_cad(nombre)}) /V /${marcada ? 'Yes' : 'Off'} '
    '/Subtype /Widget >>\nendobj\n';

/// Un PDF de mentira con [campos] en claro.
Uint8List pdfEnClaro(
  Map<String, String> campos, {
  Set<String> casillas = const {},
}) {
  final b = StringBuffer('%PDF-1.4\n');
  var n = 1;
  campos.forEach((k, v) => b.write(_campo(n++, k, v)));
  for (final c in casillas) {
    b.write(_casilla(n++, c, true));
  }
  b.write('trailer\n<< >>\n%%EOF\n');
  return Uint8List.fromList(latin1.encode(b.toString()));
}

/// El mismo PDF pero con los objetos dentro de un flujo de objetos
/// comprimido (/ObjStm), como lo guardan algunos programas.
Uint8List pdfComprimido(Map<String, String> campos) {
  final objetos = <String>[];
  var n = 10;
  campos.forEach(
    (k, v) => objetos.add(
      '<< /FT /Tx /T (${_cad(k)}) /V (${_cad(v)}) /Subtype /Widget >>',
    ),
  );
  final cab = StringBuffer();
  final cuerpo = StringBuffer();
  for (final o in objetos) {
    cab.write('${n++} ${cuerpo.length} ');
    cuerpo.write('$o\n');
  }
  final cabecera = '$cab\n';
  final datos = latin1.encode('$cabecera$cuerpo');
  final z = const ZLibEncoder().encode(datos);
  final b = BytesBuilder()
    ..add(
      latin1.encode(
        '%PDF-1.5\n1 0 obj\n<< /Type /ObjStm /N ${objetos.length} '
        '/First ${cabecera.length} /Filter /FlateDecode /Length ${z.length} >>\n'
        'stream\n',
      ),
    )
    ..add(z)
    ..add(latin1.encode('\nendstream\nendobj\ntrailer\n<< >>\n%%EOF\n'));
  return b.toBytes();
}

const _deMamacita = {
  'CharacterName': 'Mamacita',
  'ClassLevel': 'Bardo Lvl. 7',
  'Race': 'Semielfa',
  'AC': '15',
  'HPMax': '52',
  'STRscore': '8',
  'STRbonus': '-1',
  'DEXscore': '16',
  'DEXbonus': '3',
  'DEXsave': '6',
  'Stealth': '6',
  'SAB': '7',
  'SpellSaveDC': '15',
  'ProfsLangs': '==ARMADURA==\nLigera\n\n==IDIOMAS==\nComún, Élfico',
  'Spells1': 'Burla Dañina',
  'Spells9': 'Palabra Curativa',
  'Spells10': 'Hechizo inventado',
  'SlotsTot1': '4',
  'SlotsTot2': '3',
  'SlotsRemaining1': '1',
  'Gold': '120',
  'Backstory': 'Nació en un puerto (dicen).',
};

void main() {
  group('Leer el formulario', () {
    test('saca los campos de un PDF con los objetos en claro', () {
      final c = leerFormularioPdf(
        pdfEnClaro(_deMamacita, casillas: {'DEXsavePROF', 'stealthPROF'}),
      );
      expect(c['CharacterName'], 'Mamacita');
      expect(c['ProfsLangs'], contains('Común, Élfico'));
      expect(c['Backstory'], 'Nació en un puerto (dicen).');
      expect(c['DEXsavePROF'], 'sí');
    });

    test('y de uno con los objetos comprimidos en un flujo', () {
      final c = leerFormularioPdf(pdfComprimido(_deMamacita));
      expect(c.length, _deMamacita.length);
      expect(c['Spells9'], 'Palabra Curativa');
      expect(c['ClassLevel'], 'Bardo Lvl. 7');
    });

    test('un PDF sin formulario no trae nada', () {
      final c = leerFormularioPdf(
        Uint8List.fromList(latin1.encode('%PDF-1.4\n1 0 obj\n<< >>\nendobj\n')),
      );
      expect(c, isEmpty);
      expect(fichaDesdePdf(c), isEmpty);
    });

    test('entiende el texto en UTF-16, en hexadecimal y los escapes', () {
      final utf16 = String.fromCharCodes([
        0xFE,
        0xFF,
        0,
        0x45,
        0,
        0xF1,
        0,
        0x65,
      ]);
      final c = camposDelPdf(
        '1 0 obj << /FT /Tx /T (Race) /V ($utf16) >> endobj\n'
        '2 0 obj << /FT /Tx /T <416765> /V <FEFF00320035> >> endobj\n'
        '3 0 obj << /FT /Tx /T (Eyes) /V (Verdes \\(claros\\)\\naqu\\355) >> endobj\n'
        '4 0 obj << /FT /Ch /T (Alignment) /V (cn) /Opt [[(cn)(Caótico neutral)]] >> endobj',
      );
      expect(c['Race'], 'Eñe');
      expect(c['Age'], '25');
      expect(c['Eyes'], 'Verdes (claros)\naquí');
      expect(c['Alignment'], 'Caótico neutral');
    });
  });

  group('Pasarlo a la ficha', () {
    test('cada campo va a su bloque, con signos y competencias', () {
      final campos = leerFormularioPdf(
        pdfEnClaro(_deMamacita, casillas: {'DEXsavePROF'}),
      );
      final l = fichaDesdePdf(campos);
      String v(String bloque, String campo) =>
          l.firstWhere((x) => x.bloque == bloque && x.campo == campo).valor;
      expect(v('Identidad', 'Nombre'), 'Mamacita');
      expect(v('Atributos', 'Fuerza'), '8 (-1)');
      expect(v('Atributos', 'Destreza'), '16 (+3)');
      expect(v('Tiradas de salvación', 'Destreza'), '+6 · competente');
      expect(v('Habilidades', 'Sigilo (Des)'), '+6');
      expect(v('Conjuros', 'Bonificador de ataque de conjuro'), '+7');
      // la CD no lleva signo: es un número al que se tira
      expect(v('Conjuros', 'CD de salvación de conjuros'), '15');
      expect(v('Competencias e idiomas', 'Idiomas'), 'Común, Élfico');
      expect(l.map((x) => x.orden), List.generate(l.length, (i) => i + 1));
      // el oro no entra en la ficha: va en la bolsa
      expect(l.any((x) => x.valor == '120'), isFalse);
      expect(loQueNoImporta(campos), hasLength(2));
    });

    test(
      'la caja de competencias se parte y los IDIOMAS salen los primeros',
      () {
        final r = partirCompetencias(
          '==ARMADURA==\nArmadura ligera\n\n==ARMAS==\nsimples\n\n'
          '==IDIOMAS==\nHumano, Elfico',
        );
        expect(r[0], ['Idiomas', 'Humano, Elfico']);
        expect(r.map((x) => x[0]), ['Idiomas', 'Armaduras', 'Armas']);
      },
    );

    test('una caja de competencias sin encabezados se deja de una pieza', () {
      expect(partirCompetencias('Armadura ligera y espadas cortas'), [
        ['Competencias e idiomas', 'Armadura ligera y espadas cortas'],
      ]);
      expect(partirCompetencias('   '), isEmpty);
    });
  });

  group('Los rasgos de la caja larga (textos de la ficha real)', () {
    test('saca los rasgos aunque cada uno esté marcado de otra forma', () {
      final caja = [
        'Palabras hirientes',
        '',
        'También en el nivel 3, aprendes cómo usar tu intelecto para distraer a otros.',
        '',
        'Canción de descanso:',
        '',
        'Puedes cantar para ayudar a tus aliados heridos durante un descanso corto.',
        '',
        'FUENTE DE INSPIRACIÓN (a partir de nivel 5)',
        '',
        'Recuperas todos los usos de tu inspiración de bardo al acabar un descanso.',
      ].join('\n');
      expect(partirRasgos(caja).map((r) => r[0]), [
        'Palabras hirientes',
        'Canción de descanso',
        'FUENTE DE INSPIRACIÓN (a partir de nivel 5)',
      ]);
    });

    test('pilla el nombre aunque el texto vaya pegado debajo', () {
      final caja = [
        'Pericia: (Percepcion y Persuacion)',
        '',
        'Elije dos de tus competencias en habilidades.',
        '',
        'Contraencantamiento',
        'Puedes usar el poder de las notas musicales para interrumpir encantamientos.',
        '',
        'Secretor Mágicos',
        'nivel 6 -> conjurar animales + bola de fuego',
      ].join('\n');
      final r = partirRasgos(caja);
      expect(r.map((x) => x[0]), [
        'Pericia: (Percepcion y Persuacion)',
        'Contraencantamiento',
        'Secretor Mágicos',
      ]);
      expect(r[2][1], 'nivel 6 -> conjurar animales + bola de fuego');
    });

    test('una línea corta de cuerpo no se cuela como rasgo', () {
      final caja = [
        'Dote Resiliente (Sobre constitucion)',
        '',
        'Aumenta constitucion +1',
        '',
        'Obtienes competencia en las tiradas de salvacion de constitucion.',
      ].join('\n');
      final r = partirRasgos(caja);
      expect(r, hasLength(1));
      expect(r[0][0], 'Dote Resiliente (Sobre constitucion)');
      expect(r[0][1], contains('Aumenta constitucion +1'));
    });

    test('no parte por una frase acabada en punto', () {
      final caja = [
        'Aprendiz de Mucho',
        '',
        'A partir del nivel 2 puedes añadir la mitad de tu bonificador por competencia.',
        '',
        'Esto vale para todo.',
        '',
        'También para la iniciativa.',
      ].join('\n');
      final r = partirRasgos(caja);
      expect(r, hasLength(1));
      expect(r[0][0], 'Aprendiz de Mucho');
    });

    test('deja la caja entera si no hay ningún nombre', () {
      const largo =
          'Este es un párrafo suelto muy largo que no parece el nombre de '
          'ningún rasgo, porque pasa de sesenta caracteres de sobra.';
      final r = partirRasgos('$largo\nsigue aquí.');
      expect(r, hasLength(1));
      expect(r[0][0], '');
      expect(r[0][1], contains('sigue aquí'));
    });
  });

  group('Conjuros y espacios del PDF', () {
    test('los bloques de casillas cubren del 1 al 100 sin huecos', () {
      final vistas = <int>{};
      for (final [a, b, _] in nivelCasilla) {
        for (var i = a; i <= b; i++) {
          expect(vistas.add(i), isTrue, reason: 'casilla $i repetida');
        }
      }
      expect(vistas, Set.of(List.generate(100, (i) => i + 1)));
    });

    test('el parecido reconoce la misma magia con otra traducción', () {
      expect(parecido('Polimorfia', 'Polimorfar'), 1);
      expect(parecido('Palabra Curativa', 'Palabra de Curación'), 1);
      expect(
        parecido('Susurros disonantes', 'Susurros Discordantes'),
        greaterThanOrEqualTo(0.5),
      );
      expect(
        parecido('Burla Cruel', 'Burla Dañina'),
        greaterThanOrEqualTo(0.5),
      );
      expect(parecido('Bola de Fuego', 'Rayo de Escarcha'), 0);
    });

    test('las casillas se leen con el nivel del bloque en que están', () {
      final l = conjurosDesdePdf({
        'Spells1': 'Mano de mago',
        'Spells9': 'Curar heridas',
        'Spells21': 'Susurros disonantes',
        'Spells47': 'Polimorfia',
        'Spells14': '   ',
        'SpellSaveDC': '14',
      });
      expect(l.map((x) => x.nombre), [
        'Mano de mago',
        'Curar heridas',
        'Susurros disonantes',
        'Polimorfia',
      ]);
      expect(l.map((x) => x.nivelHoja), [0, 1, 2, 4]);
    });

    test('de los espacios solo se traen los totales', () {
      expect(
        ranurasDesdePdf({
          'SlotsTot1': '4',
          'SlotsTot2': '3',
          'SlotsTot3': '0',
          'SlotsRemaining1': '2',
        }),
        {1: 4, 2: 3},
      );
    });

    test('se cruzan con la biblioteca: exacto, parecido, nada y repetido', () {
      final biblio = [
        Conjuro(nombre: 'Burla Dañina', nombreEN: 'Vicious Mockery', nivel: 0),
        Conjuro(
          nombre: 'Palabra de Curación',
          nombreEN: 'Healing Word',
          nivel: 1,
        ),
        Conjuro(nombre: 'Bola de Fuego', nombreEN: 'Fireball', nivel: 3),
      ];
      final suyos = [Conjuro(personaje: 'M', nombre: 'Bola de Fuego')];
      final l = prepararConjurosPdf(
        {
          'Spells1': 'Burla Dañina',
          'Spells9': 'Palabra Curativa',
          'Spells10': 'Hechizo inventado',
          'Spells34': 'Bola de fuego',
          'Spells21': 'Vicious Mockery',
        },
        biblio,
        suyos,
      );
      expect(l.map((c) => c.como), [
        Emparejado.exacto,
        Emparejado.parecido,
        Emparejado.nada,
        Emparejado.exacto, // en inglés también vale (y en otro nivel)
        Emparejado.repetido, // ya la tiene
      ]);
      expect(l[3].distintoNivel, isTrue);
      final sinDatos = l[2].para('M');
      expect((sinDatos.nombre, sinDatos.nivel), ('Hechizo inventado', 1));
      expect(sinDatos.etiquetas, 'de la hoja, sin datos');
      expect(l[1].para('M').nombre, 'Palabra de Curación');
    });
  });

  group('Guardar la ficha importada', () {
    Partida nueva() => Partida(AlmacenMemoria())
      ..importar({
        'PERSONAJES': [
          {'Nombre': 'Mamacita'},
        ],
      });

    test('lo escrito a mano SOBREVIVE a volver a importar el PDF', () {
      final p = nueva();
      p.importarFichaPdf('Mamacita', [
        LineaPdf('Tiradas de salvación', 'Destreza', '+6 · competente'),
        LineaPdf('Identidad', 'Clase y nivel', 'Bardo Lvl. 7'),
      ]);
      expect(p.fichaDe('Mamacita').every((f) => f.origen == 'pdf'), isTrue);
      // anota a mano el +1 de la capa y añade una línea suya
      final suya = p.lineaFicha('Mamacita', 'Destreza')!;
      p.ponerDato(
        'Mamacita',
        suya.bloque,
        'Destreza',
        '+6 · competente;+1 capa',
        linea: suya,
      );
      p.ponerDato('Mamacita', 'Combate', 'Escudo', '+2 rodela');
      // reimportación tras subir de nivel
      p.importarFichaPdf('Mamacita', [
        LineaPdf('Tiradas de salvación', 'Destreza', '+7 · competente')
          ..orden = 40,
        LineaPdf('Identidad', 'Clase y nivel', 'Bardo Lvl. 8')..orden = 1,
      ]);
      final f = p.fichaDe('Mamacita');
      expect(f, hasLength(3));
      expect(p.dato('Mamacita', 'Destreza'), '+6 · competente;+1 capa');
      expect(
        p.lineaFicha('Mamacita', 'Destreza')!.orden,
        40,
        reason: 'la de mano se coloca donde diga el PDF',
      );
      expect(p.dato('Mamacita', 'Escudo'), '+2 rodela');
      expect(p.dato('Mamacita', 'Clase y nivel'), 'Bardo Lvl. 8');
    });

    test('no toca la ficha de los demás', () {
      final p = nueva()..ponerDato('Otro', 'Combate', 'Velocidad', '30');
      p.lineaFicha('Otro', 'Velocidad')!.origen = 'pdf';
      p.importarFichaPdf('Mamacita', [LineaPdf('Combate', 'Velocidad', '25')]);
      expect(p.dato('Otro', 'Velocidad'), '30');
    });

    test('los espacios del PDF sustituyen a los que tenía, todos libres', () {
      final p = nueva()..ponerRanuras('Mamacita', 1, 2);
      p.gastarRanura(p.ranurasDe('Mamacita').first, 1);
      p.sustituirRanuras('Mamacita', {1: 4, 2: 3});
      expect(p.ranurasDe('Mamacita').map((r) => (r.nivel, r.total, r.usadas)), [
        (1, 4, 0),
        (2, 3, 0),
      ]);
    });
  });
}
