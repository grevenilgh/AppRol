import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'adornos.dart';
import 'estilo.dart';
import 'ficha_adornos.dart';
import 'iconos.dart';

// El retrato del personaje, el corazón vivo de los puntos de golpe y los
// destellos de cuando se lanza un conjuro.

/// Deja una foto de la galería en un tamaño que quepa en la partida: 320
/// puntos de ancho como mucho, en PNG. Lanza si no es una imagen.
Future<Uint8List> reducirFoto(Uint8List original) async {
  final codec = await ui.instantiateImageCodec(original, targetWidth: 320);
  final imagen = (await codec.getNextFrame()).image;
  final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
  imagen.dispose();
  return datos!.buffer.asUint8List();
}

List<Color> _aro(Estilo e) => e.fondo == Fondo.cuero
    ? const [oro1, oro2, Color(0xFF8A6A22), oro1]
    : [
        Color.lerp(e.borde, Colors.white, 0.4)!,
        e.borde,
        Color.lerp(e.borde, Colors.black, 0.4)!,
        Color.lerp(e.borde, Colors.white, 0.4)!,
      ];

/// El marco del retrato. Sin foto, una silueta encapuchada.
class Retrato extends StatelessWidget {
  const Retrato(this.e, {super.key, this.size = 84, this.foto});

  final Estilo e;
  final double size;
  final Uint8List? foto;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.07),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: SweepGradient(colors: _aro(e)),
      boxShadow: [
        BoxShadow(color: e.sombra, blurRadius: 6, offset: const Offset(0, 3)),
      ],
    ),
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black.withValues(alpha: 0.5)),
        gradient: const RadialGradient(
          center: Alignment(0, -0.3),
          colors: [Color(0xFF6B5A48), Color(0xFF2A1F17)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: foto != null
          ? Image.memory(
              foto!,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox(),
            )
          : Align(
              alignment: const Alignment(0, 1.6),
              child: IconoRol(
                'lorc-cowled',
                size: size * 0.82,
                color: const Color(0xFFD9C7A3),
              ),
            ),
    ),
  );
}

/// Los rayos del destello de un conjuro recién lanzado. [t] va de 0 a 1.
class DestelloPainter extends CustomPainter {
  const DestelloPainter(this.color, this.t);

  final Color color;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    if (t <= 0 || t >= 1) return;
    final o = s.center(Offset.zero);
    final fuerza = sin(t * pi);
    final radio = s.width * (0.6 + 0.5 * t);
    c.drawCircle(
      o,
      radio,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.8 * fuerza),
            color.withValues(alpha: 0.28 * fuerza),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: o, radius: radio)),
    );
    final rayo = Paint()
      ..color = Color.lerp(
        color,
        Colors.white,
        0.5,
      )!.withValues(alpha: 0.9 * fuerza)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6 + t * 0.5;
      final d = Offset(cos(a), sin(a));
      c.drawLine(
        o + d * (s.width * (0.56 + 0.2 * t)),
        o + d * (s.width * ((i.isEven ? 0.76 : 0.66) + 0.3 * t)),
        rayo,
      );
    }
  }

  @override
  bool shouldRepaint(DestelloPainter old) => old.t != t || old.color != color;
}

/// Las chispas de un espacio de conjuro recién gastado. [t] va de 0 a 1.
class ChispasPainter extends CustomPainter {
  const ChispasPainter(this.color, this.t);

  final Color color;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    if (t <= 0 || t >= 1) return;
    final o = s.center(Offset.zero);
    final rnd = Random(4);
    for (var i = 0; i < 10; i++) {
      final a = rnd.nextDouble() * 2 * pi;
      final d = s.width * (0.15 + (0.5 + rnd.nextDouble() * 0.5) * t);
      final tam = (1.6 + rnd.nextDouble() * 2) * (1 - t * 0.6);
      final claro = rnd.nextDouble() * 0.6;
      c.drawPath(
        rombo(o + Offset(cos(a), sin(a)) * d, tam),
        Paint()
          ..color = Color.lerp(
            color,
            Colors.white,
            claro,
          )!.withValues(alpha: 1 - t),
      );
    }
  }

  @override
  bool shouldRepaint(ChispasPainter old) => old.t != t || old.color != color;
}

/// El corazón de los puntos de golpe, vivo: se vacía con la vida que
/// queda, tiembla y se enciende en rojo con el daño, late en verde con la
/// cura, y la cifra del golpe sube flotando.
class CorazonVivo extends StatefulWidget {
  const CorazonVivo(
    this.e, {
    super.key,
    required this.size,
    required this.texto,
    required this.valor,
    required this.nivel,
  });

  final Estilo e;
  final double size;

  /// Lo que se lee dentro, tal cual está escrito en la ficha.
  final String texto;

  /// El número de ese texto, para saber si ha subido o bajado; null si
  /// aún no hay puntos apuntados.
  final int? valor;

  /// Cuánta vida queda, de 0 a 1.
  final double nivel;

  @override
  State<CorazonVivo> createState() => _CorazonVivoState();
}

class _CorazonVivoState extends State<CorazonVivo>
    with SingleTickerProviderStateMixin {
  late final _reloj = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  int _cambio = 0;
  int _antes = 0;

  @override
  void didUpdateWidget(CorazonVivo old) {
    super.didUpdateWidget(old);
    final a = old.valor, b = widget.valor;
    if (a != null && b != null && a != b) {
      _antes = a;
      _cambio = b - a;
      _reloj.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final size = widget.size;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.nivel),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      builder: (context, nivel, _) => AnimatedBuilder(
        animation: _reloj,
        builder: (context, _) {
          final t = _reloj.value;
          final vivo = _reloj.isAnimating;
          final dano = _cambio < 0;
          final color = dano
              ? const Color(0xFFE23B32)
              : const Color(0xFF5FC46A);
          // El número cuenta de uno a otro en vez de cambiar de golpe.
          final texto = vivo && widget.texto == '${widget.valor}'
              ? '${(_antes + _cambio * Curves.easeOut.transform(t)).round()}'
              : widget.texto;
          return SizedBox.square(
            dimension: size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (vivo)
                  Container(
                    width: size * 0.9,
                    height: size * 0.9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.8 * (1 - t)),
                          blurRadius: 24,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                  ),
                Transform.translate(
                  offset: Offset(
                    vivo && dano ? sin(t * pi * 8) * 5 * (1 - t) : 0,
                    0,
                  ),
                  child: Transform.scale(
                    scale: vivo && !dano ? 1 + 0.12 * sin(t * pi) : 1,
                    child: Corazon(
                      e,
                      size: size,
                      nivel: nivel,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          texto,
                          maxLines: 1,
                          style: e
                              .titulo(27, c: Colors.white)
                              .copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Color(0xDD000000),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (vivo)
                  Positioned(
                    top: -8 - 22 * t,
                    right: -6,
                    child: Opacity(
                      opacity: (1 - t * t).clamp(0, 1),
                      child: Text(
                        _cambio > 0 ? '+$_cambio' : '−${-_cambio}',
                        style: e
                            .titulo(22, c: color, w: FontWeight.w900)
                            .copyWith(
                              shadows: const [
                                Shadow(color: Color(0xCC000000), blurRadius: 4),
                              ],
                            ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
