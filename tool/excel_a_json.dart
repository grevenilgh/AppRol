// Convierte el Excel bajado de la hoja de Google en `datos-reales/partida.json`,
// que es lo que `tool/servir.js` le da a la app en el navegador para probar
// con la partida de verdad. Ninguno de los dos ficheros se sube.
// Uso: dart run tool/excel_a_json.dart
import 'dart:convert';
import 'dart:io';

import 'package:approl/datos/importar.dart';

void main() {
  final partida = leerPartida(File('AppInventarioRol.xlsx').readAsBytesSync());
  Directory('datos-reales').createSync();
  File('datos-reales/partida.json').writeAsStringSync(jsonEncode(partida));
  stdout.writeln(resumen(partida));
}
