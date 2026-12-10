import 'dart:io';

import 'package:approl/datos/ficha_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

// Lee la hoja real del usuario (datos-reales/hoja.pdf, que no se sube) y
// enseña lo que saca. No es un test de verdad (está en tool/):
//
//   flutter test tool/hoja_real_test.dart
void main() {
  test('hoja real', () {
    final f = File(
      const String.fromEnvironment(
        'PDF',
        defaultValue: 'datos-reales/hoja.pdf',
      ),
    );
    if (!f.existsSync()) {
      markTestSkipped('No está datos-reales/hoja.pdf');
      return;
    }
    final campos = leerFormularioPdf(f.readAsBytesSync());
    final b = StringBuffer('CAMPOS: ${campos.length}\n');
    for (final e in campos.entries) {
      final v = e.value.replaceAll('\n', ' / ');
      b.writeln('${e.key} = ${v.length > 60 ? '${v.substring(0, 60)}…' : v}');
    }
    final lineas = fichaDesdePdf(campos);
    b.writeln('\nLINEAS: ${lineas.length}');
    for (final l in lineas) {
      b.writeln('${l.bloque} | ${l.campo}');
    }
    b.writeln('\nCONJUROS: ${conjurosDesdePdf(campos).length}');
    b.writeln('RANURAS: ${ranurasDesdePdf(campos)}');
    File('datos-reales/hoja-campos.txt').writeAsStringSync(b.toString());
    // ignore: avoid_print
    print('campos ${campos.length}, lineas ${lineas.length}');
  });
}
