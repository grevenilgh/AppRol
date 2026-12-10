import 'package:flutter/material.dart';

import 'adornos.dart';
import 'estilo.dart';
import 'fondo.dart';
import 'fondo_clases.dart' show emblemaDeClase;

/// Una pantallita de la app pintada con el tema [t], para elegirlo en
/// Ajustes viendo cómo queda (lo pidió el usuario): el fondo, la cabecera
/// con el nombre, las chapas de CA y PG, dos tarjetas y la barra de abajo.
/// Se dibuja a 200 × 330 y se encoge al hueco que haya.
class MiniaturaTema extends StatelessWidget {
  const MiniaturaTema(this.t, {super.key});

  final Estilo t;

  @override
  Widget build(BuildContext context) {
    final emblema = emblemaDeClase[t.clase];
    Widget tarjeta(String dibujo, String titulo, String linea) => Marco(
      t,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: [
          Emblema(t, Icons.circle, dibujo: dibujo, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, maxLines: 1, style: t.titulo(11.5)),
                const SizedBox(height: 2),
                Text(linea, maxLines: 1, style: t.texto(10, c: t.suave)),
              ],
            ),
          ),
        ],
      ),
    );
    Widget chapa(String texto) => Expanded(
      child: CustomPaint(
        painter: PlacaPainter(t, false),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Center(child: Text(texto, style: t.titulo(9.5))),
        ),
      ),
    );
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: 200,
        height: 330,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: FondoPainter(t))),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: CustomPaint(
                      painter: PlacaPainter(t, true),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 5,
                        ),
                        child: Text(
                          'Mamacita',
                          style: t.titulo(12.5, c: t.acentoTinta),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      chapa('CA 16'),
                      const SizedBox(width: 6),
                      chapa('PG 63'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Divisor(t),
                  const SizedBox(height: 6),
                  tarjeta('lorc-broadsword', 'Daga', '+6 · 1d4+3'),
                  const SizedBox(height: 7),
                  tarjeta('lorc-fireball', 'Bola de fuego', 'Nivel 3 · 8d6'),
                  const SizedBox(height: 7),
                  tarjeta(emblema ?? 'lorc-gems', 'Anillo', 'Mágico · raro'),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 34,
              child: CustomPaint(painter: BarraPainter(t)),
            ),
          ],
        ),
      ),
    );
  }
}
