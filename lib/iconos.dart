import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';

import 'iconos_datos.dart';

// Los iconos de rol de la app (mochila, libro de conjuros, yelmo, d20,
// pluma…). Son dibujos de game-icons.net, licencia CC BY 3.0, convertidos a
// trazados por tool/generar-iconos.js. Se pintan del color que se pida.

final _trazados = <String, Path>{};

Path _trazado(String nombre) => _trazados.putIfAbsent(
  nombre,
  () => parseSvgPathData(trazadosDeIconos[nombre] ?? ''),
);

/// El trazado de un icono (lienzo de 512 × 512), para pintarlo a mano.
Path trazadoDeIcono(String nombre) => _trazado(nombre);

/// Un icono de rol por su nombre (el del fichero de `assets/iconos`).
class IconoRol extends StatelessWidget {
  const IconoRol(
    this.nombre, {
    super.key,
    required this.color,
    this.size = 24,
    this.brillo = false,
  });

  final String nombre;
  final Color color;
  final double size;

  /// Con un halo alrededor, para el que está elegido.
  final bool brillo;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _IconoPainter(nombre, color, brillo),
  );
}

class _IconoPainter extends CustomPainter {
  const _IconoPainter(this.nombre, this.color, this.brillo);

  final String nombre;
  final Color color;
  final bool brillo;

  @override
  void paint(Canvas c, Size s) {
    final p = _trazado(nombre);
    c.save();
    c.scale(s.width / 512);
    if (brillo) {
      c.drawPath(
        p,
        Paint()
          ..color = color.withValues(alpha: 0.7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
      );
    }
    c.drawPath(p, Paint()..color = color);
    c.restore();
  }

  @override
  bool shouldRepaint(_IconoPainter old) =>
      old.nombre != nombre || old.color != color || old.brillo != brillo;
}

/// El dibujo de rol de cada tipo de objeto ('' = sin clasificar).
const dibujoDeTipo = {
  'arma': 'lorc-broadsword',
  'armadura': 'lorc-breastplate',
  'escudo': 'lorc-checked-shield',
  'municion': 'delapouite-quiver',
  'consumible': 'lorc-round-bottom-flask',
  'magico': 'lorc-crystal-ball',
  'tesoro': 'lorc-gems',
  'herramienta': 'delapouite-lockpicks',
  'ropa': 'lorc-robe',
  'montura': 'lorc-horse-head',
  '': 'lorc-knapsack',
};

/// El dibujo de rol de cada escuela de magia ('' = sin escuela).
const dibujoDeEscuela = {
  'abjuracion': 'lorc-magic-shield',
  'adivinacion': 'lorc-third-eye',
  'conjuracion': 'lorc-magic-portal',
  'encantamiento': 'lorc-charm',
  'evocacion': 'lorc-fireball',
  'ilusion': 'lorc-drama-masks',
  'nigromancia': 'lorc-skull-crossed-bones',
  'transmutacion': 'lorc-cycle',
  '': 'lorc-magic-swirl',
};

/// El emblema de cada clase. La clave es un trozo de su nombre, sin
/// acentos, que valga para «Bardo», «Clériga», «Pícaro 3 / Guerrero 2»…
const _dibujosDeClase = {
  'bard': 'lorc-lyre',
  'guerrer': 'lorc-crossed-swords',
  'mag': 'lorc-wizard-staff',
  'picar': 'lorc-daggers',
  'cleri': 'lorc-holy-symbol',
  'paladin': 'lorc-winged-sword',
  'barbar': 'lorc-battle-axe',
  'explorador': 'lorc-high-shot',
  'druida': 'lorc-sprout',
  'monje': 'lorc-meditation',
  'hechicer': 'lorc-fire-silhouette',
  'bruj': 'lorc-evil-book',
};

/// El emblema de la clase que diga [claseYNivel] («Bardo Lvl. 7»), o null
/// si no se reconoce. Con varias clases, la que se escribió primero.
String? dibujoDeClase(String claseYNivel) {
  final t = claseYNivel
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  String? mejor;
  var sitio = 1 << 30;
  for (final c in _dibujosDeClase.entries) {
    final i = t.indexOf(RegExp(r'\b' + c.key));
    if (i >= 0 && i < sitio) {
      sitio = i;
      mejor = c.value;
    }
  }
  return mejor;
}
