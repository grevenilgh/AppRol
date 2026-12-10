import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:approl/datos/ficha_pdf.dart';
import 'package:approl/datos/hoja_oficial.dart';
import 'package:approl/datos/partida.dart';
import 'package:approl/datos/pdf_cifrado.dart';
import 'package:flutter_test/flutter_test.dart';

// Rellenar la hoja oficial y volver a leerla. Con una hoja fabricada aquí y,
// si está en el PC, con la de verdad del usuario (datos-reales/hoja.pdf).

/// Una hoja de mentira con casillas de texto y de marcar, en su sitio.
Uint8List hojaDeMentira(List<(String, String, List<double>)> casillas) {
  final b = StringBuffer('%PDF-1.4\n');
  final sitios = <int>[];
  void obj(String s) {
    sitios.add(b.length);
    b.write('${sitios.length} 0 obj\n$s\nendobj\n');
  }

  obj('<< /Type /Catalog /AcroForm 2 0 R >>');
  obj('<< /DR << /Font << /Helv 3 0 R >> >> /DA (/Helv 0 Tf 0 g) >>');
  obj('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
  for (final (nombre, tipo, r) in casillas) {
    obj(
      '<< /FT /$tipo /T ($nombre) /Rect [${r.join(' ')}] /Subtype /Widget '
      '${tipo == 'Btn' ? '/AP << /N << /Yes 3 0 R >> >> /AS /Off ' : ''}'
      '${tipo == 'Tx' && nombre.startsWith('Feat') ? '/Ff 4096 ' : ''}>>',
    );
  }
  final xref = b.length;
  b.write('xref\n0 ${sitios.length + 1}\n0000000000 65535 f \n');
  for (final s in sitios) {
    b.write('${s.toString().padLeft(10, '0')} 00000 n \n');
  }
  b.write(
    'trailer\n<< /Size ${sitios.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return Uint8List.fromList(latin1.encode(b.toString()));
}

void main() {
  test('lo que se escribe en la hoja se vuelve a leer igual', () {
    final hoja = hojaDeMentira([
      ('CharacterName', 'Tx', [10, 700, 200, 720]),
      ('XP', 'Tx', [210, 700, 300, 720]),
      ('DEXsavePROF', 'Btn', [10, 600, 18, 608]),
      ('Features and Traits', 'Tx', [10, 100, 200, 400]),
    ]);
    final r = rellenarHoja(
      hoja,
      {
        'CharacterName': 'Mamacita (la Bárbara)',
        'ExperiencePoints': '2700',
        'FeaturesTraits': 'ASCENDENCIA FEY\nVentaja contra ser hechizado.',
        'Gold': '104', // esta hoja no tiene monedas: se ignora sin más
      },
      {'DEXsavePROF'},
    );
    expect(r.escritas, 4);
    expect(r.noCaben, isEmpty);
    // el original sigue ahí entero, y lo nuevo va detrás
    expect(r.pdf.sublist(0, hoja.length), hoja);
    final c = leerFormularioPdf(r.pdf);
    expect(c['CharacterName'], 'Mamacita (la Bárbara)');
    expect(c['ExperiencePoints'], '2700'); // XP de la 4.5 → nombre de la web
    expect(c['DEXsavePROF'], 'sí');
    expect(c['FeaturesTraits'], contains('Ventaja contra ser hechizado.'));
  });

  test('un texto largo que no cabe sigue en la caja siguiente', () {
    final hoja = hojaDeMentira([
      ('Features and Traits', 'Tx', [10, 500, 200, 540]),
      ('Feat+Traits', 'Tx', [10, 100, 200, 400]),
    ]);
    final largo = List.generate(12, (i) => 'RASGO $i\nTexto del rasgo $i.').join('\n\n');
    final r = rellenarHoja(hoja, {'FeaturesTraits': largo}, {});
    expect(r.noCaben, isEmpty);
    final c = leerFormularioPdf(r.pdf);
    expect(c['FeaturesTraits'], contains('RASGO 0'));
    expect(c['Feat+Traits'], contains('RASGO 11'));
  });

  test('los conjuros de la 4.5 se colocan por su posición, bajo su nivel', () {
    // Dos columnas: trucos arriba a la izquierda y nivel 1 debajo; nivel 3
    // arriba a la derecha. Los nombres de las casillas no dicen nada.
    final hoja = hojaDeMentira([
      ('Spells 1014', 'Tx', [40, 700, 200, 712]),
      ('Spells 1016', 'Tx', [40, 680, 200, 692]),
      ('SlotsTotal 19', 'Tx', [55, 600, 95, 620]),
      ('Spells 1015', 'Tx', [45, 580, 200, 592]),
      ('Check Box 251', 'Btn', [32, 582, 40, 590]),
      ('Spells 1023', 'Tx', [45, 560, 200, 572]),
      ('SlotsTotal 21', 'Tx', [255, 700, 295, 720]),
      ('Spells 1033', 'Tx', [245, 680, 400, 692]),
    ]);
    final canon = nombresCanonicos(
      casillasDe(objetosDelPdf(hoja)),
    );
    expect(canon['Spells 1014'], 'Spells1'); // truco, el primero
    expect(canon['Spells 1016'], 'Spells2');
    expect(canon['Spells 1015'], 'Spells9'); // nivel 1, el primero
    expect(canon['Spells 1023'], 'Spells10');
    expect(canon['Check Box 251'], 'Spells9#prep');
    expect(canon['Spells 1033'], 'Spells34'); // nivel 3
    expect(canon['SlotsTotal 19'], 'SlotsTot1');
  });

  test('con la hoja real del usuario: se rellena y se vuelve a importar', () {
    final hoja = File('datos-reales/hoja.pdf');
    final real = File('datos-reales/partida.json');
    if (!hoja.existsSync() || !real.existsSync()) {
      markTestSkipped('Sin la hoja real del usuario');
      return;
    }
    final bytes = hoja.readAsBytesSync();
    // va cifrada sin contraseña de apertura
    expect(CifradoPdf.de(String.fromCharCodes(bytes)), isNotNull);
    final partida = Partida(AlmacenMemoria())
      ..importar(jsonDecode(real.readAsStringSync()) as Map<String, dynamic>);
    final p = partida.porNombre('Mamacita')!;
    final (:valores, :marcadas) = valoresParaHoja(partida, p);
    final r = rellenarHoja(bytes, valores, marcadas);
    expect(r.noCaben, isEmpty);
    final c = leerFormularioPdf(r.pdf);
    expect(c['CharacterName'], 'MaMacita');
    expect(c['STRscore'], '8');
    final conjuros = conjurosDesdePdf(c);
    expect(conjuros.length, partida.conjurosDe('Mamacita').length);
    expect(ranurasDesdePdf(c), {
      for (final x in partida.ranurasDe('Mamacita')) x.nivel: x.total,
    });
  });
}
