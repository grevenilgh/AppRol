import 'dart:math';

import 'package:flutter/material.dart';

import 'adornos.dart';
import 'estilo.dart';
import 'fondo_clases.dart';

/// El fondo de toda la pantalla, dibujado: sin imágenes.
class FondoPainter extends CustomPainter {
  const FondoPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) {
    conTinte(c, s, tema, () => _pintarSinTinte(c, s));
    // Los temas de clase: sus motivos, con los colores ya teñidos.
    c.save();
    c.clipRect(Offset.zero & s);
    pintarMotivosDeClase(c, s, tema);
    c.restore();
  }

  void _pintarSinTinte(Canvas c, Size s) {
    final r = Offset.zero & s;
    final rnd = Random(7);
    c.save();
    c.clipRect(r);
    switch (e.fondo) {
      case Fondo.pergamino:
        _pergamino(c, s, r, rnd);
      case Fondo.cuero:
        _cuero(c, s, r, rnd);
      case Fondo.noche:
        _noche(c, s, r, rnd);
    }
    c.restore();
  }

  void _pergamino(Canvas c, Size s, Rect r, Random rnd) {
    c.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.25),
          radius: 1.15,
          colors: [Color(0xFFF4E8C8), Color(0xFFE7D5A9), Color(0xFFC4A871)],
          stops: [0, 0.62, 1],
        ).createShader(r),
    );
    // Manchas de humedad.
    for (var i = 0; i < 14; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
        30 + rnd.nextDouble() * 70,
        Paint()
          ..color = const Color(0xFF7A5A2C).withValues(alpha: 0.05)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
      );
    }
    // Fibras del papel.
    final fibra = Paint()
      ..strokeWidth = 0.6
      ..color = const Color(0xFF6B4A22).withValues(alpha: 0.08);
    for (var i = 0; i < 320; i++) {
      final o = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height);
      final a = rnd.nextDouble() * pi;
      final l = 4 + rnd.nextDouble() * 14;
      c.drawLine(o, o + Offset(cos(a) * l, sin(a) * l * 0.3), fibra);
    }
    // Una rosa de los vientos a tinta, como en la esquina de un mapa (los
    // temas de clase ponen ahí su emblema).
    if (tema.clase == null) _rosa(c, s);
    _orla(c, r);
  }

  void _rosa(Canvas c, Size s) {
    final o = Offset(s.width * 0.76, s.height * 0.8);
    final R = s.width * 0.3;
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF5A3A18).withValues(alpha: 0.2);
    c.drawCircle(o, R, tinta);
    c.drawCircle(o, R * 0.93, tinta);
    c.drawCircle(o, R * 0.5, tinta);
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8 - pi / 2;
      final largo =
          R *
          (i % 4 == 0
              ? 1.18
              : i.isEven
              ? 0.82
              : 0.5);
      final punta = o + Offset(cos(a), sin(a)) * largo;
      final ala = R * 0.11;
      final izq = o + Offset(cos(a - pi / 2), sin(a - pi / 2)) * ala;
      final der = o + Offset(cos(a + pi / 2), sin(a + pi / 2)) * ala;
      c.drawPath(
        Path()
          ..moveTo(izq.dx, izq.dy)
          ..lineTo(punta.dx, punta.dy)
          ..lineTo(o.dx, o.dy)
          ..close(),
        Paint()..color = const Color(0xFF5A3A18).withValues(alpha: 0.1),
      );
      c.drawPath(
        Path()
          ..moveTo(izq.dx, izq.dy)
          ..lineTo(punta.dx, punta.dy)
          ..lineTo(der.dx, der.dy),
        tinta,
      );
    }
    for (var i = 0; i < 72; i++) {
      final d = Offset(cos(i * pi / 36), sin(i * pi / 36));
      c.drawLine(o + d * (R * 0.93), o + d * R, tinta);
    }
  }

  void _orla(Canvas c, Rect r) {
    // Los bordes quemados y la orla del pliego.
    c.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 70
        ..color = const Color(0xFF5A3410).withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
    );
    final orla = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF6A4420).withValues(alpha: 0.6);
    c.drawPath(muesca(r.deflate(7), 14), orla);
    c.drawPath(muesca(r.deflate(10.5), 12), orla..strokeWidth = 0.5);
    for (final p in [
      r.deflate(7).topLeft,
      r.deflate(7).topRight,
      r.deflate(7).bottomLeft,
      r.deflate(7).bottomRight,
    ]) {
      c.drawPath(rombo(p, 4), Paint()..color = const Color(0xFF8C1C13));
    }
  }

  void _cuero(Canvas c, Size s, Rect r, Random rnd) {
    c.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.3),
          radius: 1.2,
          colors: [Color(0xFF3F2718), Color(0xFF21140C), Color(0xFF0E0704)],
          stops: [0, 0.6, 1],
        ).createShader(r),
    );
    // El grano del cuero.
    for (var i = 0; i < 1100; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
        0.5 + rnd.nextDouble() * 0.9,
        Paint()
          ..color = (rnd.nextBool() ? Colors.black : const Color(0xFF8A6238))
              .withValues(alpha: 0.11),
      );
    }
    // Un rombeado repujado, como la tapa de un libro antiguo.
    c.save();
    c.clipRect(r.deflate(16));
    final hondo = Paint()
      ..strokeWidth = 1.2
      ..color = Colors.black.withValues(alpha: 0.28);
    final luz = Paint()
      ..strokeWidth = 0.7
      ..color = const Color(0xFFC9A24B).withValues(alpha: 0.1);
    const paso = 44.0;
    for (var x = -s.height; x < s.width + s.height; x += paso) {
      for (final dir in [1.0, -1.0]) {
        final a = Offset(x, 0);
        final b = Offset(x + dir * s.height * 0.62, s.height);
        c.drawLine(a, b, hondo);
        c.drawLine(a + const Offset(1.2, 0), b + const Offset(1.2, 0), luz);
      }
    }
    c.restore();
    // Filetes de oro y esquineras de latón.
    final oro = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = oro2.withValues(alpha: 0.8);
    c.drawPath(muesca(r.deflate(6), 16), oro);
    c.drawPath(
      muesca(r.deflate(10), 14),
      oro
        ..strokeWidth = 0.6
        ..color = oro2.withValues(alpha: 0.45),
    );
    for (final (o, sx, sy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      esquinera(c, o, sx, sy, 34);
    }
  }

  void _noche(Canvas c, Size s, Rect r, Random rnd) {
    c.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1450), Color(0xFF0C0A22), Color(0xFF05040F)],
          stops: [0, 0.55, 1],
        ).createShader(r),
    );
    // Nebulosas.
    for (final (x, y, rad, color) in const [
      (0.12, 0.16, 150.0, Color(0x556F3FD0)),
      (0.95, 0.5, 170.0, Color(0x332FB7C4)),
      (0.3, 0.9, 160.0, Color(0x33B04FC0)),
    ]) {
      c.drawCircle(
        Offset(s.width * x, s.height * y),
        rad,
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
      );
    }
    for (var i = 0; i < 170; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
        0.4 + rnd.nextDouble() * 1.1,
        Paint()
          ..color = Colors.white.withValues(
            alpha: 0.15 + rnd.nextDouble() * 0.5,
          ),
      );
    }
    // Unas pocas estrellas con destello.
    final destello = Paint()
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.75);
    for (var i = 0; i < 9; i++) {
      final o = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height);
      final t = 3 + rnd.nextDouble() * 4;
      c.drawLine(o - Offset(t, 0), o + Offset(t, 0), destello);
      c.drawLine(o - Offset(0, t), o + Offset(0, t), destello);
      c.drawCircle(o, 1.2, Paint()..color = Colors.white);
    }
    if (tema.clase != null) return;
    // Una constelación.
    final astros = [
      for (final (x, y) in const [
        (0.58, 0.87),
        (0.7, 0.82),
        (0.8, 0.88),
        (0.9, 0.8),
        (0.84, 0.72),
        (0.7, 0.82),
      ])
        Offset(s.width * x, s.height * y),
    ];
    c.drawPath(
      Path()..addPolygon(astros, false),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.4),
    );
    for (final a in astros) {
      c.drawCircle(a, 2, Paint()..color = const Color(0xFFBFF6F8));
    }
    // Un círculo de invocación con sus runas, tenue, detrás de todo.
    final o = Offset(s.width / 2, s.height * 0.42);
    final R = s.width * 0.62;
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF8C7BFF).withValues(alpha: 0.2);
    c.drawCircle(o, R, trazo);
    c.drawCircle(o, R * 0.86, trazo);
    c.drawCircle(o, R * 0.5, trazo);
    for (var k = 0; k < 2; k++) {
      final tri = Path();
      for (var i = 0; i < 3; i++) {
        final a = -pi / 2 + k * pi + i * 2 * pi / 3;
        final p = o + Offset(cos(a), sin(a)) * (R * 0.86);
        i == 0 ? tri.moveTo(p.dx, p.dy) : tri.lineTo(p.dx, p.dy);
      }
      c.drawPath(tri..close(), trazo);
    }
    for (var i = 0; i < 28; i++) {
      final a = i * 2 * pi / 28;
      runa(
        c,
        o + Offset(cos(a), sin(a)) * (R * 0.93),
        R * 0.04,
        a + pi / 2,
        trazo,
        rnd,
      );
    }
  }

  @override
  bool shouldRepaint(FondoPainter old) => old.tema != tema;
}
