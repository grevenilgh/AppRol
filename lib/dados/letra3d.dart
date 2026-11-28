import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'poliedros.dart';

final _compuestos = <String, TextPainter>{};

/// Escribe [texto] tumbado sobre una cara de un poliedro: centrado en
/// [sitio] (ya en la pantalla), con la parte de arriba hacia [arriba] y
/// deformado según hacia dónde mira la cara ([normal]). [alto] es la altura
/// de la letra en píxeles.
void escribirEnCara(
  Canvas c,
  String texto,
  Offset sitio,
  V3 arriba,
  V3 normal,
  double alto,
  TextStyle estilo,
) {
  // Se compone una vez a un tamaño fijo y se escala al pintar.
  const base = 40.0;
  final tp = _compuestos.putIfAbsent(
    '$texto|${estilo.fontFamily}|${estilo.fontWeight?.value}|'
        '${estilo.color?.toARGB32()}',
    () => TextPainter(
      text: TextSpan(
        text: texto,
        style: estilo.copyWith(fontSize: base, height: 1, letterSpacing: 0),
      ),
      textDirection: TextDirection.ltr,
    )..layout(),
  );
  // En la pantalla la y va hacia abajo: «abajo» del texto es lo contrario
  // de «arriba», y la derecha sale de abajo × normal.
  final abajo = -(arriba - normal * arriba.dot(normal)).unidad;
  final derecha = abajo.cross(normal);
  final k = alto / base;
  c.save();
  c.transform(
    Float64List.fromList([
      derecha.x * k, derecha.y * k, 0, 0, //
      abajo.x * k, abajo.y * k, 0, 0, //
      0, 0, 1, 0, //
      sitio.dx, sitio.dy, 0, 1,
    ]),
  );
  tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
  c.restore();
}
