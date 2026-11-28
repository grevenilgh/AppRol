import 'dart:math';

import 'package:flutter/material.dart';

import 'letra3d.dart';
import 'poliedros.dart';

// Los modelos de dado: de qué están hechos y cómo se pintan. Todos se
// pintan con el mismo código; cambia el material (colores, si es de dos
// colores mezclados, si lleva purpurina, si es de metal).

class ModeloDado {
  const ModeloDado({
    required this.id,
    required this.nombre,
    required this.clara,
    required this.oscura,
    required this.numero,
    this.segunda,
    this.purpurina = false,
    this.metal = false,
  });

  final String id;
  final String nombre;

  /// El color a plena luz y el de la sombra.
  final Color clara;
  final Color oscura;

  /// La pintura de los números.
  final Color numero;

  /// Si es de dos colores revueltos (como la resina veteada), el otro.
  final Color? segunda;

  /// Motas brillantes por dentro.
  final bool purpurina;

  /// De metal pulido: brillos más duros y sombras más negras.
  final bool metal;
}

/// Los juegos de dados que se pueden elegir. El primero es el de serie.
const modelosDeDado = [
  ModeloDado(
    id: 'rubi',
    nombre: 'Rubí',
    clara: Color(0xFFE0303F),
    oscura: Color(0xFF4A0610),
    numero: Color(0xFFFFE7A8),
  ),
  ModeloDado(
    id: 'marfil',
    nombre: 'Hueso',
    clara: Color(0xFFFFF6DE),
    oscura: Color(0xFF8E7C58),
    numero: Color(0xFF24160A),
  ),
  ModeloDado(
    id: 'zafiro',
    nombre: 'Zafiro',
    clara: Color(0xFF3F7BE8),
    oscura: Color(0xFF08184A),
    numero: Color(0xFFFFFFFF),
  ),
  ModeloDado(
    id: 'esmeralda',
    nombre: 'Esmeralda',
    clara: Color(0xFF1FA35A),
    oscura: Color(0xFF053A1E),
    numero: Color(0xFFFFF4C8),
  ),
  ModeloDado(
    id: 'amatista',
    nombre: 'Amatista',
    clara: Color(0xFFA35BE0),
    oscura: Color(0xFF2A0B4E),
    numero: Color(0xFFF1F1F6),
    purpurina: true,
  ),
  ModeloDado(
    id: 'obsidiana',
    nombre: 'Obsidiana',
    clara: Color(0xFF4A4A55),
    oscura: Color(0xFF050508),
    numero: Color(0xFFFF4A3D),
  ),
  ModeloDado(
    id: 'oro',
    nombre: 'Oro viejo',
    clara: Color(0xFFFFE08A),
    oscura: Color(0xFF5A3C08),
    numero: Color(0xFF1E1204),
    metal: true,
  ),
  ModeloDado(
    id: 'acero',
    nombre: 'Acero',
    clara: Color(0xFFE6ECF2),
    oscura: Color(0xFF2A3038),
    numero: Color(0xFF0A1A3A),
    metal: true,
  ),
  ModeloDado(
    id: 'galaxia',
    nombre: 'Galaxia',
    clara: Color(0xFF3A55E0),
    oscura: Color(0xFF080A2E),
    segunda: Color(0xFFC03AD0),
    numero: Color(0xFFFFFFFF),
    purpurina: true,
  ),
  ModeloDado(
    id: 'dragon',
    nombre: 'Fuego de dragón',
    clara: Color(0xFFFFA62B),
    oscura: Color(0xFF4A0A04),
    segunda: Color(0xFFD81E1E),
    numero: Color(0xFF1A0A04),
  ),
  ModeloDado(
    id: 'bosque',
    nombre: 'Bosque feérico',
    clara: Color(0xFF3FD0B0),
    oscura: Color(0xFF062A2E),
    segunda: Color(0xFF7BD03A),
    numero: Color(0xFF05221C),
    purpurina: true,
  ),
  ModeloDado(
    id: 'hielo',
    nombre: 'Hielo',
    clara: Color(0xFFE4F6FF),
    oscura: Color(0xFF3A7A9E),
    segunda: Color(0xFF9AD8F2),
    numero: Color(0xFF0A2A4A),
  ),
];

ModeloDado modeloDeDado(String? id) =>
    modelosDeDado.where((m) => m.id == id).firstOrNull ?? modelosDeDado.first;

// La luz viene de arriba a la izquierda, por delante.
final _luz = const V3(-0.45, -0.62, 0.64).unidad;

// A medio camino entre la luz y quien mira: lo que mira ahí, brilla.
final _reflejo = (_luz + V3.frente).unidad;

/// Pinta un dado de [p] girado [giro], centrado en [o] y de radio [r].
void pintarDado3D(
  Canvas c, {
  required Poliedro p,
  required Giro giro,
  required List<String> etiquetas,
  required Offset o,
  required double r,
  required ModeloDado modelo,
  bool apagado = false,
}) {
  final v = [for (final x in p.vertices) giro.girar(x)];
  Offset en(V3 x) => o + Offset(x.x, x.y) * r;

  Color gris(Color color, Color hacia) =>
      apagado ? Color.lerp(color, hacia, 0.72)! : color;
  final oscura = gris(modelo.oscura, const Color(0xFF2C2C2C));
  final numero = modelo.numero.withValues(alpha: apagado ? 0.4 : 1);
  final canto = Color.lerp(oscura, Colors.black, modelo.metal ? 0.1 : 0.4)!;

  for (var i = 0; i < p.lados.length; i++) {
    final cara = p.lados[i];
    final n = giro.girar(cara.normal);
    // Es convexo: lo que mira hacia atrás no se ve y no hay que ordenar.
    if (n.z <= 0) continue;
    final centro = giro.girar(cara.centro);
    final esquinas = [for (final k in cara.vertices) v[k]];
    // Debajo, la cara entera en oscuro: es lo que asoma como canto.
    c.drawPath(
      Path()..addPolygon([for (final x in esquinas) en(x)], true),
      Paint()..color = canto,
    );
    // Encima, la cara un poco encogida y con las esquinas redondeadas: deja
    // ver el canto biselado, como en un dado de verdad.
    final plana = Path()
      ..addPolygon(
        [for (final x in esquinas) en(centro + (x - centro) * 0.9)],
        true,
      );
    // En los veteados, cada cara tira más a un color o a otro según por
    // dónde cae en el dado: la veta va pegada al dado, no a la pantalla.
    var base = modelo.clara;
    final segunda = modelo.segunda;
    if (segunda != null) {
      final veta = sin(cara.centro.x * 3.1 + cara.centro.y * 2.3 + cara.centro.z * 4.7);
      base = Color.lerp(modelo.clara, segunda, (veta * 0.5 + 0.5).clamp(0.0, 1.0))!;
    }
    final clara = gris(base, const Color(0xFF6E6E6E));
    final luz = max(0.0, n.dot(_luz));
    final sube = modelo.metal ? pow(luz, 1.6).toDouble() : luz;
    final tono = Color.lerp(oscura, clara, (0.16 + 0.84 * sube).clamp(0.0, 1.0))!;
    final caja = plana.getBounds();
    final relleno = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(tono, Colors.white, modelo.metal ? 0.3 : 0.16)!,
          tono,
          Color.lerp(tono, Colors.black, modelo.metal ? 0.34 : 0.2)!,
        ],
      ).createShader(caja);
    c.drawPath(plana, relleno);
    c.drawPath(
      plana,
      relleno
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07
        ..strokeJoin = StrokeJoin.round,
    );

    if (!apagado) {
      if (modelo.purpurina) _purpurina(c, plana, cara, i, centro, n, giro, en, r);
      // El brillo: solo en las caras que devuelven la luz. El metal brilla
      // en más caras y con más fuerza.
      final destello = pow(
        max(0.0, n.dot(_reflejo)),
        modelo.metal ? 9 : 26,
      ).toDouble();
      if (destello > 0.02) {
        c.drawPath(
          plana,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.45),
              radius: 0.75,
              colors: [
                Colors.white.withValues(
                  alpha: (modelo.metal ? 0.85 : 0.6) * destello,
                ),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(caja),
        );
      }
    }
    if (n.z < 0.14) continue;
    _numeros(c, p, etiquetas, i, cara, v, centro, n, r, en, numero, canto);
  }
}

/// Motas brillantes dentro de la cara, siempre en el mismo sitio del dado.
void _purpurina(
  Canvas c,
  Path plana,
  Cara cara,
  int i,
  V3 centro,
  V3 n,
  Giro giro,
  Offset Function(V3) en,
  double r,
) {
  final azar = Random(i * 7919 + 13);
  final u = (giro.girar(cara.normal).cross(const V3(0.3, 0.5, 0.8))).unidad;
  final w = n.cross(u);
  c.save();
  c.clipPath(plana);
  for (var k = 0; k < 9; k++) {
    final a = azar.nextDouble() * 2 * pi;
    final d = sqrt(azar.nextDouble()) * 0.5;
    final sitio = centro + u * (cos(a) * d) + w * (sin(a) * d);
    c.drawCircle(
      en(sitio),
      r * (0.012 + azar.nextDouble() * 0.02),
      Paint()
        ..color = Colors.white.withValues(
          alpha: (0.35 + azar.nextDouble() * 0.6) * n.z,
        ),
    );
  }
  c.restore();
}

void _numeros(
  Canvas c,
  Poliedro p,
  List<String> etiquetas,
  int i,
  Cara cara,
  List<V3> v,
  V3 centro,
  V3 n,
  double r,
  Offset Function(V3) en,
  Color color,
  Color sombra,
) {
  final letra = TextStyle(
    fontFamily: 'Cinzel',
    fontWeight: FontWeight.w900,
    color: color,
  );
  // Cada número se pinta dos veces: debajo, un pelo corrido y en oscuro,
  // para que parezca grabado y relleno de pintura.
  void escribir(String texto, V3 sitio, V3 arriba, double alto) {
    escribirEnCara(
      c,
      texto,
      en(sitio) + Offset(r * 0.012, r * 0.02),
      arriba,
      n,
      alto,
      letra.copyWith(color: sombra.withValues(alpha: 0.75)),
    );
    escribirEnCara(c, texto, en(sitio), arriba, n, alto, letra);
    // El 6 y el 9 llevan una raya debajo, para no confundirlos.
    if (texto == '6' || texto == '9') {
      final abajo = -(arriba - n * arriba.dot(n)).unidad;
      final lado = abajo.cross(n);
      final base = sitio + abajo * (alto / r * 0.6);
      c.drawLine(
        en(base - lado * (alto / r * 0.34)),
        en(base + lado * (alto / r * 0.34)),
        Paint()
          ..strokeWidth = max(1.6, alto * 0.13)
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  if (p.porVertice) {
    // El d4 lleva en cada esquina el número de su vértice.
    for (final k in cara.vertices) {
      final hacia = v[k] - centro;
      escribir(etiquetas[k], centro + hacia * 0.48, hacia, r * 0.3);
    }
    return;
  }
  final V3 arriba;
  if (p.caras == 6) {
    arriba = (v[cara.vertices[0]] + v[cara.vertices[1]]) * 0.5 - centro;
  } else if (p.caras == 10) {
    // Hacia la punta del dado.
    arriba = v[cara.vertices.firstWhere((k) => k < 2)] - centro;
  } else {
    arriba = v[cara.vertices.first] - centro;
  }
  final etiqueta = etiquetas[i];
  final corta = etiqueta.length == 1;
  final alto = switch (p.caras) {
    6 => 0.62,
    8 => 0.4,
    10 => corta ? 0.36 : 0.28,
    12 => corta ? 0.36 : 0.3,
    _ => corta ? 0.27 : 0.23,
  };
  // En el d10 el centro de la cara queda hacia la punta: se baja. Y el 6 y
  // el 9 se suben un poco para que quepa la raya.
  var sitio = p.caras == 10 ? centro - arriba.unidad * 0.1 : centro;
  if (etiqueta == '6' || etiqueta == '9') {
    sitio = sitio + arriba.unidad * (alto * 0.08);
  }
  escribir(etiqueta, sitio, arriba, r * alto);
}

/// Un d20 quieto de un modelo, para elegirlo.
class DadoDeMuestra extends StatelessWidget {
  const DadoDeMuestra(this.modelo, {super.key, this.size = 64});

  final ModeloDado modelo;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MuestraPainter(modelo),
  );
}

class _MuestraPainter extends CustomPainter {
  const _MuestraPainter(this.modelo);

  final ModeloDado modelo;

  @override
  void paint(Canvas c, Size s) {
    final p = Poliedro.de(20);
    final o = s.center(Offset.zero);
    final r = s.width * 0.46;
    c.drawCircle(
      o + Offset(r * 0.1, r * 0.16),
      r * 0.86,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.14),
    );
    pintarDado3D(
      c,
      p: p,
      // El 20 arriba, un poco ladeado para que se le vea el volumen.
      giro: Giro.eje(const V3(1, -0.6, 0), 0.32) * p.giroPara(20, pi + 0.3),
      etiquetas: [for (var i = 1; i <= 20; i++) '$i'],
      o: o,
      r: r,
      modelo: modelo,
    );
  }

  @override
  bool shouldRepaint(_MuestraPainter old) => old.modelo != modelo;
}
