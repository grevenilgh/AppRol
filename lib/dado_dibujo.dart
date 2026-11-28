import 'dart:math';

import 'package:flutter/material.dart';

import 'estilo.dart';

// Los dados dibujados en plano, vistos desde arriba: cada uno con la silueta
// y las caras que se le ven a ese poliedro al caer sobre la mesa, sombreadas
// según hacia dónde miran para que tengan volumen.

List<Offset> _poligono(int n, double r, {double giro = -pi / 2}) => [
  for (var i = 0; i < n; i++)
    Offset(cos(giro + i * 2 * pi / n), sin(giro + i * 2 * pi / n)) * r,
];

Path _camino(List<Offset> pts) => Path()..addPolygon(pts, true);

/// Dibuja un dado de [caras] caras centrado en [o], de radio [r], girado
/// [giro] radianes y con [numero] en la cara de arriba.
void pintarDado(
  Canvas c,
  Estilo e,
  int caras,
  Offset o,
  double r,
  String numero, {
  double giro = 0,
  bool sombra = true,
}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);

  // Las caras que se ven: la primera es la de arriba, la del número.
  late final List<Offset> fuera;
  final vistas = <List<Offset>>[];
  switch (caras) {
    case 4:
      // Una pirámide vista desde la punta: tres caras que se juntan en el
      // centro. No tiene cara de arriba; el número va en un redondel.
      fuera = _poligono(3, r * 1.12);
      for (var i = 0; i < 3; i++) {
        vistas.add([Offset.zero, fuera[i], fuera[(i + 1) % 3]]);
      }
    case 6:
      fuera = _poligono(4, r, giro: -3 * pi / 4);
      final dentro = _poligono(4, r * 0.72, giro: -3 * pi / 4);
      vistas.add(dentro);
      for (var i = 0; i < 4; i++) {
        final j = (i + 1) % 4;
        vistas.add([fuera[i], fuera[j], dentro[j], dentro[i]]);
      }
    case 8:
      fuera = _poligono(6, r);
      vistas
        ..add([fuera[0], fuera[2], fuera[4]])
        ..add([fuera[0], fuera[1], fuera[2]])
        ..add([fuera[2], fuera[3], fuera[4]])
        ..add([fuera[4], fuera[5], fuera[0]]);
    case 10 || 100:
      fuera = [
        Offset(0, -r),
        Offset(r * 0.88, -r * 0.18),
        Offset(r * 0.88, r * 0.22),
        Offset(0, r),
        Offset(-r * 0.88, r * 0.22),
        Offset(-r * 0.88, -r * 0.18),
      ];
      final k = [
        Offset(0, -r),
        Offset(r * 0.5, r * 0.12),
        Offset(0, r * 0.5),
        Offset(-r * 0.5, r * 0.12),
      ];
      vistas
        ..add(k)
        ..add([fuera[0], fuera[1], fuera[2], k[1]])
        ..add([k[1], fuera[2], fuera[3], k[2]])
        ..add([k[2], fuera[3], fuera[4], k[3]])
        ..add([k[3], fuera[4], fuera[5], fuera[0]]);
    case 12:
      fuera = _poligono(10, r);
      final dentro = _poligono(5, r * 0.6);
      vistas.add(dentro);
      for (var i = 0; i < 5; i++) {
        vistas.add([
          dentro[i],
          fuera[i * 2],
          fuera[i * 2 + 1],
          fuera[(i * 2 + 2) % 10],
          dentro[(i + 1) % 5],
        ]);
      }
    default:
      fuera = _poligono(6, r);
      final dentro = _poligono(3, r * 0.58);
      vistas.add(dentro);
      for (var i = 0; i < 3; i++) {
        vistas
          ..add([dentro[i], fuera[i * 2], fuera[i * 2 + 1]])
          ..add([dentro[i], fuera[i * 2 + 1], dentro[(i + 1) % 3]])
          ..add([dentro[i], fuera[(i * 2 + 5) % 6], fuera[i * 2]]);
      }
  }

  final silueta = _camino(fuera);
  if (sombra) {
    c.drawPath(
      silueta.shift(Offset(r * 0.07, r * 0.13)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.16),
    );
  }
  c.drawPath(
    silueta,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [e.dado1, e.dado2],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
  );
  // La luz viene de arriba a la izquierda de la pantalla, gire como gire el
  // dado: cada cara se aclara o se oscurece según hacia dónde mira.
  const lx = -0.6, ly = -0.8;
  final luz = Offset(
    cos(-giro) * lx - sin(-giro) * ly,
    sin(-giro) * lx + cos(-giro) * ly,
  );
  final linea = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.8, r * 0.04)
    ..strokeJoin = StrokeJoin.round
    ..color = e.dadoTinta.withValues(alpha: 0.45);
  for (var i = 0; i < vistas.length; i++) {
    final cara = vistas[i];
    final centro = cara.reduce((a, b) => a + b) / cara.length.toDouble();
    final k = i == 0 && caras != 4
        ? 0.3
        : (centro.dx * luz.dx + centro.dy * luz.dy) / r * 0.75;
    final camino = _camino(cara);
    c.drawPath(
      camino,
      Paint()
        ..color = (k > 0 ? Colors.white : Colors.black).withValues(
          alpha: min(0.5, k.abs() * 0.7),
        ),
    );
    c.drawPath(camino, linea);
  }
  c.drawPath(
    silueta,
    linea
      ..strokeWidth = max(1, r * 0.055)
      ..color = e.dadoTinta.withValues(alpha: 0.85),
  );

  if (numero.isNotEmpty) {
    if (caras == 4) {
      c.drawCircle(Offset.zero, r * 0.36, Paint()..color = e.dado1);
      c.drawCircle(Offset.zero, r * 0.36, linea..strokeWidth = r * 0.04);
    }
    final escala = caras == 4
        ? 0.5
        : caras == 6
        ? 0.78
        : numero.length > 1
        ? 0.44
        : 0.54;
    final tp = TextPainter(
      text: TextSpan(
        text: numero,
        style: e.titulo(r * escala, c: e.dadoTinta, w: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
  }
  c.restore();
}

/// Un dado suelto, para botones y listas.
class DadoIcono extends StatelessWidget {
  const DadoIcono(this.e, this.caras, {super.key, this.size = 34});

  final Estilo e;
  final int caras;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DadoIconoPainter(e, caras),
  );
}

class _DadoIconoPainter extends CustomPainter {
  const _DadoIconoPainter(this.e, this.caras);

  final Estilo e;
  final int caras;

  @override
  void paint(Canvas c, Size s) => pintarDado(
    c,
    e,
    caras,
    s.center(Offset.zero),
    s.width / 2,
    '',
    sombra: false,
  );

  @override
  bool shouldRepaint(_DadoIconoPainter old) =>
      old.e != e || old.caras != caras;
}
