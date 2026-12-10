import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'adornos.dart' show runa;
import 'estilo.dart';
import 'iconos.dart';

// Los fondos de los temas de clase. Encima del papel, el cuero o la noche
// del tema (ya teñidos) se dibujan los motivos de su clase, con los colores
// del propio tema: zarpazos para el bárbaro, pentagramas para el bardo, el
// ojo del patrón para el brujo… y, abajo a la derecha, su emblema grande.
// Todo dibujado, sin imágenes; los emblemas son de game-icons.net.

/// El emblema de cada clase (el mismo de la cabecera).
const emblemaDeClase = {
  'Bárbaro': 'lorc-battle-axe',
  'Bardo': 'lorc-lyre',
  'Brujo': 'lorc-evil-book',
  'Clérigo': 'lorc-holy-symbol',
  'Druida': 'lorc-sprout',
  'Explorador': 'lorc-high-shot',
  'Guerrero': 'lorc-crossed-swords',
  'Hechicero': 'lorc-fire-silhouette',
  'Mago': 'lorc-wizard-staff',
  'Monje': 'lorc-meditation',
  'Paladín': 'lorc-winged-sword',
  'Pícaro': 'lorc-daggers',
};

/// Pinta un icono de rol centrado en [o], de [tam] de lado.
void pintarIcono(
  Canvas c,
  String nombre,
  Offset o,
  double tam,
  Paint p, {
  double giro = 0,
}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  c.scale(tam / 512);
  c.translate(-256, -256);
  c.drawPath(trazadoDeIcono(nombre), p);
  c.restore();
}

/// Los motivos de la clase de [e] sobre el fondo ya pintado.
void pintarMotivosDeClase(Canvas c, Size s, Estilo e) {
  final clase = e.clase;
  if (clase == null) return;
  final rnd = Random(clase.hashCode & 0xffff);
  final claro = e.brillo == Brightness.light;
  // La tinta de los motivos: oscura en los claros, el acento en los oscuros.
  final tinta = claro ? e.tinta : e.acento;
  Paint trazo(double a, [double w = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..color = tinta.withValues(alpha: a);
  Paint relleno(double a, [Color? col]) =>
      Paint()..color = (col ?? tinta).withValues(alpha: a);

  switch (clase) {
    case 'Bárbaro':
      _barbaro(c, s, e, rnd, trazo, relleno);
    case 'Bardo':
      _bardo(c, s, rnd, trazo, relleno);
    case 'Brujo':
      _brujo(c, s, e, rnd, trazo, relleno);
    case 'Clérigo':
      _clerigo(c, s, e, trazo, relleno);
    case 'Druida':
      _druida(c, s, rnd, trazo, relleno);
    case 'Explorador':
      _explorador(c, s, rnd, trazo, relleno);
    case 'Guerrero':
      _guerrero(c, s, e, trazo, relleno);
    case 'Hechicero':
      _hechicero(c, s, e, rnd, trazo, relleno);
    case 'Mago':
      _mago(c, s, rnd, trazo, relleno);
    case 'Monje':
      _monje(c, s, rnd, trazo, relleno);
    case 'Paladín':
      _paladin(c, s, e, trazo, relleno);
    case 'Pícaro':
      _picaro(c, s, e, rnd, trazo, relleno);
  }

  // El emblema grande, abajo a la derecha, dentro de un doble cerco.
  final emblema = emblemaDeClase[clase];
  if (emblema != null && clase != 'Monje') {
    final o = Offset(s.width * 0.74, s.height * 0.8);
    final r = s.width * 0.27;
    c.drawCircle(o, r, trazo(0.16));
    c.drawCircle(o, r * 0.93, trazo(0.1, 0.6));
    for (var i = 0; i < 48; i++) {
      final d = Offset(cos(i * pi / 24), sin(i * pi / 24));
      c.drawLine(o + d * (r * 0.93), o + d * r, trazo(0.12, 0.6));
    }
    pintarIcono(c, emblema, o, r * 1.35, relleno(claro ? 0.09 : 0.12));
  }
}

typedef _Trazo = Paint Function(double a, [double w]);
typedef _Relleno = Paint Function(double a, [Color? col]);

Offset _al(Random r, Size s) =>
    Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);

// --- Bárbaro: zarpazos y salpicaduras ---------------------------------------

void _barbaro(Canvas c, Size s, Estilo e, Random rnd, _Trazo t, _Relleno f) {
  final sangre = const Color(0xFF3A0000);
  for (var g = 0; g < 4; g++) {
    // Alternan: desde el borde izquierdo y hacia el derecho, para que
    // asomen por los lados de las tarjetas.
    final izq = g.isEven;
    final o = Offset(
      s.width * (izq ? -0.05 : 0.62) + rnd.nextDouble() * 20,
      s.height * (0.2 + g * 0.2 + rnd.nextDouble() * 0.05),
    );
    final giro = -0.75 + rnd.nextDouble() * 0.35;
    final largo = 170 + rnd.nextDouble() * 60;
    final dir = Offset(cos(giro), sin(giro));
    final normal = Offset(-dir.dy, dir.dx);
    for (var k = 0; k < 4; k++) {
      final p0 = o + normal * (k * 17.0) + dir * (k == 0 || k == 3 ? 14 : 0);
      final p1 = p0 + dir * largo * (k == 0 || k == 3 ? 0.8 : 1);
      final medio = (p0 + p1) / 2 + normal * 6;
      // Un tajo: ancho en medio, afilado en las puntas.
      final tajo = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(
          medio.dx + normal.dx * 11,
          medio.dy + normal.dy * 11,
          p1.dx,
          p1.dy,
        )
        ..quadraticBezierTo(
          medio.dx - normal.dx * 11,
          medio.dy - normal.dy * 11,
          p0.dx,
          p0.dy,
        );
      // El surco hondo y el borde que coge la luz.
      c.drawPath(tajo.shift(const Offset(1.5, -1.5)), f(0.35));
      c.drawPath(tajo, f(0.7, Colors.black));
      c.drawPath(tajo.shift(const Offset(-0.6, 0.6)), f(0.35, sangre));
    }
    // Salpicaduras.
    for (var k = 0; k < 7; k++) {
      c.drawCircle(
        o +
            dir * (largo * rnd.nextDouble()) +
            normal * (rnd.nextDouble() * 90 - 15),
        1 + rnd.nextDouble() * 3,
        f(0.55, sangre),
      );
    }
  }
  // Pintura de guerra: tres franjas en la esquina de arriba.
  for (var k = 0; k < 3; k++) {
    c.drawLine(
      Offset(s.width - 30 - k * 14.0, 0),
      Offset(s.width - 70 - k * 14.0, 90),
      t(0.12, 7),
    );
  }
}

// --- Bardo: pentagramas con notas ------------------------------------------

void _bardo(Canvas c, Size s, Random rnd, _Trazo t, _Relleno f) {
  for (var k = 0; k < 3; k++) {
    final y0 = s.height * (0.16 + k * 0.3);
    final amp = 18 + rnd.nextDouble() * 14;
    final fase = rnd.nextDouble() * pi;
    double y(double x, int linea) =>
        y0 + linea * 7 + sin(x / s.width * 2.4 * pi + fase) * amp - x * 0.12;
    for (var l = 0; l < 5; l++) {
      final p = Path()..moveTo(0, y(0, l));
      for (var x = 6.0; x <= s.width; x += 6) {
        p.lineTo(x, y(x, l));
      }
      c.drawPath(p, t(0.16, 0.8));
    }
    // Las notas, sentadas en el pentagrama.
    var x = 30.0 + rnd.nextDouble() * 30;
    while (x < s.width - 20) {
      final l = rnd.nextInt(5);
      final cabeza = Offset(x, y(x, l) - 3.5);
      final dosJuntas = rnd.nextDouble() < 0.35;
      void nota(Offset o) {
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(-0.35);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 9, height: 6.4),
          f(0.32),
        );
        c.restore();
        c.drawLine(
          o + const Offset(4, -1),
          o + const Offset(4, -24),
          t(0.32, 1.1),
        );
      }

      nota(cabeza);
      if (dosJuntas) {
        final otra = Offset(x + 16, y(x + 16, (l + 2) % 5) - 3.5);
        nota(otra);
        c.drawLine(
          cabeza + const Offset(4, -24),
          otra + const Offset(4, -24),
          t(0.32, 3),
        );
        x += 16;
      } else if (rnd.nextBool()) {
        // Corchea con su banderita.
        final top = cabeza + const Offset(4, -24);
        c.drawPath(
          Path()
            ..moveTo(top.dx, top.dy)
            ..quadraticBezierTo(
              top.dx + 9,
              top.dy + 6,
              top.dx + 6,
              top.dy + 14,
            ),
          t(0.32, 1.2),
        );
      }
      x += 34 + rnd.nextDouble() * 40;
    }
    // Una clave de sol esquemática al principio.
    final o = Offset(14, y(14, 2));
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy + 18)
        ..cubicTo(o.dx - 10, o.dy + 4, o.dx + 12, o.dy - 6, o.dx + 2, o.dy - 26)
        ..cubicTo(
          o.dx - 6,
          o.dy - 12,
          o.dx + 14,
          o.dy + 6,
          o.dx + 2,
          o.dy + 10,
        ),
      t(0.3, 1.4),
    );
  }
}

// --- Brujo: el ojo del patrón y sus tentáculos --------------------------------

void _brujo(Canvas c, Size s, Estilo e, Random rnd, _Trazo t, _Relleno f) {
  final o = Offset(s.width * 0.5, s.height * 0.4);
  final r = s.width * 0.36;
  // El sello del pacto: círculos, heptagrama y runas.
  c.drawCircle(o, r, t(0.2));
  c.drawCircle(o, r * 0.88, t(0.14, 0.7));
  final estrella = Path();
  for (var i = 0; i <= 7; i++) {
    final a = -pi / 2 + i * 3 * 2 * pi / 7;
    final p = o + Offset(cos(a), sin(a)) * (r * 0.88);
    i == 0 ? estrella.moveTo(p.dx, p.dy) : estrella.lineTo(p.dx, p.dy);
  }
  c.drawPath(estrella, t(0.13, 0.8));
  for (var i = 0; i < 21; i++) {
    final a = i * 2 * pi / 21;
    runa(
      c,
      o + Offset(cos(a), sin(a)) * (r * 0.94),
      r * 0.035,
      a + pi / 2,
      t(0.22, 0.8),
      rnd,
    );
  }
  // El ojo, con su brillo.
  final ancho = r * 0.62;
  final ojo = Path()
    ..moveTo(o.dx - ancho, o.dy)
    ..quadraticBezierTo(o.dx, o.dy - ancho * 0.7, o.dx + ancho, o.dy)
    ..quadraticBezierTo(o.dx, o.dy + ancho * 0.7, o.dx - ancho, o.dy);
  c.drawPath(
    ojo,
    Paint()
      ..color = e.acento.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
  );
  c.drawPath(ojo, t(0.4, 1.3));
  c.drawCircle(o, ancho * 0.32, t(0.4, 1.2));
  c.drawOval(
    Rect.fromCenter(center: o, width: ancho * 0.12, height: ancho * 0.5),
    f(0.45),
  );
  // Tentáculos desde las esquinas de abajo.
  for (final (x0, lado) in [(0.0, 1.0), (s.width, -1.0)]) {
    for (var k = 0; k < 3; k++) {
      final base = Offset(x0, s.height * (0.7 + k * 0.1));
      final punta =
          base + Offset(lado * (120 + rnd.nextDouble() * 90), -150 - k * 40.0);
      final ctrl1 = base + Offset(lado * 90, -20);
      final ctrl2 = punta + Offset(-lado * 60, 70);
      final p = Path()
        ..moveTo(base.dx, base.dy)
        ..cubicTo(ctrl1.dx, ctrl1.dy, ctrl2.dx, ctrl2.dy, punta.dx, punta.dy);
      c.drawPath(p, t(0.18, 7 - k * 1.5));
      // Ventosas.
      for (final m in p.computeMetrics()) {
        for (var d = 20.0; d < m.length - 10; d += 18) {
          final tg = m.getTangentForOffset(d)!;
          c.drawCircle(tg.position, 1.6, f(0.35));
        }
      }
    }
  }
}

// --- Clérigo: rayos de luz y halo ---------------------------------------------

void _clerigo(Canvas c, Size s, Estilo e, _Trazo t, _Relleno f) {
  final o = Offset(s.width / 2, -s.height * 0.05);
  const oro = Color(0xFFD9A93A);
  for (var i = 0; i < 18; i++) {
    final a = pi * (0.08 + i * 0.84 / 17);
    final ancho = 0.035;
    final largo = s.height * 1.3;
    final p = Path()
      ..moveTo(o.dx, o.dy)
      ..lineTo(o.dx + cos(a - ancho) * largo, o.dy + sin(a - ancho) * largo)
      ..lineTo(o.dx + cos(a + ancho) * largo, o.dy + sin(a + ancho) * largo)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = ui.Gradient.radial(o, largo * 0.8, [
          oro.withValues(alpha: i.isEven ? 0.16 : 0.08),
          oro.withValues(alpha: 0),
        ]),
    );
  }
  // El halo de arriba.
  for (var k = 0; k < 3; k++) {
    c.drawCircle(o, s.width * (0.32 + k * 0.07), t(0.14 - k * 0.03, 1.2));
  }
  // Una cenefa de cruces griegas a lo largo de los lados.
  for (var y = 60.0; y < s.height - 40; y += 46) {
    for (final x in [20.0, s.width - 20]) {
      c.drawLine(Offset(x - 5, y), Offset(x + 5, y), t(0.22, 2));
      c.drawLine(Offset(x, y - 5), Offset(x, y + 5), t(0.22, 2));
    }
  }
}

// --- Druida: enredaderas por los bordes ---------------------------------------

void _druida(Canvas c, Size s, Random rnd, _Trazo t, _Relleno f) {
  const hoja = Color(0xFF7BD08A);
  for (final lado in [0.0, 1.0]) {
    final x0 = lado == 0 ? 16.0 : s.width - 16;
    final tallo = Path()..moveTo(x0, s.height);
    var y = s.height;
    final puntos = <Offset>[];
    while (y > -20) {
      final y1 = y - 60;
      final dx = (rnd.nextDouble() - 0.5) * 34;
      tallo.quadraticBezierTo(x0 + dx * 2, y - 30, x0 + dx, y1);
      puntos.add(Offset(x0 + dx, y1));
      y = y1;
    }
    c.drawPath(tallo, t(0.3, 2.2));
    for (final p in puntos) {
      for (final dir in [-1.0, 1.0]) {
        if (rnd.nextDouble() < 0.25) continue;
        final giro = dir * (0.6 + rnd.nextDouble() * 0.6) - pi / 2;
        final l = 14 + rnd.nextDouble() * 10;
        c.save();
        c.translate(p.dx, p.dy);
        c.rotate(giro + pi / 2);
        final h = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(l * 0.45, -l * 0.5, 0, -l)
          ..quadraticBezierTo(-l * 0.45, -l * 0.5, 0, 0);
        c.drawPath(h, f(0.3, hoja));
        c.drawLine(Offset.zero, Offset(0, -l * 0.85), t(0.25, 0.6));
        c.restore();
      }
      // Alguna florecilla.
      if (rnd.nextDouble() < 0.2) {
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * pi / 5;
          c.drawCircle(
            p + Offset(cos(a), sin(a)) * 4,
            3,
            f(0.35, const Color(0xFFF2E6A0)),
          );
        }
      }
    }
  }
  // Esporas que flotan.
  for (var i = 0; i < 40; i++) {
    c.drawCircle(
      _al(rnd, s),
      0.8 + rnd.nextDouble() * 1.6,
      f(0.12 + rnd.nextDouble() * 0.2, hoja),
    );
  }
}

// --- Explorador: curvas de nivel y un rastro de huellas -----------------------

void _explorador(Canvas c, Size s, Random rnd, _Trazo t, _Relleno f) {
  for (final (cx, cy, n) in [(0.25, 0.28, 7), (0.8, 0.55, 6)]) {
    final o = Offset(s.width * cx, s.height * cy);
    final fases = [for (var k = 0; k < 4; k++) rnd.nextDouble() * pi * 2];
    for (var k = 1; k <= n; k++) {
      final p = Path();
      for (var i = 0; i <= 72; i++) {
        final a = i * 2 * pi / 72;
        final r =
            k *
            18.0 *
            (1 +
                0.18 * sin(a * 2 + fases[0]) +
                0.1 * sin(a * 3 + fases[1] + k * 0.3));
        final q = o + Offset(cos(a) * r * 1.3, sin(a) * r);
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      c.drawPath(p, t(k == n ? 0.2 : 0.12, k.isEven ? 1 : 0.6));
    }
    // La cota en la cumbre.
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy - 6)
        ..lineTo(o.dx + 5, o.dy + 3)
        ..lineTo(o.dx - 5, o.dy + 3)
        ..close(),
      f(0.3),
    );
  }
  // Un rastro de huellas de lobo que cruza la página.
  final rastro = Path()
    ..moveTo(-10, s.height * 0.92)
    ..cubicTo(
      s.width * 0.3,
      s.height * 0.7,
      s.width * 0.2,
      s.height * 0.45,
      s.width * 0.55,
      s.height * 0.32,
    )
    ..cubicTo(
      s.width * 0.8,
      s.height * 0.22,
      s.width * 0.7,
      s.height * 0.08,
      s.width + 10,
      s.height * 0.02,
    );
  for (final m in rastro.computeMetrics()) {
    var lado = 1.0;
    for (var d = 0.0; d < m.length; d += 38) {
      final tg = m.getTangentForOffset(d)!;
      final n = Offset(-tg.vector.dy, tg.vector.dx);
      final o = tg.position + n * (7 * lado);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(atan2(tg.vector.dy, tg.vector.dx) + pi / 2);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 7, height: 6),
        f(0.25),
      );
      for (final dx in [-4.0, -1.4, 1.4, 4.0]) {
        c.drawCircle(Offset(dx, -6 + dx.abs() * 0.4), 1.5, f(0.25));
      }
      c.restore();
      lado = -lado;
    }
  }
  // La línea discontinua del camino.
  for (final m in rastro.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += 14) {
      c.drawPath(m.extractPath(d, d + 6), t(0.14, 1));
    }
  }
}

// --- Guerrero: placas con remaches y acero cepillado --------------------------

void _guerrero(Canvas c, Size s, Estilo e, _Trazo t, _Relleno f) {
  // Acero cepillado.
  for (var y = 0.0; y < s.height; y += 3) {
    c.drawLine(Offset(0, y), Offset(s.width, y + 0.5), t(0.025, 0.6));
  }
  // Las juntas de las placas.
  for (final y in [s.height * 0.33, s.height * 0.66]) {
    c.drawLine(
      Offset(0, y),
      Offset(s.width, y),
      Paint()
        ..strokeWidth = 2
        ..color = Colors.black.withValues(alpha: 0.35),
    );
    c.drawLine(Offset(0, y + 2), Offset(s.width, y + 2), t(0.12, 0.8));
  }
  // Remaches por el borde y por las juntas.
  void remache(Offset o) {
    c.drawCircle(
      o + const Offset(1, 1.5),
      4,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    c.drawCircle(
      o,
      4,
      Paint()
        ..shader = ui.Gradient.radial(
          o - const Offset(1.4, 1.4),
          5,
          [
            Colors.white.withValues(alpha: 0.55),
            e.acento.withValues(alpha: 0.5),
            Colors.black.withValues(alpha: 0.4),
          ],
          [0, 0.5, 1],
        ),
    );
  }

  for (var x = 28.0; x < s.width - 10; x += 34) {
    remache(Offset(x, 26));
    remache(Offset(x, s.height - 26));
    remache(Offset(x, s.height * 0.33 + 12));
    remache(Offset(x, s.height * 0.66 + 12));
  }
  for (var y = 60.0; y < s.height - 40; y += 34) {
    remache(Offset(26, y));
    remache(Offset(s.width - 26, y));
  }
  // Un galón (chevron) de sargento en el centro.
  final o = Offset(s.width / 2, s.height * 0.18);
  for (var k = 0; k < 3; k++) {
    c.drawPath(
      Path()
        ..moveTo(o.dx - 40, o.dy + k * 14.0)
        ..lineTo(o.dx, o.dy - 22 + k * 14.0)
        ..lineTo(o.dx + 40, o.dy + k * 14.0),
      t(0.18, 5),
    );
  }
}

// --- Hechicero: escamas de dragón y ascuas ------------------------------------

void _hechicero(Canvas c, Size s, Estilo e, Random rnd, _Trazo t, _Relleno f) {
  // Escamas: filas de arcos, más marcadas abajo.
  const r = 16.0;
  var fila = 0;
  for (var y = s.height * 0.35; y < s.height + r; y += r * 0.9) {
    final desfase = fila.isEven ? 0.0 : r;
    final alfa = (0.04 + (y - s.height * 0.35) / s.height * 0.3).clamp(
      0.0,
      0.22,
    );
    for (var x = -r + desfase; x < s.width + r; x += r * 2) {
      final arco = Path()
        ..addArc(Rect.fromCircle(center: Offset(x, y), radius: r), 0, pi);
      c.drawPath(arco, t(alfa, 1.1));
      c.drawPath(
        Path()..addArc(
          Rect.fromCircle(center: Offset(x, y + 2), radius: r * 0.6),
          0.4,
          pi - 0.8,
        ),
        t(alfa * 0.5, 0.7),
      );
    }
    fila++;
  }
  // Ascuas que suben, con su brillo.
  const ascua = Color(0xFFFFB36B);
  for (var i = 0; i < 46; i++) {
    final o = Offset(
      rnd.nextDouble() * s.width,
      s.height * (0.1 + rnd.nextDouble() * 0.85),
    );
    final rr = 0.8 + rnd.nextDouble() * 2.2;
    c.drawCircle(
      o,
      rr * 3,
      Paint()
        ..color = ascua.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    c.drawCircle(o, rr, Paint()..color = ascua.withValues(alpha: 0.55));
  }
  // Un resplandor de fuego desde abajo.
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, s.height),
        Offset(0, s.height * 0.55),
        [const Color(0xFFFF6A2A).withValues(alpha: 0.16), Colors.transparent],
      ),
  );
}

// --- Mago: carta de estrellas -------------------------------------------------

void _mago(Canvas c, Size s, Random rnd, _Trazo t, _Relleno f) {
  // La retícula del astrolabio: círculos y meridianos desde un polo.
  final polo = Offset(s.width * 0.15, s.height * 0.12);
  for (var k = 1; k <= 9; k++) {
    c.drawCircle(polo, k * 70.0, t(k.isEven ? 0.12 : 0.07, 0.7));
  }
  for (var i = 0; i < 12; i++) {
    final a = i * pi / 12 - 0.1;
    c.drawLine(polo, polo + Offset(cos(a), sin(a)) * 900, t(0.07, 0.6));
  }
  // Grados en el primer círculo grande.
  for (var i = 0; i < 90; i++) {
    final a = i * pi / 45;
    final d = Offset(cos(a), sin(a));
    c.drawLine(
      polo + d * 210,
      polo + d * (i % 5 == 0 ? 220 : 215),
      t(0.2, 0.6),
    );
  }
  // Constelaciones.
  for (final pts in const [
    [(0.55, 0.2), (0.63, 0.16), (0.72, 0.21), (0.8, 0.17), (0.86, 0.25)],
    [(0.12, 0.55), (0.2, 0.5), (0.3, 0.56), (0.26, 0.64), (0.2, 0.5)],
    [(0.58, 0.45), (0.66, 0.5), (0.62, 0.58), (0.7, 0.62)],
  ]) {
    final ps = [for (final (x, y) in pts) Offset(s.width * x, s.height * y)];
    c.drawPath(Path()..addPolygon(ps, false), t(0.25, 0.8));
    for (final p in ps) {
      _estrella(c, p, 4.5, f(0.5));
    }
  }
  for (var i = 0; i < 60; i++) {
    final p = _al(rnd, s);
    rnd.nextDouble() < 0.15
        ? _estrella(c, p, 3, f(0.35))
        : c.drawCircle(p, 0.6 + rnd.nextDouble(), f(0.3));
  }
  // Una luna creciente.
  final luna = Offset(s.width * 0.86, s.height * 0.08);
  c.drawPath(
    Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: luna, radius: 18)),
      Path()..addOval(
        Rect.fromCircle(center: luna + const Offset(7, -4), radius: 16),
      ),
    ),
    f(0.3),
  );
}

void _estrella(Canvas c, Offset o, double r, Paint p) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4 - pi / 2;
    final rr = i.isEven ? r : r * 0.32;
    final q = o + Offset(cos(a), sin(a)) * rr;
    i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
  }
  c.drawPath(path..close(), p);
}

// --- Monje: ensō, bambú y el emblema dentro del círculo -----------------------

void _monje(Canvas c, Size s, Random rnd, _Trazo t, _Relleno f) {
  // El ensō: un trazo de pincel que casi se cierra.
  final o = Offset(s.width * 0.6, s.height * 0.62);
  final r = s.width * 0.3;
  for (var i = 0; i < 140; i++) {
    final a = -pi * 0.35 + i / 140 * pi * 1.82;
    final grosor = 3 + 9 * sin(i / 140 * pi) + rnd.nextDouble() * 1.5;
    c.drawCircle(o + Offset(cos(a), sin(a)) * r, grosor, f(0.07));
  }
  pintarIcono(c, 'lorc-meditation', o, r * 1.1, f(0.1));
  // Bambú a la izquierda.
  for (final (x, alto, ancho) in [(22.0, 0.9, 10.0), (44.0, 0.7, 8.0)]) {
    var y = s.height;
    while (y > s.height * (1 - alto)) {
      final tramo = 46 + rnd.nextDouble() * 20;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - ancho / 2, y - tramo + 2, ancho, tramo - 4),
          const Radius.circular(3),
        ),
        f(0.13),
      );
      c.drawLine(
        Offset(x - ancho / 2 - 1, y - tramo),
        Offset(x + ancho / 2 + 1, y - tramo),
        t(0.25, 1.6),
      );
      if (rnd.nextDouble() < 0.4) {
        final p = Offset(x, y - tramo);
        final lado = rnd.nextBool() ? 1.0 : -1.0;
        for (var k = 0; k < 3; k++) {
          c.save();
          c.translate(p.dx, p.dy);
          c.rotate(lado * (0.5 + k * 0.35));
          c.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(5, -16, 0, -34)
              ..quadraticBezierTo(-5, -16, 0, 0),
            f(0.13),
          );
          c.restore();
        }
      }
      y -= tramo;
    }
  }
  // El sello rojo del maestro, abajo a la derecha.
  final sello = Rect.fromLTWH(s.width - 64, s.height - 110, 34, 34);
  c.drawRRect(
    RRect.fromRectAndRadius(sello, const Radius.circular(3)),
    f(0.35, const Color(0xFFB3261E)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(sello.deflate(4), const Radius.circular(2)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFBE3C8).withValues(alpha: 0.6),
  );
}

// --- Paladín: sol de juramento y cruces --------------------------------------

void _paladin(Canvas c, Size s, Estilo e, _Trazo t, _Relleno f) {
  final o = Offset(s.width / 2, s.height * 0.42);
  // El sol: rayos rectos y ondulados alternos.
  for (var i = 0; i < 32; i++) {
    final a = i * pi / 16;
    final d = Offset(cos(a), sin(a));
    final n = Offset(-d.dy, d.dx);
    final r0 = s.width * 0.18;
    final r1 = s.width * (i.isEven ? 0.48 : 0.38);
    if (i.isEven) {
      c.drawPath(
        Path()
          ..moveTo((o + d * r0 + n * 7).dx, (o + d * r0 + n * 7).dy)
          ..lineTo((o + d * r1).dx, (o + d * r1).dy)
          ..lineTo((o + d * r0 - n * 7).dx, (o + d * r0 - n * 7).dy)
          ..close(),
        f(0.1),
      );
    } else {
      final p = Path()..moveTo((o + d * r0).dx, (o + d * r0).dy);
      for (var k = 1; k <= 8; k++) {
        final q = o + d * (r0 + (r1 - r0) * k / 8) + n * (k.isEven ? 4 : -4);
        p.lineTo(q.dx, q.dy);
      }
      c.drawPath(p, t(0.17, 1));
    }
  }
  c.drawCircle(o, s.width * 0.17, t(0.24, 1.4));
  c.drawCircle(o, s.width * 0.155, t(0.12, 0.7));
  // Cruces patadas arriba y abajo.
  void cruz(Offset p, double r) {
    for (var k = 0; k < 4; k++) {
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(k * pi / 2);
      c.drawPath(
        Path()
          ..moveTo(-r * 0.18, 0)
          ..lineTo(-r * 0.5, -r)
          ..lineTo(r * 0.5, -r)
          ..lineTo(r * 0.18, 0)
          ..close(),
        f(0.2),
      );
      c.restore();
    }
  }

  for (var x = 40.0; x < s.width; x += 56) {
    cruz(Offset(x, 30), 7);
    cruz(Offset(x, s.height - 30), 7);
  }
}

// --- Pícaro: luna, sombras y dagas --------------------------------------------

void _picaro(Canvas c, Size s, Estilo e, Random rnd, _Trazo t, _Relleno f) {
  // La luna llena tras unas nubes, con halo.
  // Abajo a la izquierda, sobre los tejados: arriba se transparentaba
  // por las chapas de la cabecera.
  final luna = Offset(s.width * 0.2, s.height * 0.83);
  c.drawCircle(
    luna,
    70,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
  );
  c.drawCircle(
    luna,
    30,
    Paint()
      ..shader = ui.Gradient.radial(luna - const Offset(8, 8), 40, [
        const Color(0xFFF4F4FA).withValues(alpha: 0.45),
        const Color(0xFFB8BCC8).withValues(alpha: 0.3),
      ]),
  );
  for (final (dx, dy, rr) in const [
    (-8.0, -6.0, 5.0),
    (9.0, 4.0, 4.0),
    (-2.0, 12.0, 3.0),
  ]) {
    c.drawCircle(
      luna + Offset(dx, dy),
      rr,
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
  }
  for (final (x, y, w) in const [(0.12, 0.82, 110.0), (0.34, 0.85, 80.0)]) {
    c.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * x, s.height * y),
        width: w,
        height: 16,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }
  // Tejados de la ciudad, recortados abajo.
  final skyline = Path()..moveTo(0, s.height);
  var x = 0.0;
  while (x < s.width) {
    final ancho = 30 + rnd.nextDouble() * 50;
    final alto = s.height * (0.06 + rnd.nextDouble() * 0.07);
    skyline
      ..lineTo(x, s.height - alto)
      ..lineTo(x + ancho / 2, s.height - alto - 18)
      ..lineTo(x + ancho, s.height - alto);
    x += ancho;
  }
  skyline
    ..lineTo(s.width, s.height)
    ..close();
  c.drawPath(skyline, Paint()..color = Colors.black.withValues(alpha: 0.75));
  c.drawPath(skyline, t(0.25, 1));
  // Alguna ventana encendida.
  for (var i = 0; i < 9; i++) {
    final wx = rnd.nextDouble() * s.width;
    final wy = s.height * (0.955 - rnd.nextDouble() * 0.04);
    c.drawRect(
      Rect.fromLTWH(wx, wy, 4, 5),
      Paint()..color = const Color(0xFFFFC86B).withValues(alpha: 0.6),
    );
  }
  // Dagas clavadas aquí y allá.
  for (var i = 0; i < 7; i++) {
    pintarIcono(
      c,
      'lorc-daggers',
      Offset(
        s.width * (0.1 + rnd.nextDouble() * 0.8),
        s.height * (0.25 + i * 0.09),
      ),
      22 + rnd.nextDouble() * 12,
      f(0.18),
      giro: rnd.nextDouble() * pi,
    );
  }
  // Viñeta fuerte: la luz solo en el centro.
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(s.width / 2, s.height * 0.45),
        s.height * 0.75,
        [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
        [0.5, 1],
      ),
  );
}
