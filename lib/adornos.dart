import 'dart:math';

import 'package:flutter/material.dart';

import 'cajas_clases.dart';
import 'estilo.dart';
import 'fondo_clases.dart' show emblemaDeClase, pintarIcono;
import 'iconos.dart';

// Los adornos de cada estilo, todos dibujados (sin imágenes): el marco de
// las tarjetas, las placas de los botones, los emblemas, los sellos, las
// monedas, la bandeja de los dados y la barra de abajo. Cada pintor mira
// `e.fondo` y dibuja la versión de ese estilo.

const oro1 = Color(0xFFF8E19A);
const oro2 = Color(0xFFCDA550);
const oro3 = Color(0xFF7C5A1E);

// --- Formas -----------------------------------------------------------------

/// Rectángulo con las esquinas mordidas hacia dentro, como una orla.
Path muesca(Rect r, double k) {
  final rad = Radius.circular(k);
  return Path()
    ..moveTo(r.left + k, r.top)
    ..lineTo(r.right - k, r.top)
    ..arcToPoint(Offset(r.right, r.top + k), radius: rad, clockwise: false)
    ..lineTo(r.right, r.bottom - k)
    ..arcToPoint(Offset(r.right - k, r.bottom), radius: rad, clockwise: false)
    ..lineTo(r.left + k, r.bottom)
    ..arcToPoint(Offset(r.left, r.bottom - k), radius: rad, clockwise: false)
    ..lineTo(r.left, r.top + k)
    ..arcToPoint(Offset(r.left + k, r.top), radius: rad, clockwise: false)
    ..close();
}

/// Rectángulo con dos esquinas cortadas en diagonal, como un cristal tallado.
Path chaflan(Rect r, double k) => Path()
  ..moveTo(r.left + k, r.top)
  ..lineTo(r.right, r.top)
  ..lineTo(r.right, r.bottom - k)
  ..lineTo(r.right - k, r.bottom)
  ..lineTo(r.left, r.bottom)
  ..lineTo(r.left, r.top + k)
  ..close();

/// Rectángulo de borde irregular, como papel cortado a mano.
Path rasgado(Rect r, Random rnd) {
  final pts = <Offset>[];
  void lado(Offset a, Offset b) {
    final n = max(1, ((b - a).distance / 7).round());
    final d = (b - a) / n.toDouble();
    final normal = Offset(-d.dy, d.dx) / d.distance;
    for (var i = 0; i < n; i++) {
      pts.add(a + d * i.toDouble() + normal * (rnd.nextDouble() * 1.9));
    }
  }

  lado(r.topLeft, r.topRight);
  lado(r.topRight, r.bottomRight);
  lado(r.bottomRight, r.bottomLeft);
  lado(r.bottomLeft, r.topLeft);
  return Path()..addPolygon(pts, true);
}

Path rombo(Offset o, double r) => Path()
  ..moveTo(o.dx, o.dy - r)
  ..lineTo(o.dx + r, o.dy)
  ..lineTo(o.dx, o.dy + r)
  ..lineTo(o.dx - r, o.dy)
  ..close();

/// Línea de puntadas alrededor de [r].
void puntadas(Canvas c, Rect r, Paint p, {double on = 4, double off = 3}) {
  void lado(Offset a, Offset b) {
    final l = (b - a).distance;
    final d = (b - a) / l;
    for (var x = 0.0; x < l; x += on + off) {
      c.drawLine(a + d * x, a + d * min(x + on, l), p);
    }
  }

  lado(r.topLeft, r.topRight);
  lado(r.topRight, r.bottomRight);
  lado(r.bottomRight, r.bottomLeft);
  lado(r.bottomLeft, r.topLeft);
}

/// Esquinera de latón con su remache. [sx] y [sy] dicen hacia dónde crece.
void esquinera(Canvas c, Offset o, double sx, double sy, double t) {
  final p = Path()
    ..moveTo(o.dx, o.dy)
    ..lineTo(o.dx + sx * t, o.dy)
    ..quadraticBezierTo(
      o.dx + sx * t * 0.3,
      o.dy + sy * t * 0.3,
      o.dx,
      o.dy + sy * t,
    )
    ..close();
  final caja = Rect.fromPoints(o, o + Offset(sx * t, sy * t));
  c.drawPath(
    p,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [oro1, oro2, oro3],
      ).createShader(caja),
  );
  c.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xFF4A3410),
  );
  final r = Offset(o.dx + sx * t * 0.27, o.dy + sy * t * 0.27);
  c.drawCircle(r, t * 0.09, Paint()..color = const Color(0xFF3A2A0E));
  c.drawCircle(
    r - Offset(t * 0.025, t * 0.025),
    t * 0.035,
    Paint()..color = oro1,
  );
}

/// Una runa inventada: un palo con una o dos ramas.
void runa(Canvas c, Offset o, double t, double giro, Paint p, Random rnd) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  c.drawLine(Offset(0, -t), Offset(0, t), p);
  final ramas = 1 + rnd.nextInt(2);
  for (var i = 0; i < ramas; i++) {
    final y = -t + rnd.nextDouble() * t * 1.4;
    final lado = rnd.nextBool() ? 1.0 : -1.0;
    c.drawLine(Offset(0, y), Offset(lado * t * 0.7, y + t * 0.6), p);
  }
  c.restore();
}

void _motas(Canvas c, Rect r, Random rnd, int n, double alfa) {
  for (var i = 0; i < n; i++) {
    c.drawCircle(
      Offset(
        r.left + rnd.nextDouble() * r.width,
        r.top + rnd.nextDouble() * r.height,
      ),
      0.4 + rnd.nextDouble() * 0.8,
      Paint()
        ..color = (rnd.nextBool() ? Colors.black : Colors.white).withValues(
          alpha: alfa,
        ),
    );
  }
}

void _vetas(Canvas c, Rect r, Random rnd, Color color) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.8
    ..color = color;
  for (var y = r.top + 2; y < r.bottom; y += 3 + rnd.nextDouble() * 4) {
    final fase = rnd.nextDouble() * 6;
    final camino = Path()..moveTo(r.left, y);
    for (var x = r.left; x <= r.right; x += 12) {
      camino.lineTo(x, y + sin(x / 38 + fase) * 1.6);
    }
    c.drawPath(camino, p);
  }
}

// --- El marco de las tarjetas ----------------------------------------------

class Marco extends StatelessWidget {
  const Marco(
    this.e, {
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 15, 14, 15),
  });

  final Estilo e;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: MarcoPainter(e),
    // Los temas de clase tienen adornos en las esquinas: un poco más de
    // margen para que no pisen el texto.
    child: Padding(
      padding: e.clase == null
          ? padding
          : padding + const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: child,
    ),
  );
}

class MarcoPainter extends CustomPainter {
  const MarcoPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) {
    // Los temas de clase tienen su propia caja (cajas_clases.dart).
    if (tema.clase != null) return pintarCajaDeClase(c, s, tema);
    conTinte(c, s, tema, () => _pintarSinTinte(c, s));
  }

  void _pintarSinTinte(Canvas c, Size s) {
    final r = Offset.zero & s;
    switch (e.fondo) {
      case Fondo.pergamino:
        _papel(c, r);
      case Fondo.cuero:
        _cuero(c, r);
      case Fondo.noche:
        _cristal(c, r);
    }
  }

  void _papel(Canvas c, Rect r) {
    final rnd = Random(r.width.round() * 31 + r.height.round());
    final p = rasgado(r, rnd);
    c.drawPath(
      p.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x66402810)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFCF5E0), Color(0xFFEFDFB6)],
        ).createShader(r),
    );
    // Los bordes tostados.
    c.save();
    c.clipPath(p);
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..color = const Color(0xFF9A6A2C).withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    c.restore();
    // La orla a tinta, con las esquinas mordidas y un punto en cada una.
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF7A5630);
    final orla = r.deflate(6);
    c.drawPath(muesca(orla, 7), tinta);
    c.drawRect(
      r.deflate(9),
      tinta
        ..strokeWidth = 0.4
        ..color = const Color(0xFF7A5630).withValues(alpha: 0.7),
    );
    for (final o in [
      orla.topLeft,
      orla.topRight,
      orla.bottomLeft,
      orla.bottomRight,
    ]) {
      c.drawCircle(o, 1.7, Paint()..color = const Color(0xFF8C1C13));
    }
  }

  void _cuero(Canvas c, Rect r) {
    final rnd = Random(r.width.round() * 17 + r.height.round());
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(5));
    c.drawRRect(
      rr.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    c.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF402A1A), Color(0xFF22140B)],
        ).createShader(r),
    );
    c.save();
    c.clipRRect(rr);
    _motas(c, r, rnd, (r.width * r.height / 90).round(), 0.07);
    puntadas(
      c,
      r.deflate(6.5),
      Paint()
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round
        ..color = oro2.withValues(alpha: 0.45),
    );
    for (final (o, sx, sy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      esquinera(c, o, sx, sy, 17);
    }
    c.restore();
    c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [oro1, oro3, oro1, oro3],
        ).createShader(r),
    );
  }

  void _cristal(Canvas c, Rect r) {
    final p = chaflan(r, 13);
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFF7C6CF0).withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF22C2670), Color(0xF2110F30)],
        ).createShader(r),
    );
    // Un reflejo, como de cristal.
    c.save();
    c.clipPath(p);
    c.drawPath(
      Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.left + r.width * 0.6, r.top)
        ..lineTo(r.left, r.top + r.height * 0.95)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.04),
    );
    c.restore();
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6BE4E8),
            Color(0xFF7C6CF0),
            Color(0xFFB79CFF),
            Color(0xFF6BE4E8),
          ],
        ).createShader(r),
    );
    // Escuadras en las esquinas enteras y una gema en las cortadas.
    final cian = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.75);
    c.drawPath(
      Path()
        ..moveTo(r.right - 20, r.top + 5)
        ..lineTo(r.right - 5, r.top + 5)
        ..lineTo(r.right - 5, r.top + 20),
      cian,
    );
    c.drawPath(
      Path()
        ..moveTo(r.left + 20, r.bottom - 5)
        ..lineTo(r.left + 5, r.bottom - 5)
        ..lineTo(r.left + 5, r.bottom - 20),
      cian,
    );
    for (final o in [
      r.topLeft + const Offset(6.5, 6.5),
      r.bottomRight - const Offset(6.5, 6.5),
    ]) {
      c.drawPath(rombo(o, 3), Paint()..color = const Color(0xFF6BE4E8));
    }
  }

  @override
  bool shouldRepaint(MarcoPainter old) => old.tema != tema;
}

// --- Placas: pestañas y botones --------------------------------------------

class Placa extends StatelessWidget {
  const Placa(
    this.e, {
    super.key,
    required this.child,
    this.on = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  final Estilo e;
  final Widget child;
  final bool on;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: PlacaPainter(e, on),
    child: Padding(
      padding: padding,
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    ),
  );
}

class PlacaPainter extends CustomPainter {
  const PlacaPainter(this.tema, this.on);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;
  final bool on;

  @override
  void paint(Canvas c, Size s) {
    if (tema.clase != null) return pintarPlacaDeClase(c, s, tema, on);
    conTinte(c, s, tema, () => _pintarSinTinte(c, s));
  }

  void _pintarSinTinte(Canvas c, Size s) {
    final r = Offset.zero & s;
    final w = s.width;
    final h = s.height;
    switch (e.fondo) {
      case Fondo.pergamino:
        if (!on) {
          final p = muesca(r, 5);
          c.drawPath(p, Paint()..color = const Color(0x66FBF3DC));
          c.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = const Color(0xFF7A5630),
          );
          return;
        }
        // Una cinta de tela, con las puntas en cola de golondrina.
        final cinta = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w - 7, h / 2)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..lineTo(7, h / 2)
          ..close();
        c.drawPath(
          cinta.shift(const Offset(0, 2.5)),
          Paint()
            ..color = const Color(0x77301808)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        c.drawPath(
          cinta,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFB02A1E), Color(0xFF7A150E)],
            ).createShader(r),
        );
        final hilo = Paint()
          ..strokeWidth = 0.8
          ..color = const Color(0xFFF6DC8C).withValues(alpha: 0.7);
        c.drawLine(Offset(9, 3.5), Offset(w - 9, 3.5), hilo);
        c.drawLine(Offset(9, h - 3.5), Offset(w - 9, h - 3.5), hilo);
      case Fondo.cuero:
        final p = muesca(r, 6);
        if (!on) {
          c.drawPath(p, Paint()..color = const Color(0xB02C1D13));
          c.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = oro2.withValues(alpha: 0.85),
          );
          return;
        }
        c.drawPath(
          p.shift(const Offset(0, 2.5)),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        c.drawPath(
          p,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [oro1, oro2, Color(0xFFA9802E)],
            ).createShader(r),
        );
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = oro3,
        );
        c.drawPath(
          muesca(r.deflate(3), 5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = const Color(0xFF5A3F12).withValues(alpha: 0.6),
        );
      case Fondo.noche:
        final p = chaflan(r, 8);
        if (!on) {
          c.drawPath(p, Paint()..color = const Color(0xB01A1742));
          c.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = const Color(0xFF7C6CF0),
          );
          return;
        }
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
        c.drawPath(
          p,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFA5F6F7), Color(0xFF49C3D2)],
            ).createShader(r),
        );
        c.drawPath(
          chaflan(r.deflate(3), 6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = const Color(0xFF0C0A22).withValues(alpha: 0.35),
        );
    }
  }

  @override
  bool shouldRepaint(PlacaPainter old) => old.tema != tema || old.on != on;
}

// --- Emblema: el redondel del icono de cada objeto --------------------------

class Emblema extends StatelessWidget {
  const Emblema(
    this.e,
    this.icono, {
    super.key,
    this.size = 44,
    this.espada = false,
    this.dibujo,
  });

  final Estilo e;
  final IconData icono;

  /// Un icono de rol (ver iconos.dart) en vez del de Material.
  final String? dibujo;
  final double size;

  /// Las armas llevan una espada dibujada: no hay icono de espada.
  final bool espada;

  Color get _color => e.fondo == Fondo.cuero ? oro1 : e.acento;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _EmblemaPainter(e),
      child: dibujo != null
          ? Center(
              child: IconoRol(dibujo!, color: _color, size: size * 0.56),
            )
          : espada
          ? CustomPaint(painter: _EspadaPainter(_color))
          : Icon(
              icono,
              size: size * (e.fondo == Fondo.noche ? 0.4 : 0.46),
              color: _color,
            ),
    ),
  );
}

class _EspadaPainter extends CustomPainter {
  const _EspadaPainter(this.color);

  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    c.save();
    c.translate(r, r);
    c.rotate(pi / 4);
    final hoja = Path()
      ..moveTo(0, -r * 0.6)
      ..lineTo(r * 0.09, -r * 0.44)
      ..lineTo(r * 0.09, r * 0.16)
      ..lineTo(-r * 0.09, r * 0.16)
      ..lineTo(-r * 0.09, -r * 0.44)
      ..close();
    c.drawPath(hoja, Paint()..color = color);
    final trazo = Paint()
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round
      ..color = color;
    c.drawLine(Offset(-r * 0.27, r * 0.19), Offset(r * 0.27, r * 0.19), trazo);
    c.drawLine(Offset(0, r * 0.2), Offset(0, r * 0.42), trazo);
    c.drawCircle(Offset(0, r * 0.5), r * 0.09, Paint()..color = color);
    c.restore();
  }

  @override
  bool shouldRepaint(_EspadaPainter old) => old.color != color;
}

class _EmblemaPainter extends CustomPainter {
  const _EmblemaPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.width / 2;
    switch (e.fondo) {
      case Fondo.pergamino:
        final tinta = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF6A4B2C);
        c.drawCircle(o, r - 1, Paint()..color = const Color(0xFFF1E0B6));
        c.drawCircle(o, r - 1, tinta);
        c.drawCircle(o, r - 5, tinta..strokeWidth = 0.6);
        for (var i = 0; i < 16; i++) {
          final d = Offset(cos(i * pi / 8), sin(i * pi / 8));
          c.drawLine(o + d * (r - 5), o + d * (r - 1), tinta);
        }
      case Fondo.cuero:
        final caja = Rect.fromCircle(center: o, radius: r);
        c.drawCircle(
          o + const Offset(0, 2),
          r - 1,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        c.drawCircle(
          o,
          r - 1,
          Paint()
            ..shader = const SweepGradient(
              colors: [oro1, oro3, oro1, oro3, oro1],
            ).createShader(caja),
        );
        c.drawCircle(
          o,
          r - 5,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xFF4A3120), Color(0xFF1B110B)],
            ).createShader(caja),
        );
        c.drawCircle(
          o,
          r - 5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = oro3,
        );
      case Fondo.noche:
        final p = rombo(o, r - 1);
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        c.drawPath(p, Paint()..color = const Color(0xFF16134A));
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = const Color(0xFF6BE4E8),
        );
        c.drawPath(
          rombo(o, r - 5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6
            ..color = const Color(0xFF7C6CF0),
        );
    }
  }

  @override
  bool shouldRepaint(_EmblemaPainter old) => old.tema != tema;
}

// --- Sello: el retrato del personaje y el botón de añadir -------------------

class Sello extends StatelessWidget {
  const Sello(this.e, {super.key, required this.child, this.size = 56});

  final Estilo e;
  final Widget child;
  final double size;

  /// El color de lo que va grabado encima.
  static Color tinta(Estilo e) => switch (e.fondo) {
    Fondo.pergamino => const Color(0xFFFBE3C8),
    Fondo.cuero => oro1,
    Fondo.noche => const Color(0xFF0C0A22),
  };

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _SelloPainter(e),
      child: Center(child: child),
    ),
  );
}

class _SelloPainter extends CustomPainter {
  const _SelloPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.width / 2;
    final caja = Rect.fromCircle(center: o, radius: r);
    switch (e.fondo) {
      case Fondo.pergamino:
        // Lacre: un goterón de borde irregular con el cuño en el centro.
        final lacre = Path();
        for (var i = 0; i <= 72; i++) {
          final a = i * 2 * pi / 72;
          final rad = r * (0.9 + 0.05 * sin(a * 9) + 0.035 * sin(a * 4 + 1));
          final p = o + Offset(cos(a), sin(a)) * rad;
          i == 0 ? lacre.moveTo(p.dx, p.dy) : lacre.lineTo(p.dx, p.dy);
        }
        lacre.close();
        c.drawPath(
          lacre.shift(const Offset(1, 3)),
          Paint()
            ..color = const Color(0x88301008)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        c.drawPath(
          lacre,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.35, -0.4),
              colors: [Color(0xFFD0453A), Color(0xFF8C1C13), Color(0xFF560C08)],
              stops: [0, 0.6, 1],
            ).createShader(caja),
        );
        c.drawCircle(
          o,
          r * 0.66,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFF4A0906).withValues(alpha: 0.55),
        );
        c.drawCircle(
          o - const Offset(0.8, 0.8),
          r * 0.66,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0xFFF09080).withValues(alpha: 0.5),
        );
      case Fondo.cuero:
        // Medallón de oro con tachuelas.
        c.drawCircle(
          o + const Offset(0, 3),
          r,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        c.drawCircle(
          o,
          r,
          Paint()
            ..shader = const SweepGradient(
              colors: [oro1, oro3, oro1, oro3, oro1, oro3, oro1],
            ).createShader(caja),
        );
        for (var i = 0; i < 12; i++) {
          final d = Offset(cos(i * pi / 6), sin(i * pi / 6));
          c.drawCircle(
            o + d * (r * 0.87),
            r * 0.05,
            Paint()..color = const Color(0xFF4A3410),
          );
        }
        c.drawCircle(
          o,
          r * 0.74,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xFF4A3120), Color(0xFF170D07)],
            ).createShader(caja),
        );
        c.drawCircle(
          o,
          r * 0.74,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = oro3,
        );
        c.drawCircle(
          o,
          r * 0.64,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6
            ..color = oro2,
        );
      case Fondo.noche:
        // Un orbe con su anillo.
        c.drawCircle(
          o,
          r * 0.95,
          Paint()
            ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.7)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
        c.drawCircle(
          o,
          r * 0.82,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.35, -0.45),
              colors: [
                Color(0xFFF0FDFF),
                Color(0xFF7FEAEE),
                Color(0xFF6A58E0),
                Color(0xFF241C70),
              ],
              stops: [0, 0.3, 0.75, 1],
            ).createShader(caja),
        );
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(-0.45);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2.3, height: r * 0.7),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Colors.white.withValues(alpha: 0.65),
        );
        c.restore();
    }
  }

  @override
  bool shouldRepaint(_SelloPainter old) => old.tema != tema;
}

// --- Divisor: una raya con su adorno en medio -------------------------------

class Divisor extends StatelessWidget {
  const Divisor(this.e, {super.key});

  final Estilo e;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 14,
    width: double.infinity,
    child: CustomPaint(painter: _DivisorPainter(e)),
  );
}

class _DivisorPainter extends CustomPainter {
  const _DivisorPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final color = e.fondo == Fondo.pergamino
        ? const Color(0xFF7A5630)
        : e.borde;
    for (final lado in [-1.0, 1.0]) {
      final a = o + Offset(lado * 20, 0);
      final b = Offset(lado < 0 ? 0 : s.width, o.dy);
      c.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = 1
          ..shader = LinearGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromPoints(a, b + const Offset(0, 1))),
      );
      // Un rizo a cada lado.
      c.drawArc(
        Rect.fromCircle(center: o + Offset(lado * 15, 0), radius: 4),
        lado < 0 ? 0 : pi,
        pi * 1.5 * (lado < 0 ? 1 : -1),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color,
      );
    }
    // En los temas de clase, su emblema en vez del rombo.
    final emblema = emblemaDeClase[tema.clase];
    if (emblema != null) {
      pintarIcono(c, emblema, o, 15, Paint()..color = e.acento);
      return;
    }
    c.drawPath(rombo(o, 5), Paint()..color = e.acento);
    c.drawPath(
      rombo(o, 5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_DivisorPainter old) => old.tema != tema;
}

// --- Monedas ----------------------------------------------------------------

class Moneda extends StatelessWidget {
  const Moneda(this.c1, this.c2, {super.key, this.size = 24});

  final Color c1;
  final Color c2;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MonedaPainter(c1, c2));
}

class _MonedaPainter extends CustomPainter {
  const _MonedaPainter(this.c1, this.c2);

  final Color c1;
  final Color c2;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.width / 2;
    final caja = Rect.fromCircle(center: o, radius: r);
    c.drawCircle(
      o + const Offset(0.5, 2),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: [Colors.white, c1, c2],
          stops: const [0, 0.35, 1],
        ).createShader(caja),
    );
    final canto = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Color.lerp(c2, Colors.black, 0.35)!;
    c.drawCircle(o, r - 0.5, canto);
    c.drawCircle(o, r * 0.66, canto..strokeWidth = 0.7);
    // El cuño: una estrella de cuatro puntas.
    final estrella = Path();
    for (var i = 0; i < 8; i++) {
      final rad = r * (i.isEven ? 0.5 : 0.17);
      final p =
          o + Offset(cos(i * pi / 4 - pi / 2), sin(i * pi / 4 - pi / 2)) * rad;
      i == 0 ? estrella.moveTo(p.dx, p.dy) : estrella.lineTo(p.dx, p.dy);
    }
    c.drawPath(
      estrella..close(),
      Paint()
        ..color = Color.lerp(c2, Colors.black, 0.25)!.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_MonedaPainter old) => old.c1 != c1 || old.c2 != c2;
}

// --- La bandeja de los dados ------------------------------------------------

class BandejaPainter extends CustomPainter {
  const BandejaPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  /// Lo que mide el marco: los dados caen dentro.
  static const double marco = 15;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final r = Offset.zero & s;
    final rnd = Random(11);
    final dentro = r.deflate(marco);
    c.drawRRect(
      RRect.fromRectAndRadius(
        r,
        const Radius.circular(12),
      ).shift(const Offset(0, 5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    switch (e.fondo) {
      case Fondo.pergamino:
        // Marco de madera con vetas y clavos de latón; tapete de fieltro.
        final fuera = RRect.fromRectAndRadius(r, const Radius.circular(12));
        c.drawRRect(
          fuera,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8A5A2C), Color(0xFF55331A), Color(0xFF3A210E)],
            ).createShader(r),
        );
        c.save();
        c.clipRRect(fuera);
        _vetas(c, r, rnd, const Color(0xFF2A1708).withValues(alpha: 0.35));
        c.restore();
        c.drawRRect(
          fuera.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xFFD09A5C).withValues(alpha: 0.55),
        );
        _tapete(
          c,
          dentro,
          rnd,
          const Color(0xFF42804F),
          const Color(0xFF173420),
        );
        for (final o in [
          r.deflate(7.5).topLeft,
          r.deflate(7.5).topRight,
          r.deflate(7.5).bottomLeft,
          r.deflate(7.5).bottomRight,
        ]) {
          c.drawCircle(
            o,
            3.4,
            Paint()
              ..shader = const RadialGradient(
                center: Alignment(-0.4, -0.4),
                colors: [oro1, oro2, oro3],
              ).createShader(Rect.fromCircle(center: o, radius: 3.4)),
          );
        }
      case Fondo.cuero:
        // Marco de oro labrado con rubíes; terciopelo granate.
        final fuera = RRect.fromRectAndRadius(r, const Radius.circular(6));
        c.drawRRect(
          fuera,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [oro1, oro2, oro3, oro2, oro1],
            ).createShader(r),
        );
        final grabado = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = const Color(0xFF4A3410).withValues(alpha: 0.7);
        c.drawPath(muesca(r.deflate(3.5), 8), grabado);
        c.drawPath(muesca(r.deflate(11), 6), grabado);
        // Un trenzado entre los dos filetes.
        final medio = r.deflate(7.2);
        puntadas(c, medio, grabado..strokeWidth = 2.2, on: 2.2, off: 4);
        _tapete(
          c,
          dentro,
          rnd,
          const Color(0xFF86202F),
          const Color(0xFF28060B),
        );
        for (final o in [
          medio.topLeft,
          medio.topRight,
          medio.bottomLeft,
          medio.bottomRight,
        ]) {
          c.drawPath(rombo(o, 5.5), Paint()..color = oro3);
          c.drawPath(
            rombo(o, 4.2),
            Paint()
              ..shader = const RadialGradient(
                center: Alignment(-0.4, -0.5),
                colors: [
                  Color(0xFFFF8A80),
                  Color(0xFFB01C1C),
                  Color(0xFF4A0808),
                ],
              ).createShader(Rect.fromCircle(center: o, radius: 4.2)),
          );
        }
      case Fondo.noche:
        // Un cristal oscuro con un círculo de invocación dentro.
        final p = chaflan(r, 20);
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
        c.drawPath(
          p,
          Paint()
            ..shader = const RadialGradient(
              radius: 0.85,
              colors: [Color(0xFF30289A), Color(0xFF120F45), Color(0xFF06051A)],
              stops: [0, 0.6, 1],
            ).createShader(r),
        );
        c.save();
        c.clipPath(p);
        for (var i = 0; i < 60; i++) {
          c.drawCircle(
            Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
            0.4 + rnd.nextDouble() * 0.9,
            Paint()
              ..color = Colors.white.withValues(
                alpha: 0.15 + rnd.nextDouble() * 0.45,
              ),
          );
        }
        final o = r.center;
        final R = s.height * 0.44;
        final trazo = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.42);
        c.drawCircle(o, R, trazo);
        c.drawCircle(o, R * 0.8, trazo);
        c.drawCircle(o, R * 0.42, trazo);
        for (var i = 0; i < 20; i++) {
          final a = i * 2 * pi / 20;
          runa(
            c,
            o + Offset(cos(a), sin(a)) * (R * 0.9),
            R * 0.055,
            a + pi / 2,
            trazo,
            rnd,
          );
        }
        for (var k = 0; k < 2; k++) {
          final tri = Path();
          for (var i = 0; i < 3; i++) {
            final a = -pi / 2 + k * pi + i * 2 * pi / 3;
            final q = o + Offset(cos(a), sin(a)) * (R * 0.8);
            i == 0 ? tri.moveTo(q.dx, q.dy) : tri.lineTo(q.dx, q.dy);
          }
          c.drawPath(
            tri..close(),
            trazo..color = const Color(0xFFB79CFF).withValues(alpha: 0.3),
          );
        }
        c.restore();
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF6BE4E8),
                Color(0xFF7C6CF0),
                Color(0xFFB79CFF),
                Color(0xFF6BE4E8),
              ],
            ).createShader(r),
        );
        c.drawPath(
          chaflan(r.deflate(5), 17),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = const Color(0xFF6BE4E8).withValues(alpha: 0.4),
        );
    }
  }

  void _tapete(Canvas c, Rect r, Random rnd, Color c1, Color c2) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(5));
    c.drawRRect(
      rr,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [c1, c2],
        ).createShader(r),
    );
    c.save();
    c.clipRRect(rr);
    _motas(c, r, rnd, 700, 0.06);
    // La sombra que hace el marco sobre el tapete.
    c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = Colors.black.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(BandejaPainter old) => old.tema != tema;
}

// --- La barra de abajo ------------------------------------------------------

class BarraPainter extends CustomPainter {
  const BarraPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) {
    conTinte(c, s, tema, () => _pintarSinTinte(c, s));
    // Temas de clase: una cenefa con su emblema, muy tenue.
    final emblema = emblemaDeClase[tema.clase];
    if (emblema != null) {
      final p = Paint()..color = tema.barraAcento.withValues(alpha: 0.13);
      var i = 0;
      for (var x = 14.0; x < s.width; x += 30) {
        pintarIcono(
          c,
          emblema,
          Offset(x, s.height * 0.55),
          16,
          p,
          giro: i.isEven ? -0.2 : 0.2,
        );
        i++;
      }
    }
  }

  void _pintarSinTinte(Canvas c, Size s) {
    final r = Offset.zero & s;
    final rnd = Random(3);
    c.save();
    c.clipRect(r);
    switch (e.fondo) {
      case Fondo.pergamino:
        // Un listón de madera.
        c.drawRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF7A4E26), Color(0xFF4A2C14)],
            ).createShader(r),
        );
        _vetas(c, r, rnd, const Color(0xFF2A1708).withValues(alpha: 0.32));
        c.drawLine(
          r.topLeft + const Offset(0, 1),
          r.topRight + const Offset(0, 1),
          Paint()
            ..strokeWidth = 2
            ..color = const Color(0xFFD09A5C).withValues(alpha: 0.7),
        );
      case Fondo.cuero:
        c.drawRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF24160D), Color(0xFF0E0704)],
            ).createShader(r),
        );
        _motas(c, r, rnd, 260, 0.07);
        final oro = Paint()
          ..strokeWidth = 1.4
          ..color = oro2;
        c.drawLine(
          r.topLeft + const Offset(0, 0.7),
          r.topRight + const Offset(0, 0.7),
          oro,
        );
        c.drawLine(
          r.topLeft + const Offset(0, 4),
          r.topRight + const Offset(0, 4),
          oro
            ..strokeWidth = 0.6
            ..color = oro2.withValues(alpha: 0.55),
        );
        c.drawPath(rombo(Offset(s.width / 2, 2.5), 5), Paint()..color = oro2);
      case Fondo.noche:
        c.drawRect(r, Paint()..color = const Color(0xFF070516));
        c.drawLine(
          r.topLeft,
          r.topRight,
          Paint()
            ..strokeWidth = 4
            ..color = const Color(0xFF7C6CF0).withValues(alpha: 0.7)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        c.drawLine(
          r.topLeft + const Offset(0, 0.6),
          r.topRight + const Offset(0, 0.6),
          Paint()
            ..strokeWidth = 1.2
            ..shader = const LinearGradient(
              colors: [
                Color(0x006BE4E8),
                Color(0xFF6BE4E8),
                Color(0xFFB79CFF),
                Color(0xFF6BE4E8),
                Color(0x006BE4E8),
              ],
            ).createShader(r),
        );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(BarraPainter old) => old.tema != tema;
}
