import 'dart:math';

import 'package:flutter/material.dart';

import 'adornos.dart';
import 'estilo.dart';

// Los adornos de la ficha, dibujados: la cinta del nombre, el escudo de la
// clase de armadura, el corazón de los puntos de golpe, los medallones de
// las características y las calaveras de las salvaciones contra muerte.

bool _cuero(Estilo e) => e.fondo == Fondo.cuero;

/// El metal de los filetes: oro en el Grimorio, el borde en el Pergamino.
List<Color> _metal(Estilo e) => _cuero(e)
    ? const [oro1, oro2, Color(0xFF8A6A22)]
    : [
        Color.lerp(e.borde, Colors.white, 0.35)!,
        e.borde,
        Color.lerp(e.borde, Colors.black, 0.35)!,
      ];

Path corazon(Rect r) {
  final w = r.width, h = r.height, x = r.left, y = r.top;
  return Path()
    ..moveTo(x + w * 0.5, y + h * 0.96)
    ..cubicTo(
      x + w * 0.08,
      y + h * 0.64,
      x - w * 0.03,
      y + h * 0.31,
      x + w * 0.12,
      y + h * 0.14,
    )
    ..cubicTo(
      x + w * 0.25,
      y - h * 0.01,
      x + w * 0.44,
      y + h * 0.04,
      x + w * 0.5,
      y + h * 0.24,
    )
    ..cubicTo(
      x + w * 0.56,
      y + h * 0.04,
      x + w * 0.75,
      y - h * 0.01,
      x + w * 0.88,
      y + h * 0.14,
    )
    ..cubicTo(
      x + w * 1.03,
      y + h * 0.31,
      x + w * 0.92,
      y + h * 0.64,
      x + w * 0.5,
      y + h * 0.96,
    )
    ..close();
}

Path escudo(Rect r) {
  final w = r.width, h = r.height, x = r.left, y = r.top;
  return Path()
    ..moveTo(x + w * 0.5, y)
    ..quadraticBezierTo(x + w * 0.76, y + h * 0.11, x + w, y + h * 0.08)
    ..lineTo(x + w, y + h * 0.48)
    ..cubicTo(
      x + w,
      y + h * 0.76,
      x + w * 0.74,
      y + h * 0.91,
      x + w * 0.5,
      y + h,
    )
    ..cubicTo(x + w * 0.26, y + h * 0.91, x, y + h * 0.76, x, y + h * 0.48)
    ..lineTo(x, y + h * 0.08)
    ..quadraticBezierTo(x + w * 0.24, y + h * 0.11, x + w * 0.5, y)
    ..close();
}

Path calavera(Rect r) {
  final w = r.width, h = r.height, x = r.left, y = r.top;
  final cuerpo = Path.combine(
    PathOperation.union,
    Path()..addOval(Rect.fromLTWH(x + w * 0.07, y + h * 0.03, w * 0.86, h * 0.7)),
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + w * 0.27, y + h * 0.55, w * 0.46, h * 0.41),
        Radius.circular(w * 0.09),
      ),
    ),
  );
  final huecos = Path()
    ..addOval(
      Rect.fromCenter(
        center: Offset(x + w * 0.33, y + h * 0.42),
        width: w * 0.25,
        height: h * 0.25,
      ),
    )
    ..addOval(
      Rect.fromCenter(
        center: Offset(x + w * 0.67, y + h * 0.42),
        width: w * 0.25,
        height: h * 0.25,
      ),
    )
    ..moveTo(x + w * 0.5, y + h * 0.54)
    ..lineTo(x + w * 0.56, y + h * 0.67)
    ..lineTo(x + w * 0.44, y + h * 0.67)
    ..close()
    ..addRect(Rect.fromLTWH(x + w * 0.41, y + h * 0.78, w * 0.035, h * 0.18))
    ..addRect(Rect.fromLTWH(x + w * 0.555, y + h * 0.78, w * 0.035, h * 0.18));
  return Path.combine(PathOperation.difference, cuerpo, huecos);
}

/// La cinta con el nombre del personaje.
class Cinta extends StatelessWidget {
  const Cinta(this.e, {super.key, required this.child, this.baja = false});

  final Estilo e;
  final Widget child;

  /// Más estrecha y con menos aire, para la cabecera.
  final bool baja;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CintaPainter(e),
    child: Padding(
      padding: baja
          ? const EdgeInsets.fromLTRB(26, 4, 26, 14)
          : const EdgeInsets.fromLTRB(34, 9, 34, 21),
      child: Center(heightFactor: 1, child: child),
    ),
  );
}

class _CintaPainter extends CustomPainter {
  const _CintaPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    const cola = 20.0, baja = 10.0;
    final alto = s.height - baja;
    final oscuro = Color.lerp(e.acento, Colors.black, 0.45)!;
    final medio = Color.lerp(e.acento, Colors.black, 0.22)!;
    // Las dos colas, por detrás y más bajas, con su muesca.
    for (final lado in [1.0, -1.0]) {
      c.save();
      if (lado < 0) {
        c.translate(s.width, 0);
        c.scale(-1, 1);
      }
      c.drawPath(
        Path()
          ..moveTo(0, baja)
          ..lineTo(cola + 12, baja)
          ..lineTo(cola + 12, s.height)
          ..lineTo(0, s.height)
          ..lineTo(cola * 0.5, baja + alto / 2)
          ..close(),
        Paint()..color = medio,
      );
      // El doblez.
      c.drawPath(
        Path()
          ..moveTo(cola, alto)
          ..lineTo(cola + 12, alto)
          ..lineTo(cola + 12, s.height)
          ..close(),
        Paint()..color = oscuro,
      );
      c.restore();
    }
    final banda = Rect.fromLTRB(cola, 0, s.width - cola, alto);
    c.drawRect(
      banda.shift(const Offset(0, 2)),
      Paint()
        ..color = e.sombra
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.drawRect(
      banda,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(e.acento, Colors.white, 0.16)!,
            e.acento,
            medio,
          ],
        ).createShader(banda),
    );
    // El pespunte de arriba y de abajo.
    final hilo = Paint()
      ..color = e.acentoTinta.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (final y in [3.5, alto - 3.5]) {
      for (var x = banda.left + 4; x < banda.right - 6; x += 7) {
        c.drawLine(Offset(x, y), Offset(x + 4, y), hilo);
      }
    }
  }

  @override
  bool shouldRepaint(_CintaPainter old) => old.tema != tema;
}

/// El escudo de la clase de armadura.
class Escudo extends StatelessWidget {
  const Escudo(this.e, {super.key, required this.child, this.size = 80});

  final Estilo e;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.16,
    child: CustomPaint(
      painter: _EscudoPainter(e),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          size * 0.14,
          size * 0.2,
          size * 0.14,
          size * 0.26,
        ),
        child: child,
      ),
    ),
  );
}

class _EscudoPainter extends CustomPainter {
  const _EscudoPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final r = (Offset.zero & s).deflate(2);
    final forma = escudo(r);
    c.drawPath(
      forma.shift(const Offset(0, 2.5)),
      Paint()
        ..color = e.sombra
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // El canto de metal y, dentro, el campo del escudo.
    c.drawPath(
      forma,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _metal(e),
        ).createShader(r),
    );
    final dentro = escudo(r.deflate(s.width * 0.065));
    c.drawPath(
      dentro,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(e.tarjeta, Colors.white, _cuero(e) ? 0.07 : 0.3)!,
            e.tarjeta,
            Color.lerp(e.tarjeta, Colors.black, 0.16)!,
          ],
        ).createShader(r),
    );
    c.drawPath(
      escudo(r.deflate(s.width * 0.11)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = e.borde.withValues(alpha: 0.7),
    );
    // El brillo de la mitad izquierda, como de chapa.
    c.save();
    c.clipPath(dentro);
    c.drawRect(
      Rect.fromLTWH(0, 0, s.width / 2, s.height),
      Paint()..color = Colors.white.withValues(alpha: _cuero(e) ? 0.03 : 0.1),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_EscudoPainter old) => old.tema != tema;
}

/// El corazón de los puntos de golpe, como una gema roja.
class Corazon extends StatelessWidget {
  const Corazon(
    this.e, {
    super.key,
    required this.size,
    this.lleno = true,
    this.nivel = 1,
    this.child,
  });

  final Estilo e;
  final double size;
  final bool lleno;

  /// Cuánto rojo le queda, de 0 a 1: el corazón de los puntos de golpe se
  /// vacía con la vida.
  final double nivel;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _CorazonPainter(e, lleno, nivel),
      child: child == null
          ? null
          : Padding(
              padding: EdgeInsets.fromLTRB(
                size * 0.16,
                size * 0.2,
                size * 0.16,
                size * 0.3,
              ),
              child: child,
            ),
    ),
  );
}

class _CorazonPainter extends CustomPainter {
  const _CorazonPainter(this.e, this.lleno, this.nivel);

  final Estilo e;
  final bool lleno;
  final double nivel;

  @override
  void paint(Canvas c, Size s) {
    final r = (Offset.zero & s).deflate(s.width * 0.04);
    final forma = corazon(r);
    if (!lleno) {
      c.drawPath(
        forma,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.3, s.width * 0.06)
          ..color = e.suave.withValues(alpha: 0.6),
      );
      return;
    }
    c.drawPath(
      forma.shift(Offset(0, s.width * 0.035)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s.width * 0.05),
    );
    // El cristal vacío y, dentro, el rojo hasta donde llegue la vida.
    c.drawPath(
      forma,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.5),
          radius: 1.05,
          colors: [Color(0xFF6A5A58), Color(0xFF3A2A2A), Color(0xFF1C1112)],
          stops: [0, 0.55, 1],
        ).createShader(r),
    );
    final n = nivel.clamp(0.0, 1.0);
    if (n > 0) {
      final y = r.bottom - r.height * (0.04 + 0.92 * n);
      c.save();
      c.clipPath(forma);
      final ola = Path()
        ..moveTo(r.left - 2, r.bottom + 2)
        ..lineTo(r.left - 2, y);
      if (n < 1) {
        // La superficie, con su onda.
        final paso = (r.width + 4) / 4;
        for (var i = 0; i < 4; i++) {
          ola.relativeQuadraticBezierTo(
            paso / 2,
            i.isEven ? -s.width * 0.05 : s.width * 0.05,
            paso,
            0,
          );
        }
      } else {
        ola.lineTo(r.right + 2, y);
      }
      ola
        ..lineTo(r.right + 2, r.bottom + 2)
        ..close();
      c.drawPath(
        ola,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.5),
            radius: 1.05,
            colors: [Color(0xFFF0605A), Color(0xFFB3191C), Color(0xFF5E0A10)],
            stops: [0, 0.55, 1],
          ).createShader(r),
      );
      if (n < 1) {
        c.drawPath(
          ola,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(1, s.width * 0.018)
            ..color = const Color(0xAAFF9A90),
        );
      }
      c.restore();
    }
    c.drawPath(
      forma,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1, s.width * 0.028)
        ..color = const Color(0xFF3F070B),
    );
    // El brillo de arriba a la izquierda.
    c.drawOval(
      Rect.fromLTWH(
        r.left + r.width * 0.16,
        r.top + r.height * 0.14,
        r.width * 0.2,
        r.height * 0.12,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s.width * 0.03),
    );
  }

  @override
  bool shouldRepaint(_CorazonPainter old) =>
      old.e != e || old.lleno != lleno || old.nivel != nivel;
}

/// La calavera de los fallos contra muerte.
class Calavera extends StatelessWidget {
  const Calavera(this.e, {super.key, required this.size, required this.llena});

  final Estilo e;
  final double size;
  final bool llena;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _CalaveraPainter(e, llena),
  );
}

class _CalaveraPainter extends CustomPainter {
  const _CalaveraPainter(this.tema, this.llena);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;
  final bool llena;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final forma = calavera((Offset.zero & s).deflate(s.width * 0.05));
    if (llena) {
      c.drawPath(
        forma.shift(Offset(0, s.width * 0.04)),
        Paint()
          ..color = const Color(0x55000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s.width * 0.05),
      );
      c.drawPath(
        forma,
        Paint()
          ..color = _cuero(e) ? const Color(0xFFEFE6CF) : const Color(0xFF2B1A0E),
      );
    } else {
      c.drawPath(
        forma,
        Paint()..color = e.suave.withValues(alpha: 0.22),
      );
      c.drawPath(
        forma,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = e.suave.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_CalaveraPainter old) => old.tema != tema || old.llena != llena;
}

/// El medallón de una característica: un disco con su aro de metal y,
/// colgando, la plaquita de la puntuación.
class Medallon extends StatelessWidget {
  const Medallon(
    this.e, {
    super.key,
    required this.rotulo,
    required this.grande,
    this.chico = '',
  });

  final Estilo e;
  final String rotulo;

  /// Lo que va en el centro (el modificador) y en la plaquita (la
  /// puntuación). Si no hay plaquita, el valor entero va en el centro.
  final String grande;
  final String chico;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 84,
        height: 14,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(rotulo, maxLines: 1, style: e.titulo(10.5, c: e.suave)),
        ),
      ),
      const SizedBox(height: 3),
      SizedBox(
        width: 74,
        height: 84,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            SizedBox.square(
              dimension: 74,
              child: CustomPaint(
                painter: _MedallonPainter(e),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      grande,
                      textAlign: TextAlign.center,
                      style: e.titulo(grande.length > 3 ? 17 : 25),
                    ),
                  ),
                ),
              ),
            ),
            if (chico.isNotEmpty)
              Positioned(
                bottom: 0,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: e.acento,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: _metal(e)[1], width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: e.sombra,
                        blurRadius: 3,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Text(
                    chico,
                    textAlign: TextAlign.center,
                    style: e.titulo(12.5, c: e.acentoTinta),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _MedallonPainter extends CustomPainter {
  const _MedallonPainter(this.tema);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.width / 2 - 2;
    c.drawCircle(
      o.translate(0, 2.5),
      r,
      Paint()
        ..color = e.sombra
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = SweepGradient(
          colors: [
            _metal(e)[0],
            _metal(e)[2],
            _metal(e)[1],
            _metal(e)[0],
            _metal(e)[2],
            _metal(e)[0],
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    c.drawCircle(
      o,
      r - 5,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [
            Color.lerp(e.tarjeta, Colors.white, _cuero(e) ? 0.08 : 0.35)!,
            e.tarjeta,
            Color.lerp(e.tarjeta, Colors.black, 0.18)!,
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r - 5)),
    );
    final filo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = e.borde.withValues(alpha: 0.75);
    c.drawCircle(o, r - 5, filo);
    c.drawCircle(o, r - 8.5, filo..color = e.borde.withValues(alpha: 0.4));
    // Los cuatro clavos del aro.
    for (var i = 0; i < 4; i++) {
      final a = pi / 4 + i * pi / 2;
      c.drawCircle(
        o + Offset(cos(a), sin(a)) * (r - 2.5),
        1.3,
        Paint()..color = _metal(e)[2],
      );
    }
  }

  @override
  bool shouldRepaint(_MedallonPainter old) => old.tema != tema;
}
