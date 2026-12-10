import 'dart:convert';
import 'dart:io';

import 'package:approl/datos/hoja_oficial.dart';
import 'package:approl/datos/partida.dart';
import 'package:approl/datos/pdf_cifrado.dart';
import 'package:flutter_test/flutter_test.dart';

// Rellena la hoja del usuario (datos-reales/hoja.pdf) con su partida real,
// para verla y hacer capturas. NO es un test de verdad (está en tool/):
//
//   flutter test tool/hoja_rellena_maqueta_test.dart --dart-define=PJ=Mamacita
void main() {
  test('hoja oficial rellena', () {
    final hoja = File('datos-reales/hoja.pdf');
    final real = File('datos-reales/partida.json');
    if (!hoja.existsSync() || !real.existsSync()) {
      markTestSkipped('Faltan datos-reales/hoja.pdf o partida.json');
      return;
    }
    final partida = Partida(AlmacenMemoria())
      ..importar(jsonDecode(real.readAsStringSync()) as Map<String, dynamic>);
    const nombre = String.fromEnvironment('PJ', defaultValue: 'Mamacita');
    final p = partida.porNombre(nombre)!;
    final bytes = hoja.readAsBytesSync();
    final casillas = casillasDe(
      objetosDelPdf(bytes, cifra: CifradoPdf.de(String.fromCharCodes(bytes))),
    );
    final canon = nombresCanonicos(casillas);
    final niveles = <int, int>{};
    for (final c in canon.values.where(
      (c) => RegExp(r'^Spells\d+$').hasMatch(c),
    )) {
      final n = int.parse(c.substring(6));
      final b = const [
        [1, 8, 0],
        [9, 20, 1],
        [21, 33, 2],
        [34, 46, 3],
        [47, 59, 4],
        [60, 68, 5],
        [69, 77, 6],
        [78, 86, 7],
        [87, 93, 8],
        [94, 100, 9],
      ].firstWhere((x) => n >= x[0] && n <= x[1]);
      niveles[b[2]] = (niveles[b[2]] ?? 0) + 1;
    }
    final (:valores, :marcadas) = valoresParaHoja(partida, p);
    final r = rellenarHoja(bytes, valores, marcadas);
    File('docs/maquetas/hoja-${nombre.toLowerCase()}.pdf')
      ..createSync(recursive: true)
      ..writeAsBytesSync(r.pdf);
    // ignore: avoid_print
    print(
      'conjuros por nivel $niveles · preparados '
      '${canon.values.where((c) => c.endsWith('#prep')).length}\n'
      'escritas ${r.escritas} · no caben ${r.noCaben}',
    );
  });
}
