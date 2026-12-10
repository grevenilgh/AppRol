import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:approl/datos/ficha_ilustrada.dart';
import 'package:approl/datos/partida.dart';
import 'package:flutter_test/flutter_test.dart';

// Saca la ficha ilustrada en PDF con la partida real del usuario, para
// verla y hacer capturas. NO es un test de verdad (está en tool/):
//
//   flutter test tool/ficha_pdf_maqueta_test.dart --dart-define=PJ=Mamacita
//
// Escribe docs/maquetas/ficha-<pj>.pdf (docs/maquetas no se sube: lleva
// datos reales).
void main() {
  test('ficha ilustrada de un personaje real', () async {
    final real = File('datos-reales/partida.json');
    if (!real.existsSync()) {
      markTestSkipped('No está datos-reales/partida.json');
      return;
    }
    final partida = Partida(AlmacenMemoria())
      ..importar(jsonDecode(real.readAsStringSync()) as Map<String, dynamic>);
    const nombre = String.fromEnvironment('PJ', defaultValue: 'Mamacita');
    final p = partida.porNombre(nombre)!;
    final letras = await LetrasPdf.cargar(
      (f) async =>
          ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync()),
    );
    final pdf = await fichaIlustrada(partida, p, letras);
    final salida = File('docs/maquetas/ficha-${nombre.toLowerCase()}.pdf')
      ..createSync(recursive: true)
      ..writeAsBytesSync(pdf);
    // ignore: avoid_print
    print('Escrito ${salida.path} (${pdf.length ~/ 1024} KB)');
  });
}
