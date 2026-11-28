import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:approl/datos/importar.dart';
import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un .xlsx mínimo, montado a mano, con la forma del que exporta Google:
/// textos compartidos, números sueltos, una fila vacía y una celda en línea.
Uint8List excelDePrueba() {
  final zip = Archive();
  void fichero(String ruta, String xml) {
    final bytes = utf8.encode(xml);
    zip.addFile(ArchiveFile(ruta, bytes.length, bytes));
  }

  fichero('xl/workbook.xml', '''
<workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<sheets>
<sheet name="Hoja 1" sheetId="1" r:id="rId1"/>
<sheet name="PERSONAJES" sheetId="2" r:id="rId2"/>
<sheet name="OBJETOS" sheetId="3" r:id="rId3"/>
<sheet name="CATALOGO" sheetId="4" r:id="rId1"/>
</sheets></workbook>''');
  fichero('xl/_rels/workbook.xml.rels', '''
<Relationships>
<Relationship Id="rId1" Target="worksheets/sheet1.xml"/>
<Relationship Id="rId2" Target="worksheets/sheet2.xml"/>
<Relationship Id="rId3" Target="/xl/worksheets/sheet3.xml"/>
</Relationships>''');
  final textos = [
    'ID', 'Nombre', 'Tipo', 'Mamacita', 'personaje', // 0-4
    'Personaje', 'Fecha', 'Objeto', 'Cantidad', 'Equipado', // 5-9
    'Bonus', 'Daga', '+6 1d4+3', 'Baul', 'baul', // 10-14
  ];
  fichero(
    'xl/sharedStrings.xml',
    '<sst>${textos.map((t) => '<si><t>$t</t></si>').join()}</sst>',
  );
  fichero('xl/worksheets/sheet1.xml', '<worksheet><sheetData/></worksheet>');
  fichero('xl/worksheets/sheet2.xml', '''
<worksheet><sheetData>
<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c><c r="C1" t="s"><v>2</v></c></row>
<row r="2"><c r="A2"><v>8.0105E26</v></c><c r="B2" t="s"><v>3</v></c><c r="C2" t="s"><v>4</v></c></row>
<row r="3"></row>
<row r="4"><c r="B4" t="s"><v>13</v></c><c r="C4" t="s"><v>14</v></c></row>
</sheetData></worksheet>''');
  fichero('xl/worksheets/sheet3.xml', '''
<worksheet><sheetData>
<row r="1"><c r="A1" t="s"><v>5</v></c><c r="B1" t="s"><v>6</v></c><c r="C1" t="s"><v>7</v></c><c r="D1" t="s"><v>8</v></c><c r="E1" t="s"><v>9</v></c><c r="F1" t="s"><v>10</v></c></row>
<row r="2"><c r="A2" t="s"><v>3</v></c><c r="B2"><v>45130</v></c><c r="C2" t="s"><v>11</v></c><c r="D2"><v>2</v></c><c r="E2" t="b"><v>1</v></c><c r="F2" t="s"><v>12</v></c></row>
<row r="3"><c r="A3" t="s"><v>3</v></c><c r="C3" t="inlineStr"><is><t>Cuerda</t></is></c></row>
</sheetData></worksheet>''');
  return Uint8List.fromList(ZipEncoder().encode(zip));
}

void main() {
  group('Leer el Excel de la hoja', () {
    test('saca cada pestaña como filas con sus cabeceras', () {
      final p = leerExcel(excelDePrueba());
      expect(p.keys, containsAll(['PERSONAJES', 'OBJETOS']));
      expect(p['PERSONAJES'], [
        {'ID': '8.0105E26', 'Nombre': 'Mamacita', 'Tipo': 'personaje'},
        {'Nombre': 'Baul', 'Tipo': 'baul'},
      ]);
      expect((p['OBJETOS'] as List).length, 2);
    });

    test('no trae pestañas que no son de la partida; el catálogo sí', () {
      final p = leerExcel(excelDePrueba());
      expect(p.containsKey('HOJA 1'), isFalse);
      // El catálogo es la biblioteca de conjuros: no va dentro de la app,
      // así que se trae de la hoja.
      expect(p.containsKey('CATALOGO'), isTrue);
    });

    test('importado, los datos se entienden: fecha, cantidad, casillas', () {
      final partida = Partida(AlmacenMemoria())
        ..importar(leerPartida(excelDePrueba()));
      final daga = partida.objetos.firstWhere((o) => o.nombre == 'Daga');
      expect(daga.fecha, '2023-07-23');
      expect(daga.cantidad, 2);
      expect(daga.equipado, isTrue);
      expect(daga.bonus, '+6 1d4+3');
      expect(daga.zona, Zona.equipado);
      // La fila con celda escrita en línea y sin cantidad ni estado.
      final cuerda = partida.objetos.firstWhere((o) => o.nombre == 'Cuerda');
      expect(cuerda.cantidad, 1);
      expect(cuerda.estado, 'activo');
      // El ID raro de la hoja se conserva; al que no tiene se le da uno.
      expect(partida.porNombre('Mamacita')!.id, '8.0105E26');
      expect(partida.porNombre('Baul')!.id, isNotEmpty);
      expect(partida.seleccionables.last.nombre, 'Baul');
    });
  });

  group('Leer una copia', () {
    test('lo que guarda la app se vuelve a importar igual', () {
      final original = Partida(AlmacenMemoria())..importar(partidaDeEjemplo());
      final copia = utf8.encode(jsonEncode(original.aJson()));
      final otra = Partida(AlmacenMemoria())..importar(leerPartida(copia));
      expect(otra.objetos.length, original.objetos.length);
      expect(otra.saldoDe('Mamacita'), original.saldoDe('Mamacita'));
      expect(
        otra.objetos.map((o) => o.id).toList(),
        original.objetos.map((o) => o.id).toList(),
      );
    });
  });

  group('Lo que no vale se dice', () {
    test('un fichero cualquiera', () {
      expect(
        () => leerPartida(utf8.encode('hola, no soy una partida')),
        throwsA(isA<FicheroNoValido>()),
      );
    });

    test('un zip que no es un Excel', () {
      final zip = Archive()..addFile(ArchiveFile('a.txt', 1, [65]));
      expect(
        () => leerPartida(Uint8List.fromList(ZipEncoder().encode(zip))),
        throwsA(isA<FicheroNoValido>()),
      );
    });

    test('un json sin personajes', () {
      expect(
        () => leerPartida(utf8.encode('{"OBJETOS": []}')),
        throwsA(isA<FicheroNoValido>()),
      );
    });

    test('el resumen cuenta lo que trae', () {
      expect(
        resumen(leerPartida(excelDePrueba())),
        '2 personajes, 2 objetos, 0 movimientos de dinero',
      );
    });
  });

  // El Excel real del usuario no se sube al repositorio: este test solo
  // corre en su PC, y comprueba la importación contra su partida de verdad.
  final real = File('AppInventarioRol.xlsx');
  test(
    'el Excel real del usuario se importa entero',
    skip: real.existsSync() ? false : 'no está AppInventarioRol.xlsx',
    () {
      final leida = leerPartida(real.readAsBytesSync());
      final partida = Partida(AlmacenMemoria())..importar(leida);
      expect(partida.personajes.length, 7);
      expect(partida.objetos.length, 53);
      expect(partida.dinero.length, 12);
      expect(partida.seleccionables.last.esBaul, isTrue);
      final suyos = partida.objetosDe('Mamacita');
      expect(suyos.where((o) => o.zona == Zona.equipado).length, 6);
      expect(suyos.where((o) => o.zona == Zona.sinEquipar).length, 39);
      expect(suyos.where((o) => o.zona == Zona.historico).length, 5);
      expect(partida.saldoDe('Mamacita'), aCobre(104, 0, 0));
      expect(partida.vinculadosDe('Mamacita'), 3);
      expect(partida.dato('Mamacita', 'Clase y nivel'), 'Bardo Lvl. 7');
      expect(partida.dato('Mamacita', 'Clase de armadura'), '15+1 capa');
      // Las fechas, que en el Excel son números, salen como fechas.
      expect(
        suyos.every(
          (o) =>
              o.fecha.isEmpty ||
              RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(o.fecha),
        ),
        isTrue,
      );
      expect(partida.conjuros.length, 17);
      expect(partida.conjurosDe('Mamacita').length, 17);
      expect(partida.ranurasDe('Mamacita').map((r) => r.total), [4, 3, 3, 1]);
      expect(partida.fichaDe('Mamacita').length, 81);
      // Los números de la hoja no arrastran el «.0».
      expect(partida.dato('Mamacita', 'Puntos de golpe máximos'), '63');
      expect(partida.contador('Mamacita', inspiracion), 2);
      // La biblioteca va aparte: ni en la partida ni en la copia.
      expect(partida.biblioteca.length, greaterThan(300));
      expect(partida.otras.containsKey('CATALOGO'), isFalse);
      expect(partida.aJson().containsKey('CATALOGO'), isFalse);
    },
  );
}
