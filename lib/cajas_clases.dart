import 'dart:math';

import 'package:flutter/material.dart';

import 'adornos.dart' show puntadas, runa;
import 'estilo.dart';

// Las cajas de los temas de clase: cada clase tiene su silueta (las
// tarjetas, los botones y las pestañas) y sus adornos de esquina. Lo pidió
// el usuario: que los temas no cambien solo colores y fondos, «sino las
// cajas, las esquinas, los detalles».
//
// Se pintan con los colores ya teñidos del tema; los temas de siempre
// siguen con su papel, su cuero o su cristal (adornos.dart).

/// La silueta de la caja de [clase] dentro de [r]. [k] es el tamaño de las
/// esquinas (unos 12 en las tarjetas, 5 en los botones).
Path contornoDeClase(String clase, Rect r, double k) {
  final l = r.left, t = r.top, rr = r.right, b = r.bottom;
  switch (clase) {
    case 'Bárbaro':
      // Bordes desiguales, como cuero cortado a hacha.
      final rnd = Random(r.width.round() * 7 + r.height.round());
      final p = Path();
      final paso = max(7.0, k * 0.8);
      final puntos = <Offset>[];
      void lado(Offset a, Offset z, Offset adentro) {
        final n = max(2, ((z - a).distance / paso).round());
        for (var i = 0; i < n; i++) {
          final q = Offset.lerp(a, z, i / n)!;
          puntos.add(q + adentro * (rnd.nextDouble() * k * 0.22));
        }
      }

      final c = k * 0.5;
      lado(Offset(l + c, t), Offset(rr - c, t), const Offset(0, 1));
      lado(Offset(rr, t + c), Offset(rr, b - c), const Offset(-1, 0));
      lado(Offset(rr - c, b), Offset(l + c, b), const Offset(0, -1));
      lado(Offset(l, b - c), Offset(l, t + c), const Offset(1, 0));
      p.addPolygon(puntos, true);
      return p;
    case 'Bardo':
      // Esquinas curvadas hacia dentro, como una entrada de teatro.
      return Path()
        ..moveTo(l + k, t)
        ..lineTo(rr - k, t)
        ..arcToPoint(Offset(rr, t + k), radius: Radius.circular(k))
        ..lineTo(rr, b - k)
        ..arcToPoint(Offset(rr - k, b), radius: Radius.circular(k))
        ..lineTo(l + k, b)
        ..arcToPoint(Offset(l, b - k), radius: Radius.circular(k))
        ..lineTo(l, t + k)
        ..arcToPoint(Offset(l + k, t), radius: Radius.circular(k))
        ..close();
    case 'Brujo':
      // Esquinas cortadas y una muesca en punta a cada lado.
      final m = (t + b) / 2;
      final n = min(k * 0.55, r.height * 0.18);
      return Path()
        ..moveTo(l + k, t)
        ..lineTo(rr - k, t)
        ..lineTo(rr, t + k)
        ..lineTo(rr, m - n)
        ..lineTo(rr - n, m)
        ..lineTo(rr, m + n)
        ..lineTo(rr, b - k)
        ..lineTo(rr - k, b)
        ..lineTo(l + k, b)
        ..lineTo(l, b - k)
        ..lineTo(l, m + n)
        ..lineTo(l + n, m)
        ..lineTo(l, m - n)
        ..lineTo(l, t + k)
        ..close();
    case 'Clérigo':
      // Un arco de vitral arriba.
      final a = min(k * 2, r.height * 0.45);
      return Path()..addRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: Radius.elliptical(a * 1.4, a),
          topRight: Radius.elliptical(a * 1.4, a),
          bottomLeft: const Radius.circular(2),
          bottomRight: const Radius.circular(2),
        ),
      );
    case 'Druida':
      // Forma de hoja: dos esquinas muy redondas y dos casi en punta.
      final g = min(k * 1.8, r.height * 0.48);
      return Path()..addRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: Radius.circular(g),
          bottomRight: Radius.circular(g),
          topRight: Radius.circular(k * 0.25),
          bottomLeft: Radius.circular(k * 0.25),
        ),
      );
    case 'Explorador':
      // Un mapa con la esquina de abajo doblada.
      final d = min(k * 1.3, r.height * 0.4);
      return Path()
        ..moveTo(l, t)
        ..lineTo(rr, t)
        ..lineTo(rr, b - d)
        ..lineTo(rr - d, b)
        ..lineTo(l, b)
        ..close();
    case 'Guerrero':
      // Una placa de armadura, octogonal.
      final c = k * 0.8;
      return Path()
        ..moveTo(l + c, t)
        ..lineTo(rr - c, t)
        ..lineTo(rr, t + c)
        ..lineTo(rr, b - c)
        ..lineTo(rr - c, b)
        ..lineTo(l + c, b)
        ..lineTo(l, b - c)
        ..lineTo(l, t + c)
        ..close();
    case 'Hechicero':
      // Garras: las esquinas salen en punta, como uñas de dragón.
      final d = r.deflate(k * 0.3);
      final c = k * 0.7;
      return Path()
        ..moveTo(d.left + c, d.top)
        ..lineTo(d.right - c, d.top)
        ..quadraticBezierTo(d.right - c * 0.2, d.top, rr, t)
        ..quadraticBezierTo(d.right, d.top + c * 0.2, d.right, d.top + c)
        ..lineTo(d.right, d.bottom - c)
        ..quadraticBezierTo(d.right, d.bottom - c * 0.2, rr, b)
        ..quadraticBezierTo(d.right - c * 0.2, d.bottom, d.right - c, d.bottom)
        ..lineTo(d.left + c, d.bottom)
        ..quadraticBezierTo(d.left + c * 0.2, d.bottom, l, b)
        ..quadraticBezierTo(d.left, d.bottom - c * 0.2, d.left, d.bottom - c)
        ..lineTo(d.left, d.top + c)
        ..quadraticBezierTo(d.left, d.top + c * 0.2, l, t)
        ..quadraticBezierTo(d.left + c * 0.2, d.top, d.left + c, d.top)
        ..close();
    case 'Mago':
      return Path()
        ..addRRect(RRect.fromRectAndRadius(r, Radius.circular(k * 0.9)));
    case 'Monje':
      return Path()
        ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)));
    case 'Paladín':
      // Un escudo heráldico: esquinas de arriba cortadas y punta abajo.
      final p = min(k * 0.7, r.height * 0.22);
      final c = k * 0.5;
      return Path()
        ..moveTo(l + c, t)
        ..lineTo(rr - c, t)
        ..lineTo(rr, t + c)
        ..lineTo(rr, b - p)
        ..quadraticBezierTo(rr - r.width * 0.25, b - p, (l + rr) / 2, b)
        ..quadraticBezierTo(l + r.width * 0.25, b - p, l, b - p)
        ..lineTo(l, t + c)
        ..close();
    case 'Pícaro':
      // Dos esquinas cortadas en diagonal, como de una hoja de cuchillo.
      final c = k * 1.1;
      return Path()
        ..moveTo(l + c, t)
        ..lineTo(rr, t)
        ..lineTo(rr, b - c)
        ..lineTo(rr - c, b)
        ..lineTo(l, b)
        ..lineTo(l, t + c)
        ..close();
  }
  return Path()..addRect(r);
}

Paint _relleno(Estilo e, Rect r, {double luz = 0.1}) {
  final claro = e.brillo == Brightness.light;
  final arriba = Color.lerp(e.tarjeta, Colors.white, claro ? 0.45 : luz)!;
  final abajo = Color.lerp(
    e.tarjeta,
    claro ? e.borde : Colors.black,
    claro ? 0.12 : 0.3,
  )!;
  return Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [arriba, abajo],
    ).createShader(r);
}

Paint _linea(Color c, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = c;

/// Una tarjeta (Marco) de un tema de clase.
void pintarCajaDeClase(Canvas c, Size s, Estilo e) {
  final clase = e.clase!;
  final r = Offset.zero & s;
  const k = 13.0;
  final p = contornoDeClase(clase, r, k);
  final claro = e.brillo == Brightness.light;
  // Sombra.
  c.drawPath(
    p.shift(const Offset(0, 3)),
    Paint()
      ..color = (claro ? e.borde : Colors.black).withValues(
        alpha: claro ? 0.35 : 0.6,
      )
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  c.drawPath(p, _relleno(e, r));
  // Un poco de luz en el borde, por dentro.
  c.save();
  c.clipPath(p);
  c.drawPath(
    p,
    _linea(e.borde.withValues(alpha: claro ? 0.25 : 0.2), 10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
  );
  c.restore();
  // El filete y su doble por dentro.
  c.drawPath(p, _linea(e.borde, 1.3));
  final dentro = contornoDeClase(clase, r.deflate(4.5), k * 0.8);
  if (clase == 'Mago' || clase == 'Explorador') {
    _discontinua(
      c,
      dentro,
      _linea(e.borde.withValues(alpha: 0.7), 0.8),
      clase == 'Mago' ? 1.2 : 5,
      4,
    );
  } else if (clase == 'Pícaro') {
    puntadas(
      c,
      r.deflate(5.5),
      Paint()
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round
        ..color = e.acento.withValues(alpha: 0.5),
    );
  } else if (clase != 'Bárbaro' && clase != 'Monje') {
    c.drawPath(dentro, _linea(e.borde.withValues(alpha: 0.55), 0.6));
  }
  _esquinas(c, r, e, clase, k);
}

/// Un botón, chapa o pestaña (Placa) de un tema de clase.
void pintarPlacaDeClase(Canvas c, Size s, Estilo e, bool on) {
  final clase = e.clase!;
  final r = Offset.zero & s;
  final k = min(7.0, s.height * 0.28);
  final p = contornoDeClase(clase, r, k);
  if (!on) {
    c.drawPath(p, Paint()..color = e.tarjeta.withValues(alpha: 0.72));
    c.drawPath(p, _linea(e.borde, 1));
    return;
  }
  c.drawPath(
    p.shift(const Offset(0, 2.5)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  c.drawPath(
    p,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(e.acento, Colors.white, 0.18)!,
          e.acento,
          Color.lerp(e.acento, Colors.black, 0.25)!,
        ],
      ).createShader(r),
  );
  c.drawPath(p, _linea(Color.lerp(e.acento, Colors.black, 0.4)!, 1));
  c.drawPath(
    contornoDeClase(clase, r.deflate(2.5), k * 0.7),
    _linea(e.acentoTinta.withValues(alpha: 0.35), 0.7),
  );
}

void _discontinua(Canvas c, Path p, Paint pincel, double on, double off) {
  for (final m in p.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      c.drawPath(m.extractPath(d, d + on), pincel);
    }
  }
}

/// Los adornos de las esquinas de cada clase. Regla (el usuario vio que
/// pisaban el texto): todo cabe en un cuadrado de ~12 px pegado a la
/// esquina, o va en la parte recortada de la caja (las muescas del brujo,
/// las esquinas curvas del bardo), que queda fuera del texto. Marco además
/// deja más margen dentro en los temas de clase.
void _esquinas(Canvas c, Rect r, Estilo e, String clase, double k) {
  final acento = e.acento;
  final borde = e.borde;
  final esquinas = [
    (r.topLeft, 1.0, 1.0),
    (r.topRight, -1.0, 1.0),
    (r.bottomLeft, 1.0, -1.0),
    (r.bottomRight, -1.0, -1.0),
  ];
  void clavo(Offset o, [double rr = 2.2]) {
    c.drawCircle(
      o + const Offset(0.5, 0.8),
      rr,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    c.drawCircle(
      o,
      rr,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [
            Colors.white.withValues(alpha: 0.9),
            borde,
            Colors.black.withValues(alpha: 0.6),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: o, radius: rr)),
    );
  }

  switch (clase) {
    case 'Bárbaro':
      // Un fleje de hierro cruzando cada esquina, con un clavo.
      for (final (o, sx, sy) in esquinas) {
        final a = o + Offset(sx * 13, 0);
        final b = o + Offset(0, sy * 13);
        c.drawLine(a, b, _linea(Colors.black.withValues(alpha: 0.55), 5));
        c.drawLine(a, b, _linea(borde.withValues(alpha: 0.9), 3.2));
        clavo(Offset.lerp(a, b, 0.5)!, 1.9);
      }
    case 'Bardo':
      // Un rizo de filigrana DENTRO de cada esquina curva (fuera de la
      // caja), y un punto donde acaba la curva.
      for (final (o, sx, sy) in esquinas) {
        final centro = o + Offset(sx * 4.6, sy * 4.6);
        final rizo = Path();
        for (var i = 0; i <= 36; i++) {
          final a = i / 36 * pi * 3;
          final rad = 4.2 * (1 - i / 42);
          final q = centro + Offset(cos(a) * rad * sx, sin(a) * rad * sy);
          i == 0 ? rizo.moveTo(q.dx, q.dy) : rizo.lineTo(q.dx, q.dy);
        }
        c.drawPath(rizo, _linea(acento.withValues(alpha: 0.85), 1));
      }
    case 'Brujo':
      // Un ojo pequeño metido en cada muesca, y una runa en las esquinas.
      final m = r.center.dy;
      final n = min(k * 0.55, r.height * 0.18);
      for (final (x, lado) in [(r.left, 1.0), (r.right, -1.0)]) {
        final o = Offset(x + lado * n * 0.42, m);
        final ojo = Path()
          ..moveTo(o.dx, o.dy - 3.6)
          ..quadraticBezierTo(o.dx + 2.4, o.dy, o.dx, o.dy + 3.6)
          ..quadraticBezierTo(o.dx - 2.4, o.dy, o.dx, o.dy - 3.6);
        c.drawPath(ojo, Paint()..color = acento.withValues(alpha: 0.9));
        c.drawCircle(o, 0.9, Paint()..color = e.tarjeta);
      }
      final rnd = Random(3);
      for (final (o, sx, sy) in esquinas) {
        runa(
          c,
          o + Offset(sx * 6.5, sy * 6.5),
          2.2,
          0,
          _linea(acento.withValues(alpha: 0.75), 0.8),
          rnd,
        );
      }
    case 'Clérigo':
      // Un sol pequeño en lo alto del arco (los rayos salen hacia fuera) y
      // dos cruces en las esquinas de abajo.
      final sol = Offset(r.center.dx, r.top + 0.5);
      for (var i = 0; i < 9; i++) {
        final a = pi + (i + 0.5) * pi / 9;
        final d = Offset(cos(a), sin(a));
        c.drawLine(
          sol + d * 4.5,
          sol + d * 8,
          _linea(acento.withValues(alpha: 0.7), 1),
        );
      }
      c.drawCircle(sol, 3.2, Paint()..color = acento);
      for (final (o, sx, sy) in esquinas.skip(2)) {
        final q = o + Offset(sx * 7, sy * 7);
        c.drawLine(
          q - const Offset(2.8, 0),
          q + const Offset(2.8, 0),
          _linea(acento, 1.4),
        );
        c.drawLine(
          q - const Offset(0, 2.8),
          q + const Offset(0, 2.8),
          _linea(acento, 1.4),
        );
      }
    case 'Druida':
      // Una ramita de tres hojas pegada al canto, en las dos esquinas en
      // punta (arriba a la derecha y abajo a la izquierda).
      for (final (o, sx, sy) in [esquinas[1], esquinas[2]]) {
        final base = o + Offset(sx * 3, sy * 3.5);
        final punta = base + Offset(sx * 18, 0);
        c.drawLine(base, punta, _linea(borde, 1));
        for (final (f, lado) in [(0.4, 1.0), (0.65, -1.0), (0.92, 1.0)]) {
          final q = Offset.lerp(base, punta, f)!;
          c.save();
          c.translate(q.dx, q.dy);
          c.rotate(
            sx > 0 ? (lado > 0 ? -0.5 : 0.5) : pi + (lado > 0 ? 0.5 : -0.5),
          );
          c.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(3, -2.6, 6.5, 0)
              ..quadraticBezierTo(3, 2.6, 0, 0),
            Paint()..color = acento.withValues(alpha: 0.85),
          );
          c.restore();
        }
      }
    case 'Explorador':
      // La esquina doblada, con su sombra, y una rosa de brújula diminuta.
      final d = min(k * 1.3, r.height * 0.4);
      final pl = Path()
        ..moveTo(r.right, r.bottom - d)
        ..lineTo(r.right - d, r.bottom - d)
        ..lineTo(r.right - d, r.bottom)
        ..close();
      c.drawPath(
        pl.shift(const Offset(-1, -1)),
        Paint()..color = Colors.black.withValues(alpha: 0.15),
      );
      c.drawPath(pl, Paint()..color = Color.lerp(e.tarjeta, e.borde, 0.35)!);
      c.drawPath(pl, _linea(borde, 1));
      final o = r.topLeft + const Offset(7.5, 7.5);
      c.drawCircle(o, 2.6, _linea(acento.withValues(alpha: 0.8), 0.8));
      c.drawLine(
        o - const Offset(0, 5),
        o + const Offset(0, 5),
        _linea(acento, 0.8),
      );
      c.drawLine(
        o - const Offset(5, 0),
        o + const Offset(5, 0),
        _linea(acento, 0.8),
      );
    case 'Guerrero':
      // Remaches en los ocho cortes de la placa, pegados al canto.
      final cc = k * 0.8;
      for (final (o, sx, sy) in esquinas) {
        clavo(o + Offset(sx * (cc + 3.5), sy * 3.8));
        clavo(o + Offset(sx * 3.8, sy * (cc + 3.5)));
      }
    case 'Hechicero':
      // Una llamita en la punta de cada garra.
      for (final (o, sx, sy) in esquinas) {
        final q = o + Offset(sx * 5.5, sy * 5.5);
        c.save();
        c.translate(q.dx, q.dy);
        c.scale(0.62);
        final llama = Path()
          ..moveTo(0, 4)
          ..quadraticBezierTo(-5, 0, -1, -7)
          ..quadraticBezierTo(1, -2, 3, -4)
          ..quadraticBezierTo(5, 1, 0, 4);
        c.drawPath(
          llama,
          Paint()
            ..color = const Color(0xFFFF9A4A).withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        c.drawPath(llama, Paint()..color = acento);
        c.restore();
      }
    case 'Mago':
      // Una estrella de cuatro puntas en cada esquina.
      for (final (o, sx, sy) in esquinas) {
        _estrella4(c, o + Offset(sx * 7, sy * 7), 3.6, Paint()..color = acento);
      }
    case 'Monje':
      // Una pincelada fina de tinta sobre el canto de arriba y un sello rojo
      // pequeño en la esquina de abajo.
      final rnd = Random(r.width.round());
      for (var i = 0; i < 24; i++) {
        final x = r.left + 8 + i * 2;
        final grosor = 1.6 * sin(i / 24 * pi) + 0.5;
        c.drawCircle(
          Offset(x, r.top + 3.2 + rnd.nextDouble() * 0.4),
          grosor,
          Paint()..color = e.tinta.withValues(alpha: 0.55),
        );
      }
      final sello = Rect.fromLTWH(r.right - 13, r.bottom - 13, 8, 8);
      c.drawRRect(
        RRect.fromRectAndRadius(sello, const Radius.circular(1)),
        Paint()..color = const Color(0xFFB3261E).withValues(alpha: 0.85),
      );
      c.drawRect(
        sello.deflate(1.8),
        _linea(const Color(0xFFFBE3C8).withValues(alpha: 0.8), 0.6),
      );
    case 'Paladín':
      // Cruces patadas pequeñas en las esquinas de arriba y en la punta.
      void cruz(Offset p, double rr) {
        for (var i = 0; i < 4; i++) {
          c.save();
          c.translate(p.dx, p.dy);
          c.rotate(i * pi / 2);
          c.drawPath(
            Path()
              ..moveTo(-rr * 0.2, 0)
              ..lineTo(-rr * 0.55, -rr)
              ..lineTo(rr * 0.55, -rr)
              ..lineTo(rr * 0.2, 0)
              ..close(),
            Paint()..color = acento,
          );
          c.restore();
        }
      }
      cruz(r.topLeft + const Offset(7.5, 7.5), 3.4);
      cruz(r.topRight + const Offset(-7.5, 7.5), 3.4);
      cruz(Offset(r.center.dx, r.bottom - 4.5), 2.6);
    case 'Pícaro':
      // Una daga pequeña en cada esquina cortada, sobre el corte.
      final cc = k * 1.1;
      for (final (o, giro) in [
        (r.topLeft + Offset(cc * 0.32, cc * 0.32), -pi / 4),
        (r.bottomRight - Offset(cc * 0.32, cc * 0.32), 3 * pi / 4),
      ]) {
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(giro + pi / 2);
        c.scale(0.7);
        c.drawPath(
          Path()
            ..moveTo(0, -7)
            ..lineTo(1.6, 1)
            ..lineTo(-1.6, 1)
            ..close(),
          Paint()..color = Color.lerp(borde, Colors.white, 0.4)!,
        );
        c.drawLine(
          const Offset(-3.5, 1.5),
          const Offset(3.5, 1.5),
          _linea(acento, 1.4),
        );
        c.drawLine(
          const Offset(0, 1.5),
          const Offset(0, 5.5),
          _linea(acento, 1.6),
        );
        c.restore();
      }
  }
}

void _estrella4(Canvas c, Offset o, double r, Paint p) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4 - pi / 2;
    final rr = i.isEven ? r : r * 0.3;
    final q = o + Offset(cos(a), sin(a)) * rr;
    i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
  }
  c.drawPath(path..close(), p);
}
