import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

// Leer una partida de un fichero. Vale con dos:
//  - el Excel (.xlsx) que se baja de la hoja de Google de la app web
//    («Archivo → Descargar → Microsoft Excel»), con una pestaña por tabla;
//  - una copia (.json) guardada por esta misma app.
// Los dos acaban en lo mismo: un mapa con una lista de filas por pestaña,
// que es lo que entiende `Partida.importar`.

/// Las pestañas que se traen. El `CATALOGO` es la biblioteca de conjuros:
/// no va dentro de la app, así que se trae de la hoja del usuario.
const pestanasQueSeTraen = [
  'PERSONAJES',
  'OBJETOS',
  'DINERO',
  'NOTAS',
  'CONJUROS',
  'RANURAS',
  'FICHA',
  'FOTOS',
  'CATALOGO',
];

class FicheroNoValido implements Exception {
  const FicheroNoValido(this.motivo);

  final String motivo;

  @override
  String toString() => motivo;
}

/// Lee [bytes] como Excel o como copia, según lo que sea de verdad (no según
/// cómo se llame). Lanza [FicheroNoValido] si no es ninguna de las dos cosas.
Map<String, dynamic> leerPartida(Uint8List bytes) {
  // Un .xlsx es un zip: empieza por «PK».
  final esZip = bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;
  final Map<String, dynamic> partida;
  try {
    partida = esZip ? leerExcel(bytes) : _leerCopia(bytes);
  } on FicheroNoValido {
    rethrow;
  } catch (_) {
    throw const FicheroNoValido(
      'No se ha podido leer el fichero. Tiene que ser el Excel bajado de la '
      'hoja de Google o una copia guardada con esta app.',
    );
  }
  if (partida['PERSONAJES'] is! List || (partida['PERSONAJES'] as List).isEmpty) {
    throw const FicheroNoValido(
      'El fichero no trae la pestaña PERSONAJES o está vacía: no parece una '
      'partida.',
    );
  }
  return partida;
}

Map<String, dynamic> _leerCopia(Uint8List bytes) {
  final json = jsonDecode(utf8.decode(bytes));
  if (json is! Map<String, dynamic>) {
    throw const FicheroNoValido('El fichero no es una copia de la partida.');
  }
  return json;
}

/// Las pestañas de un .xlsx como listas de filas `{cabecera: valor}`. La
/// primera fila de cada pestaña son las cabeceras; las filas vacías se
/// saltan. Todos los valores salen como texto, tal cual están en la hoja.
Map<String, dynamic> leerExcel(Uint8List bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  XmlDocument? abrir(String ruta) {
    final f = zip.findFile(ruta);
    return f == null ? null : XmlDocument.parse(utf8.decode(f.content));
  }

  final libro = abrir('xl/workbook.xml');
  final enlaces = abrir('xl/_rels/workbook.xml.rels');
  if (libro == null || enlaces == null) {
    throw const FicheroNoValido('El fichero no es un Excel.');
  }
  // Los textos van aparte, numerados: las celdas guardan el número.
  final textos = [
    for (final si
        in abrir('xl/sharedStrings.xml')?.findAllElements('si') ??
            const <XmlElement>[])
      si.findAllElements('t').map((t) => t.innerText).join(),
  ];
  final destino = {
    for (final r in enlaces.findAllElements('Relationship'))
      r.getAttribute('Id'): r.getAttribute('Target'),
  };

  final partida = <String, dynamic>{};
  for (final hoja in libro.findAllElements('sheet')) {
    final nombre = (hoja.getAttribute('name') ?? '').trim().toUpperCase();
    if (!pestanasQueSeTraen.contains(nombre)) continue;
    final id = hoja.attributes
        .where((a) => a.name.local == 'id' && a.name.prefix != null)
        .firstOrNull
        ?.value;
    var ruta = destino[id] ?? '';
    if (ruta.isEmpty) continue;
    ruta = ruta.startsWith('/') ? ruta.substring(1) : 'xl/$ruta';
    final doc = abrir(ruta);
    if (doc == null) continue;

    List<String>? cabeceras;
    final filas = <Map<String, dynamic>>[];
    for (final fila in doc.findAllElements('row')) {
      final celdas = <int, String>{};
      for (final c in fila.findElements('c')) {
        final valor = _valor(c, textos);
        if (valor.isNotEmpty) celdas[_columna(c.getAttribute('r') ?? '')] = valor;
      }
      if (celdas.isEmpty) continue;
      if (cabeceras == null) {
        final ancho = celdas.keys.reduce((a, b) => a > b ? a : b) + 1;
        cabeceras = [for (var i = 0; i < ancho; i++) (celdas[i] ?? '').trim()];
        continue;
      }
      filas.add({
        for (final e in celdas.entries)
          if (e.key < cabeceras.length && cabeceras[e.key].isNotEmpty)
            cabeceras[e.key]: e.value,
      });
    }
    partida[nombre] = filas;
  }
  return partida;
}

String _valor(XmlElement c, List<String> textos) {
  final tipo = c.getAttribute('t');
  if (tipo == 'inlineStr') {
    return c.findAllElements('t').map((t) => t.innerText).join();
  }
  final v = c.findElements('v').firstOrNull?.innerText ?? '';
  if (tipo == 's') {
    final i = int.tryParse(v);
    return i != null && i >= 0 && i < textos.length ? textos[i] : '';
  }
  return v;
}

/// `A1` → 0, `B7` → 1, `AA3` → 26.
int _columna(String ref) {
  var n = 0;
  for (final u in ref.toUpperCase().codeUnits) {
    if (u < 65 || u > 90) break;
    n = n * 26 + (u - 64);
  }
  return n - 1;
}

/// Un resumen de lo que trae una partida, para enseñarlo antes de importar.
String resumen(Map<String, dynamic> partida) {
  int n(String pestana) =>
      partida[pestana] is List ? (partida[pestana] as List).length : 0;
  String cuenta(int c, String uno, String varios) =>
      '$c ${c == 1 ? uno : varios}';
  return [
    cuenta(n('PERSONAJES'), 'personaje', 'personajes'),
    cuenta(n('OBJETOS'), 'objeto', 'objetos'),
    cuenta(n('DINERO'), 'movimiento de dinero', 'movimientos de dinero'),
    if (n('CONJUROS') > 0) cuenta(n('CONJUROS'), 'conjuro', 'conjuros'),
    if (n('NOTAS') > 0) cuenta(n('NOTAS'), 'nota', 'notas'),
    if (n('FICHA') > 0) cuenta(n('FICHA'), 'dato de ficha', 'datos de ficha'),
    if (n('CATALOGO') > 0)
      'biblioteca de ${n('CATALOGO')} conjuros',
  ].join(', ');
}
