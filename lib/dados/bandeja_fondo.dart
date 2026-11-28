import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';

import '../adornos.dart';
import '../iconos_datos.dart';
import 'letra3d.dart';
import 'poliedros.dart';

// La bandeja de los dados, vista desde arriba como una caja de verdad:
// canto de madera, paredes que bajan hacia dentro y fondo de cuero con un
// grabado. La madera y el cuero son fotos (texturas CC0 de Poly Haven, en
// assets/texturas) que se tiñen para sacar cada modelo; las sombras, los
// grabados y las cenefas se dibujan.

/// Los modelos de bandeja. Salen de las fotos que mandó el usuario.
enum Tapete {
  roble('Roble y cuero azul', 'Con un d20 grabado'),
  nogal('Nogal y oro', 'Círculo rúnico y cenefa dorada'),
  mapa('Cerezo y mapa', 'Cuero claro con un mapa a tinta'),
  granate('Caoba y granate', 'Cuero rojo con un sol dorado'),
  tapete('Mesa de juego', 'Tapete verde con rosa de los vientos'),
  mazmorra('Mazmorra', 'Madera gris y plano de mazmorra'),
  arcano('Ébano arcano', 'Cuero violeta con runas de plata'),
  hueso('Abedul y hueso', 'Cuero claro con un d20 a tinta'),
  calavera('Calavera', 'Cuero negro con una calavera blanca');

  const Tapete(this.nombre, this.detalle);

  final String nombre;
  final String detalle;
}

/// Las fotos de madera y cuero, cargadas una vez al abrir la app. Si no
/// están (en los tests), la bandeja se pinta con colores lisos.
class Texturas {
  static ui.Image? madera;
  static ui.Image? cuero;

  static Future<void> cargar() async {
    madera ??= await _una('assets/texturas/madera.jpg');
    cuero ??= await _una('assets/texturas/cuero.jpg');
  }

  static Future<ui.Image?> _una(String ruta) async {
    try {
      final datos = await rootBundle.load(ruta);
      final codec = await ui.instantiateImageCodec(
        datos.buffer.asUint8List(),
        targetWidth: 512,
      );
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }
}

/// Lo que lleva grabado el fondo.
enum _Dibujo { d20, runas, mapa, sol, rosa, mazmorra, calavera }

class _Modelo {
  const _Modelo({
    required this.madera,
    required this.cuero,
    required this.cueroGris,
    required this.grabado,
    required this.relieve,
    required this.dibujo,
    required this.herraje,
    this.cenefa,
    this.hueso,
  });

  /// El metal de las cantoneras, los clavos y el filete del canto.
  final Color herraje;

  /// Si se da, el canto no es de madera sino de hueso o marfil, de este
  /// color, tallado en tramos.
  final Color? hueso;

  final _Dibujo dibujo;

  /// El color de la cenefa trenzada del canto, si la lleva.
  final Color? cenefa;

  /// El tinte de la madera (se multiplica por la foto).
  final Color madera;

  /// El tinte del cuero y si antes se le quita su color marrón.
  final Color cuero;
  final bool cueroGris;

  /// El color del grabado y el del filo de luz que le da relieve.
  final Color grabado;
  final Color relieve;
}

const _modelos = {
  Tapete.roble: _Modelo(
    madera: Color(0xFFF2D9B4),
    cuero: Color(0xFF5A6E9E),
    cueroGris: true,
    grabado: Color(0xE60A0E1A),
    relieve: Color(0x33BFD0FF),
    dibujo: _Dibujo.d20,
    herraje: Color(0xFFC9A55A),
  ),
  Tapete.nogal: _Modelo(
    madera: Color(0xFF7A5438),
    cuero: Color(0xFF8A6A4E),
    cueroGris: false,
    grabado: Color(0xF2EBC469),
    relieve: Color(0x8C1A0E05),
    dibujo: _Dibujo.runas,
    herraje: Color(0xFFF0CB6E),
    cenefa: Color(0xFFF0CB6E),
  ),
  Tapete.mapa: _Modelo(
    madera: Color(0xFFC9703F),
    cuero: Color(0xFFFFD9A0),
    cueroGris: false,
    grabado: Color(0xD93A1E0C),
    relieve: Color(0x40FFE9C4),
    dibujo: _Dibujo.mapa,
    herraje: Color(0xFFB87B3C),
  ),
  Tapete.granate: _Modelo(
    madera: Color(0xFF9A4A34),
    cuero: Color(0xFFB03A44),
    cueroGris: true,
    grabado: Color(0xF2F0CB6E),
    relieve: Color(0x8C2A0408),
    dibujo: _Dibujo.sol,
    herraje: Color(0xFFF0CB6E),
    cenefa: Color(0xFFF0CB6E),
  ),
  Tapete.tapete: _Modelo(
    madera: Color(0xFFD8B48A),
    cuero: Color(0xFF3F8A58),
    cueroGris: true,
    grabado: Color(0xD9062412),
    relieve: Color(0x33C8FFD8),
    dibujo: _Dibujo.rosa,
    herraje: Color(0xFFC9A55A),
  ),
  Tapete.mazmorra: _Modelo(
    madera: Color(0xFF8E8E92),
    cuero: Color(0xFF9A9AA2),
    cueroGris: true,
    grabado: Color(0xE60E0E12),
    relieve: Color(0x38FFFFFF),
    dibujo: _Dibujo.mazmorra,
    herraje: Color(0xFF6A6A72),
  ),
  Tapete.arcano: _Modelo(
    madera: Color(0xFF3A2E34),
    cuero: Color(0xFF6A4AA8),
    cueroGris: true,
    grabado: Color(0xF2E6E8F4),
    relieve: Color(0x8C12082A),
    dibujo: _Dibujo.runas,
    herraje: Color(0xFFD8DCEC),
    cenefa: Color(0xFFD8DCEC),
  ),
  Tapete.hueso: _Modelo(
    madera: Color(0xFFFFEFD4),
    cuero: Color(0xFFF2E6CC),
    cueroGris: true,
    grabado: Color(0xD94A2E14),
    relieve: Color(0x59FFFFFF),
    dibujo: _Dibujo.d20,
    herraje: Color(0xFF9A6A3A),
  ),
  Tapete.calavera: _Modelo(
    madera: Color(0xFF34343A),
    cuero: Color(0xFF2E2E36),
    cueroGris: true,
    grabado: Color(0xD9D8CFB8),
    relieve: Color(0xB3000000),
    dibujo: _Dibujo.calavera,
    herraje: Color(0xFF26262B),
    hueso: Color(0xFFEDE3CC),
  ),
};

class FondoBandejaPainter extends CustomPainter {
  const FondoBandejaPainter(this.tapete);

  final Tapete tapete;

  /// El canto de arriba de la pared y lo que baja hasta el fondo.
  static const double canto = 12;
  static const double pared = 15;

  /// Lo que ocupa el marco entero: los dados caen dentro.
  static const double marco = canto + pared;

  @override
  void paint(Canvas c, Size s) {
    final m = _modelos[tapete]!;
    final fuera = Offset.zero & s;
    final borde = fuera.deflate(canto);
    final suelo = fuera.deflate(marco);

    // La sombra de la caja sobre la mesa.
    c.drawRRect(
      RRect.fromRectAndRadius(
        fuera,
        const Radius.circular(7),
      ).shift(const Offset(3, 7)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    _suelo(c, suelo, m);
    c.save();
    c.clipRect(suelo);
    _grabado(c, suelo, m);
    _sombrasDelSuelo(c, suelo);
    c.restore();

    // Las cuatro paredes por dentro: cada una con su luz. La luz viene de
    // arriba a la izquierda, así que esas dos quedan a contraluz.
    _tabla(c, _trapecio(borde, suelo, 0), true, m, 0.62);
    _tabla(c, _trapecio(borde, suelo, 3), false, m, 0.5);
    _tabla(c, _trapecio(borde, suelo, 1), false, m, 0.2);
    _tabla(c, _trapecio(borde, suelo, 2), true, m, 0.08);

    // El canto de arriba, a inglete en las esquinas.
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(fuera, const Radius.circular(7)));
    for (var lado = 0; lado < 4; lado++) {
      _tabla(c, _trapecio(fuera, borde, lado), lado.isEven, m, 0);
    }
    final junta = Paint()
      ..strokeWidth = 0.8
      ..color = Colors.black.withValues(alpha: 0.45);
    for (final (a, b) in [
      (fuera.topLeft, suelo.topLeft),
      (fuera.topRight, suelo.topRight),
      (fuera.bottomLeft, suelo.bottomLeft),
      (fuera.bottomRight, suelo.bottomRight),
    ]) {
      c.drawLine(a, b, junta);
    }
    final hueso = m.hueso;
    if (hueso != null) _cantoDeHueso(c, fuera, borde, hueso);
    c.restore();
    final cenefa = m.cenefa;
    if (cenefa != null) {
      _cenefa(c, fuera, borde, cenefa);
    } else if (hueso == null) {
      _fileteYClavos(c, fuera, m.herraje);
    }
    _cantoneras(c, fuera, m.herraje, hueso);

    // Los filos: luz arriba y a la izquierda, sombra abajo y a la derecha.
    final luz = Paint()
      ..strokeWidth = 1.4
      ..color = Colors.white.withValues(alpha: 0.38);
    final sombra = Paint()
      ..strokeWidth = 1.4
      ..color = Colors.black.withValues(alpha: 0.5);
    final f = fuera.deflate(0.7);
    c.drawLine(f.topLeft, f.topRight, luz);
    c.drawLine(f.topLeft, f.bottomLeft, luz);
    c.drawLine(f.bottomLeft, f.bottomRight, sombra);
    c.drawLine(f.topRight, f.bottomRight, sombra);
    c.drawRect(
      borde,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.55),
    );
    c.drawLine(borde.bottomLeft, borde.bottomRight, luz..strokeWidth = 0.8);
    c.drawLine(borde.topRight, borde.bottomRight, luz);
  }

  /// El lado [lado] (0 arriba, 1 derecha, 2 abajo, 3 izquierda) del marco
  /// que queda entre los rectángulos [a] (fuera) y [b] (dentro).
  Path _trapecio(Rect a, Rect b, int lado) {
    final pa = [a.topLeft, a.topRight, a.bottomRight, a.bottomLeft];
    final pb = [b.topLeft, b.topRight, b.bottomRight, b.bottomLeft];
    final i = lado;
    final j = (lado + 1) % 4;
    return Path()..addPolygon([pa[i], pa[j], pb[j], pb[i]], true);
  }

  /// Una tabla de madera con la veta a lo largo, oscurecida [sombra] (0–1).
  void _tabla(Canvas c, Path p, bool tumbada, _Modelo m, double sombra) {
    final foto = Texturas.madera;
    if (foto == null) {
      c.drawPath(p, Paint()..color = Color.lerp(m.madera, Colors.black, 0.35)!);
    } else {
      // La veta de la foto va de arriba abajo: para las tablas tumbadas se
      // gira un cuarto de vuelta.
      final giro = Matrix4.identity()..scaleByDouble(0.55, 0.55, 1, 1);
      if (tumbada) giro.rotateZ(pi / 2);
      c.drawPath(
        p,
        Paint()
          ..shader = ui.ImageShader(
            foto,
            TileMode.mirror,
            TileMode.mirror,
            Float64List.fromList(giro.storage),
          )
          ..colorFilter = ColorFilter.mode(m.madera, BlendMode.modulate),
      );
    }
    if (sombra > 0) {
      c.drawPath(p, Paint()..color = Colors.black.withValues(alpha: sombra));
    }
  }

  void _suelo(Canvas c, Rect r, _Modelo m) {
    final foto = Texturas.cuero;
    if (foto == null) {
      c.drawRect(r, Paint()..color = Color.lerp(m.cuero, Colors.black, 0.45)!);
    } else {
      final escala = Matrix4.identity()..scaleByDouble(0.6, 0.6, 1, 1);
      final capa = Paint()
        ..shader = ui.ImageShader(
          foto,
          TileMode.mirror,
          TileMode.mirror,
          Float64List.fromList(escala.storage),
        );
      if (m.cueroGris) {
        // Sin su marrón y bien aclarado, para poder teñirlo de otro color.
        capa.colorFilter = const ColorFilter.matrix([
          0.75, 1.5, 0.3, 0, 30, //
          0.75, 1.5, 0.3, 0, 30, //
          0.75, 1.5, 0.3, 0, 30, //
          0, 0, 0, 1, 0,
        ]);
      } else {
        capa.colorFilter = const ColorFilter.matrix([
          1.9, 0, 0, 0, 25, //
          0, 1.9, 0, 0, 25, //
          0, 0, 1.9, 0, 25, //
          0, 0, 0, 1, 0,
        ]);
      }
      c.drawRect(r, capa);
      c.drawRect(
        r,
        Paint()
          ..color = m.cuero
          ..blendMode = BlendMode.multiply,
      );
    }
    // Más luz en el centro, como bajo una lámpara.
    c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.15, -0.2),
          radius: 0.95,
          colors: [
            Colors.white.withValues(alpha: 0.1),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.42),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(r),
    );
  }

  /// La sombra que echan las paredes dentro: larga la de arriba y la de la
  /// izquierda, corta la de las otras dos.
  void _sombrasDelSuelo(Canvas c, Rect r) {
    void franja(Rect zona, Alignment de, Alignment a, double fuerza) {
      c.drawRect(
        zona,
        Paint()
          ..shader = LinearGradient(
            begin: de,
            end: a,
            colors: [
              Colors.black.withValues(alpha: fuerza),
              Colors.transparent,
            ],
          ).createShader(zona),
      );
    }

    franja(
      Rect.fromLTWH(r.left, r.top, r.width, 34),
      Alignment.topCenter,
      Alignment.bottomCenter,
      0.62,
    );
    franja(
      Rect.fromLTWH(r.left, r.top, 28, r.height),
      Alignment.centerLeft,
      Alignment.centerRight,
      0.52,
    );
    franja(
      Rect.fromLTWH(r.left, r.bottom - 9, r.width, 9),
      Alignment.bottomCenter,
      Alignment.topCenter,
      0.3,
    );
    franja(
      Rect.fromLTWH(r.right - 9, r.top, 9, r.height),
      Alignment.centerRight,
      Alignment.centerLeft,
      0.3,
    );
  }

  // --- Los grabados ---------------------------------------------------------

  void _grabado(Canvas c, Rect r, _Modelo m) {
    // Cada trazo se pinta dos veces: el filo de luz, un pelo desplazado, y
    // encima el surco. Eso es lo que hace que parezca hundido en el cuero.
    for (final (color, corrido) in [
      (m.relieve, const Offset(1.1, 1.3)),
      (m.grabado, Offset.zero),
    ]) {
      c.save();
      c.translate(corrido.dx, corrido.dy);
      final medio = r.shortestSide;
      switch (m.dibujo) {
        case _Dibujo.d20:
          _d20(c, r.center, medio * 0.4, color);
        case _Dibujo.runas:
          _circuloRunico(c, r.center, medio * 0.42, color);
        case _Dibujo.mapa:
          _mapa(c, r, color);
        case _Dibujo.sol:
          _sol(c, r.center, medio * 0.42, color);
        case _Dibujo.rosa:
          _rosa(c, r.center, medio * 0.36, color);
        case _Dibujo.mazmorra:
          _mazmorra(c, r, color);
        case _Dibujo.calavera:
          _calavera(c, r.center, medio * 0.4, color);
      }
      c.restore();
    }
  }

  /// El dibujo de la calavera (de game-icons, como los iconos de rol).
  static const dibujoDeCalavera = 'lorc-crowned-skull';
  static Path? _trazoDeCalavera;

  /// Una calavera grabada en el cuero, dentro de un cerco de runas.
  void _calavera(Canvas c, Offset o, double radio, Color color) {
    final rnd = Random(13);
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = color;
    c.drawCircle(o, radio * 1.12, trazo);
    c.drawCircle(o, radio * 1.07, trazo..strokeWidth = 0.8);
    c.drawCircle(o, radio * 0.86, trazo..strokeWidth = 1.3);
    for (var i = 0; i < 26; i++) {
      final a = i * 2 * pi / 26;
      runa(
        c,
        o + Offset(cos(a), sin(a)) * (radio * 0.965),
        radio * 0.058,
        a + pi / 2,
        trazo..strokeWidth = 1.4,
        rnd,
      );
    }
    final dibujo = _trazoDeCalavera ??= parseSvgPathData(
      trazadosDeIconos[dibujoDeCalavera] ?? '',
    );
    // El lienzo del dibujo es de 512: se lleva al centro y a su tamaño.
    final lado = radio * 1.42;
    c.save();
    c.translate(o.dx - lado / 2, o.dy - lado / 2);
    c.scale(lado / 512);
    c.drawPath(dibujo, Paint()..color = color);
    c.restore();
  }

  /// Un d20 en líneas, con sus números, como grabado a fuego.
  void _d20(Canvas c, Offset o, double radio, Color color) {
    final p = Poliedro.de(20);
    final giro = p.giroPara(20, pi);
    final v = [for (final x in p.vertices) giro.girar(x)];
    Offset en(V3 x) => o + Offset(x.x, x.y) * radio;
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(2.2, radio * 0.022)
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final letra = TextStyle(
      fontFamily: 'Cinzel',
      fontWeight: FontWeight.w700,
      color: color,
    );
    for (var i = 0; i < p.lados.length; i++) {
      final cara = p.lados[i];
      final n = giro.girar(cara.normal);
      if (n.z <= 0.01) continue;
      c.drawPath(
        Path()..addPolygon([for (final k in cara.vertices) en(v[k])], true),
        trazo,
      );
      if (n.z < 0.3) continue;
      final centro = giro.girar(cara.centro);
      escribirEnCara(
        c,
        '${i + 1}',
        en(centro),
        v[cara.vertices.first] - centro,
        n,
        radio * (i == 19 ? 0.34 : 0.24),
        letra,
      );
    }
  }

  void _circuloRunico(Canvas c, Offset o, double radio, Color color) {
    final rnd = Random(21);
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..color = color;
    c.drawCircle(o, radio, trazo);
    c.drawCircle(o, radio * 0.95, trazo..strokeWidth = 0.8);
    c.drawCircle(o, radio * 0.76, trazo..strokeWidth = 1.4);
    c.drawCircle(o, radio * 0.36, trazo);
    for (var i = 0; i < 24; i++) {
      final a = i * 2 * pi / 24;
      runa(
        c,
        o + Offset(cos(a), sin(a)) * (radio * 0.855),
        radio * 0.055,
        a + pi / 2,
        trazo..strokeWidth = 1.5,
        rnd,
      );
    }
    // Una estrella de ocho puntas: dos cuadrados cruzados.
    for (var k = 0; k < 2; k++) {
      final cuadro = Path();
      for (var i = 0; i < 4; i++) {
        final a = k * pi / 4 + i * pi / 2;
        final q = o + Offset(cos(a), sin(a)) * (radio * 0.76);
        i == 0 ? cuadro.moveTo(q.dx, q.dy) : cuadro.lineTo(q.dx, q.dy);
      }
      c.drawPath(cuadro..close(), trazo..strokeWidth = 1.3);
    }
    for (var i = 0; i < 8; i++) {
      final d = Offset(cos(i * pi / 4), sin(i * pi / 4));
      c.drawLine(o + d * (radio * 0.36), o + d * (radio * 0.54), trazo);
      c.drawCircle(
        o + d * (radio * 0.58),
        radio * 0.025,
        Paint()..color = color,
      );
    }
    // En el centro, un d20 pequeño.
    final hex = Path();
    final tri = Path();
    for (var i = 0; i < 6; i++) {
      final a = -pi / 2 + i * pi / 3;
      final q = o + Offset(cos(a), sin(a)) * (radio * 0.27);
      i == 0 ? hex.moveTo(q.dx, q.dy) : hex.lineTo(q.dx, q.dy);
      if (i.isEven) {
        final t = o + Offset(cos(a), sin(a)) * (radio * 0.15);
        i == 0 ? tri.moveTo(t.dx, t.dy) : tri.lineTo(t.dx, t.dy);
        c.drawLine(t, q, trazo);
      }
    }
    c.drawPath(hex..close(), trazo);
    c.drawPath(tri..close(), trazo);
  }

  /// Un mapa a tinta: montañas, bosque, olas, una ruta con su cruz y una
  /// rosa de los vientos.
  void _mapa(Canvas c, Rect r, Color color) {
    final rnd = Random(9);
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    Offset en(double x, double y) =>
        Offset(r.left + r.width * x, r.top + r.height * y);
    final u = r.shortestSide;

    // Montañas: picos con una raya de sombra.
    for (final (x, y, n) in const [
      (0.22, 0.2, 5),
      (0.7, 0.36, 4),
      (0.3, 0.62, 3),
    ]) {
      for (var i = 0; i < n; i++) {
        final o =
            en(x, y) +
            Offset((i - n / 2) * u * 0.075, rnd.nextDouble() * u * 0.035);
        final t = u * (0.045 + rnd.nextDouble() * 0.03);
        c.drawPath(
          Path()
            ..moveTo(o.dx - t, o.dy + t * 0.9)
            ..lineTo(o.dx, o.dy - t * 0.6)
            ..lineTo(o.dx + t, o.dy + t * 0.9),
          tinta,
        );
        c.drawLine(
          Offset(o.dx, o.dy - t * 0.6),
          Offset(o.dx + t * 0.25, o.dy + t * 0.5),
          tinta,
        );
      }
    }
    // Un bosque de arbolitos.
    for (var i = 0; i < 14; i++) {
      final o = en(
        0.6 + rnd.nextDouble() * 0.28,
        0.66 + rnd.nextDouble() * 0.16,
      );
      final t = u * 0.02;
      c.drawCircle(o, t, tinta);
      c.drawLine(o + Offset(0, t), o + Offset(0, t * 2), tinta);
    }
    // Olas en una esquina.
    for (var f = 0; f < 4; f++) {
      final ola = Path();
      for (var i = 0; i <= 5; i++) {
        final p = en(0.08 + i * 0.045, 0.84 + f * 0.035);
        i == 0
            ? ola.moveTo(p.dx, p.dy)
            : ola.relativeQuadraticBezierTo(
                u * 0.022,
                i.isEven ? u * 0.02 : -u * 0.02,
                u * 0.045,
                0,
              );
      }
      c.drawPath(ola, tinta);
    }
    // La ruta, a trazos, hasta la cruz del tesoro.
    final ruta = Path()
      ..moveTo(en(0.14, 0.72).dx, en(0.14, 0.72).dy)
      ..cubicTo(
        en(0.3, 0.5).dx,
        en(0.3, 0.5).dy,
        en(0.48, 0.74).dx,
        en(0.48, 0.74).dy,
        en(0.62, 0.52).dx,
        en(0.62, 0.52).dy,
      );
    for (final metrica in ruta.computeMetrics()) {
      for (var d = 0.0; d < metrica.length; d += u * 0.045) {
        c.drawPath(metrica.extractPath(d, d + u * 0.022), tinta);
      }
    }
    final cruz = en(0.62, 0.52);
    final t = u * 0.03;
    c.drawLine(
      cruz - Offset(t, t),
      cruz + Offset(t, t),
      tinta..strokeWidth = 2.4,
    );
    c.drawLine(cruz - Offset(t, -t), cruz + Offset(t, -t), tinta);
    tinta.strokeWidth = 1.4;
    // La rosa de los vientos.
    final o = en(0.8, 0.17);
    final R = u * 0.11;
    c.drawCircle(o, R * 0.72, tinta);
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4 - pi / 2;
      final largo = R * (i.isEven ? 1.15 : 0.6);
      final punta = o + Offset(cos(a), sin(a)) * largo;
      final ala = R * 0.16;
      c.drawPath(
        Path()
          ..moveTo(o.dx + cos(a - pi / 2) * ala, o.dy + sin(a - pi / 2) * ala)
          ..lineTo(punta.dx, punta.dy)
          ..lineTo(o.dx + cos(a + pi / 2) * ala, o.dy + sin(a + pi / 2) * ala),
        tinta,
      );
    }
    // El recuadro del mapa.
    c.drawRect(r.deflate(7), tinta..strokeWidth = 1.6);
    c.drawRect(r.deflate(11), tinta..strokeWidth = 0.7);
  }

  /// Un sol de dieciséis rayos, con su cara de anillos.
  void _sol(Canvas c, Offset o, double radio, Color color) {
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    c.drawCircle(o, radio * 0.42, trazo);
    c.drawCircle(o, radio * 0.36, trazo..strokeWidth = 0.9);
    c.drawCircle(o, radio * 0.14, trazo..strokeWidth = 1.4);
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8 - pi / 2;
      final largo = radio * (i.isEven ? 1.0 : 0.72);
      final ala = pi / 16 * 0.85;
      final base = radio * 0.46;
      final punta = o + Offset(cos(a), sin(a)) * largo;
      final rayo = Path()
        ..moveTo(o.dx + cos(a - ala) * base, o.dy + sin(a - ala) * base)
        ..lineTo(punta.dx, punta.dy)
        ..lineTo(o.dx + cos(a + ala) * base, o.dy + sin(a + ala) * base);
      // Los rayos largos son rectos; los cortos, ondulados como llamas.
      c.drawPath(rayo, trazo);
      if (i.isEven) {
        c.drawLine(o + Offset(cos(a), sin(a)) * base, punta, trazo);
      }
    }
    for (var i = 0; i < 8; i++) {
      final d = Offset(cos(i * pi / 4), sin(i * pi / 4));
      c.drawLine(o + d * (radio * 0.14), o + d * (radio * 0.36), trazo);
    }
    c.drawCircle(o, radio * 1.08, trazo..strokeWidth = 0.9);
    c.drawCircle(o, radio * 1.13, trazo..strokeWidth = 1.5);
  }

  /// Una rosa de los vientos grande, de dieciséis puntas.
  void _rosa(Canvas c, Offset o, double radio, Color color) {
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    c.drawCircle(o, radio, trazo);
    c.drawCircle(o, radio * 0.93, trazo..strokeWidth = 0.8);
    c.drawCircle(o, radio * 0.5, trazo);
    for (var i = 0; i < 72; i++) {
      final d = Offset(cos(i * pi / 36), sin(i * pi / 36));
      c.drawLine(
        o + d * (radio * (i % 6 == 0 ? 0.86 : 0.93)),
        o + d * radio,
        trazo,
      );
    }
    trazo.strokeWidth = 1.5;
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8 - pi / 2;
      final largo =
          radio *
          (i % 4 == 0
              ? 1.3
              : i.isEven
              ? 0.86
              : 0.52);
      final punta = o + Offset(cos(a), sin(a)) * largo;
      final ala = radio * 0.12;
      final izq = o + Offset(cos(a - pi / 2), sin(a - pi / 2)) * ala;
      final der = o + Offset(cos(a + pi / 2), sin(a + pi / 2)) * ala;
      c.drawPath(
        Path()
          ..moveTo(izq.dx, izq.dy)
          ..lineTo(punta.dx, punta.dy)
          ..lineTo(der.dx, der.dy),
        trazo,
      );
      // Media punta rellena, como en las rosas de los mapas viejos.
      if (i.isEven) {
        c.drawPath(
          Path()
            ..moveTo(izq.dx, izq.dy)
            ..lineTo(punta.dx, punta.dy)
            ..lineTo(o.dx, o.dy)
            ..close(),
          Paint()..color = color.withValues(alpha: color.a * 0.45),
        );
      }
    }
  }

  /// El plano de una mazmorra: salas y pasillos sobre una cuadrícula.
  void _mazmorra(Canvas c, Rect r, Color color) {
    final rnd = Random(31);
    final celda = r.width / 9;
    final columnas = 9;
    final filas = (r.height / celda).floor();
    final muro = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.miter
      ..color = color;
    final fino = Paint()
      ..strokeWidth = 0.6
      ..color = color.withValues(alpha: color.a * 0.35);
    Offset en(num cx, num cy) =>
        Offset(r.left + cx * celda, r.top + cy * celda);

    // La cuadrícula, muy fina.
    for (var x = 1; x < columnas; x++) {
      c.drawLine(en(x, 0), en(x, filas + 1), fino);
    }
    for (var y = 1; y <= filas; y++) {
      c.drawLine(en(0, y), en(columnas, y), fino);
    }
    // Las salas, repartidas por franjas para que no se pisen.
    final salas = <Rect>[];
    final franjas = max(2, filas ~/ 4);
    for (var f = 0; f < franjas; f++) {
      for (var lado = 0; lado < 2; lado++) {
        final ancho = 2 + rnd.nextInt(2);
        final alto = 2 + rnd.nextInt(2);
        final x = lado == 0
            ? 1 + rnd.nextInt(2)
            : columnas - ancho - 1 - rnd.nextInt(2);
        final y = 1 + f * (filas ~/ franjas) + rnd.nextInt(2);
        if (y + alto >= filas) continue;
        salas.add(Rect.fromPoints(en(x, y), en(x + ancho, y + alto)));
      }
    }
    // Los pasillos: de cada sala a la siguiente, en escuadra.
    final pasillo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = celda * 0.5
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter
      ..color = color.withValues(alpha: color.a * 0.3);
    for (var i = 0; i + 1 < salas.length; i++) {
      final a = salas[i].center;
      final b = salas[i + 1].center;
      c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, a.dy)
          ..lineTo(b.dx, b.dy),
        pasillo,
      );
    }
    for (final sala in salas) {
      c.drawRect(
        sala,
        Paint()..color = color.withValues(alpha: color.a * 0.16),
      );
      c.drawRect(sala, muro);
      // Una columna o un cofre en alguna.
      if (rnd.nextBool()) {
        c.drawCircle(sala.center, celda * 0.16, muro);
      } else {
        c.drawRect(
          Rect.fromCenter(
            center: sala.center,
            width: celda * 0.5,
            height: celda * 0.34,
          ),
          muro,
        );
      }
    }
  }

  /// La cenefa del canto: dos hilos trenzados.
  /// El canto tallado en hueso: marfil con su brillo y, cada poco, una
  /// muesca, como una ristra de falanges.
  void _cantoDeHueso(Canvas c, Rect fuera, Rect dentro, Color color) {
    final claro = Color.lerp(color, Colors.white, 0.5)!;
    final oscuro = Color.lerp(color, const Color(0xFF6B5A3C), 0.55)!;
    for (var lado = 0; lado < 4; lado++) {
      final tumbado = lado.isEven;
      c.drawPath(
        _trapecio(fuera, dentro, lado),
        Paint()
          ..shader =
              LinearGradient(
                begin: tumbado ? Alignment.topCenter : Alignment.centerLeft,
                end: tumbado ? Alignment.bottomCenter : Alignment.centerRight,
                colors: lado == 0 || lado == 3
                    ? [claro, color, oscuro]
                    : [oscuro, color, claro],
                stops: const [0, 0.5, 1],
              ).createShader(switch (lado) {
                0 => Rect.fromLTRB(
                  fuera.left,
                  fuera.top,
                  fuera.right,
                  dentro.top,
                ),
                1 => Rect.fromLTRB(
                  dentro.right,
                  fuera.top,
                  fuera.right,
                  fuera.bottom,
                ),
                2 => Rect.fromLTRB(
                  fuera.left,
                  dentro.bottom,
                  fuera.right,
                  fuera.bottom,
                ),
                _ => Rect.fromLTRB(
                  fuera.left,
                  fuera.top,
                  dentro.left,
                  fuera.bottom,
                ),
              }),
      );
    }
    // Las muescas entre hueso y hueso, y las grietas finas del marfil.
    final surco = Paint()
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3A2E1C).withValues(alpha: 0.6);
    final brillo = Paint()
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.55);
    final grieta = Paint()
      ..strokeWidth = 0.6
      ..color = const Color(0xFF5A4A30).withValues(alpha: 0.35);
    final rnd = Random(7);
    void lado(Offset a, Offset b, Offset haciaDentro) {
      final largo = (b - a).distance;
      final d = (b - a) / largo;
      final tramos = max(3, (largo / 30).round());
      for (var i = 1; i < tramos; i++) {
        final p = a + d * (largo * i / tramos);
        c.drawLine(p + haciaDentro * 2, p + haciaDentro * (canto - 2), surco);
        c.drawLine(
          p + d * 1.4 + haciaDentro * 2.5,
          p + d * 1.4 + haciaDentro * (canto - 2.5),
          brillo,
        );
      }
      for (var i = 0; i < tramos; i++) {
        final p =
            a +
            d * (largo * (i + 0.2 + rnd.nextDouble() * 0.6) / tramos) +
            haciaDentro * (3 + rnd.nextDouble() * 4);
        c.drawLine(p, p + d * (4 + rnd.nextDouble() * 6) + haciaDentro, grieta);
      }
    }

    const m = canto + 12;
    lado(
      fuera.topLeft.translate(m, 0),
      fuera.topRight.translate(-m, 0),
      const Offset(0, 1),
    );
    lado(
      fuera.bottomLeft.translate(m, 0),
      fuera.bottomRight.translate(-m, 0),
      const Offset(0, -1),
    );
    lado(
      fuera.topLeft.translate(0, m),
      fuera.bottomLeft.translate(0, -m),
      const Offset(1, 0),
    );
    lado(
      fuera.topRight.translate(0, m),
      fuera.bottomRight.translate(0, -m),
      const Offset(-1, 0),
    );
  }

  /// En los cantos lisos: un filete de metal embutido a lo largo y un clavo
  /// de cabeza redonda cada poco.
  void _fileteYClavos(Canvas c, Rect fuera, Color metal) {
    final medio = fuera.deflate(canto / 2);
    const m = canto + 16;
    final filete = Paint()
      ..strokeWidth = 1.2
      ..color = metal.withValues(alpha: 0.8);
    final sombra = Paint()
      ..strokeWidth = 1
      ..color = Colors.black.withValues(alpha: 0.4);
    void lado(Offset a, Offset b) {
      final largo = (b - a).distance;
      final d = (b - a) / largo;
      final n = Offset(-d.dy, d.dx);
      c.drawLine(a + n * 0.9, b + n * 0.9, sombra);
      c.drawLine(a, b, filete);
      final clavos = max(2, (largo / 58).round());
      for (var i = 0; i <= clavos; i++) {
        _clavo(c, a + d * (largo * i / clavos), 2.5, metal);
      }
    }

    lado(Offset(medio.left + m, medio.top), Offset(medio.right - m, medio.top));
    lado(
      Offset(medio.left + m, medio.bottom),
      Offset(medio.right - m, medio.bottom),
    );
    lado(
      Offset(medio.left, medio.top + m),
      Offset(medio.left, medio.bottom - m),
    );
    lado(
      Offset(medio.right, medio.top + m),
      Offset(medio.right, medio.bottom - m),
    );
  }

  void _clavo(Canvas c, Offset o, double r, Color metal) {
    c.drawCircle(
      o.translate(0.6, 0.9),
      r,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: [
            Color.lerp(metal, Colors.white, 0.65)!,
            metal,
            Color.lerp(metal, Colors.black, 0.55)!,
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
  }

  /// Las cantoneras: una escuadra de metal en cada esquina, con su filo y
  /// sus clavos. En la bandeja de hueso, los clavos son de marfil.
  void _cantoneras(Canvas c, Rect fuera, Color metal, Color? hueso) {
    const brazo = canto + 15.0;
    const g = canto + 1.0;
    final clavo = hueso ?? Color.lerp(metal, Colors.white, 0.25)!;
    for (final (esquina, sx, sy) in [
      (fuera.topLeft, 1.0, 1.0),
      (fuera.topRight, -1.0, 1.0),
      (fuera.bottomRight, -1.0, -1.0),
      (fuera.bottomLeft, 1.0, -1.0),
    ]) {
      c.save();
      c.translate(esquina.dx, esquina.dy);
      c.scale(sx, sy);
      // La escuadra, con el pico de dentro recortado en curva.
      final forma = Path()
        ..moveTo(0, 0)
        ..lineTo(brazo, 0)
        ..lineTo(brazo - 4, g)
        ..lineTo(g + 5, g)
        ..quadraticBezierTo(g, g, g, g + 5)
        ..lineTo(g, brazo - 4)
        ..lineTo(0, brazo)
        ..close();
      c.drawPath(
        forma.shift(const Offset(0.8, 1.2)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
      c.drawPath(
        forma,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(metal, Colors.white, 0.45)!,
              metal,
              Color.lerp(metal, Colors.black, 0.45)!,
            ],
          ).createShader(const Rect.fromLTWH(0, 0, brazo, brazo)),
      );
      c.drawPath(
        forma,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.black.withValues(alpha: 0.6),
      );
      // Un filete grabado y tres clavos.
      c.drawPath(
        Path()
          ..moveTo(brazo - 7, 3)
          ..lineTo(3, 3)
          ..lineTo(3, brazo - 7),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.35),
      );
      _clavo(c, const Offset(g / 2, g / 2), 2.6, clavo);
      _clavo(c, const Offset(brazo - 8, g / 2), 2, clavo);
      _clavo(c, const Offset(g / 2, brazo - 8), 2, clavo);
      c.restore();
    }
  }

  void _cenefa(Canvas c, Rect fuera, Rect dentro, Color color) {
    final medio = fuera.deflate(canto / 2);
    final oro = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = color;
    void lado(Offset a, Offset b) {
      final largo = (b - a).distance;
      final d = (b - a) / largo;
      final n = Offset(-d.dy, d.dx);
      final ondas = (largo / 15).round();
      for (final fase in [0.0, pi]) {
        final hilo = Path();
        for (var i = 0; i <= ondas * 8; i++) {
          final t = i / (ondas * 8);
          final p =
              a +
              d * (largo * t) +
              n * (sin(t * ondas * 2 * pi + fase) * canto * 0.26);
          i == 0 ? hilo.moveTo(p.dx, p.dy) : hilo.lineTo(p.dx, p.dy);
        }
        c.drawPath(hilo, oro);
      }
    }

    final m = medio.deflate(canto + 12);
    lado(Offset(m.left, medio.top), Offset(m.right, medio.top));
    lado(Offset(m.left, medio.bottom), Offset(m.right, medio.bottom));
    lado(Offset(medio.left, m.top), Offset(medio.left, m.bottom));
    lado(Offset(medio.right, m.top), Offset(medio.right, m.bottom));
  }

  @override
  bool shouldRepaint(FondoBandejaPainter old) => old.tapete != tapete;
}
