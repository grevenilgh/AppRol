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
