import 'package:flutter/material.dart';

import 'adornos.dart';
import 'ajustes.dart';
import 'ajustes_page.dart';
import 'datos/partida.dart';
import 'estilo.dart';
import 'fondo.dart';
import 'iconos.dart';
import 'dados_page.dart';
import 'objetos_page.dart';
import 'update_badge.dart';
import 'updater.dart';

/// Una sección de la app, con su sitio en la barra de abajo.
class Seccion {
  const Seccion(this.icono, this.rotulo, this.dibujo);

  /// El icono de Material, para donde aún no se usa el dibujo.
  final IconData icono;
  final String rotulo;

  /// El dibujo del menú (ver iconos.dart). Los eligió el usuario entre
  /// tres juegos montados: mochila, varita, pergamino, dados y pluma.
  final String dibujo;
}

const secciones = [
  Seccion(Icons.backpack_outlined, 'Objetos', 'delapouite-backpack'),
  Seccion(Icons.auto_fix_high_outlined, 'Conjuros', 'lorc-fairy-wand'),
  Seccion(Icons.assignment_ind_outlined, 'Ficha', 'lorc-scroll-unfurled'),
  Seccion(Icons.casino_outlined, 'Dados', 'delapouite-rolling-dices'),
  Seccion(Icons.menu_book_outlined, 'Notas', 'delapouite-scroll-quill'),
];

/// La pantalla principal: el fondo del tema, la sección elegida y la barra
/// de abajo para cambiar de una a otra.
class Inicio extends StatefulWidget {
  const Inicio({
    super.key,
    required this.estilo,
    required this.ajustes,
    required this.updater,
    required this.partida,
    this.seccion = 0,
  });

  final Estilo estilo;
  final Ajustes ajustes;
  final Updater updater;
  final Partida partida;

  /// La sección con la que se abre.
  final int seccion;

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  late int _actual = widget.seccion.clamp(0, secciones.length - 1);

  void _abrirAjustes() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AjustesPage(
        ajustes: widget.ajustes,
        updater: widget.updater,
        partida: widget.partida,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final e = widget.estilo;
    // El engranaje lleva un puntito rojo cuando hay una versión nueva.
    final engranaje = ListenableBuilder(
      listenable: widget.updater,
      builder: (context, _) => UpdateBadge(
        show: widget.updater.available != null,
        child: IconButton(
          tooltip: 'Ajustes',
          onPressed: _abrirAjustes,
          icon: Icon(Icons.settings_outlined, color: e.suave, size: 25),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: e.base,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: FondoPainter(e))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: IndexedStack(
                index: _actual,
                children: [
                  ObjetosPage(partida: widget.partida, engranaje: engranaje),
                  Proximamente(
                    e,
                    titulo: 'Conjuros',
                    icono: Icons.auto_fix_high_outlined,
                    texto:
                        'Aquí irán los conjuros de cada personaje, sus '
                        'espacios de conjuro y la biblioteca.',
                    engranaje: engranaje,
                  ),
                  Proximamente(
                    e,
                    titulo: 'Ficha',
                    icono: Icons.assignment_ind_outlined,
                    texto:
                        'Aquí irá la ficha del personaje: características, '
                        'combate, rasgos y competencias.',
                    engranaje: engranaje,
                  ),
                  DadosPage(
                    engranaje: engranaje,
                    activa: _actual == 3,
                    ajustes: widget.ajustes,
                  ),
                  Proximamente(
                    e,
                    titulo: 'Notas',
                    icono: Icons.menu_book_outlined,
                    texto: 'Aquí irán las notas de cada personaje y del grupo.',
                    engranaje: engranaje,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Barra(
        e,
        _actual,
        (i) => setState(() => _actual = i),
      ),
    );
  }
}

/// Una sección que todavía no está hecha.
class Proximamente extends StatelessWidget {
  const Proximamente(
    this.e, {
    super.key,
    required this.titulo,
    required this.icono,
    required this.texto,
    required this.engranaje,
  });

  final Estilo e;
  final String titulo;
  final IconData icono;
  final String texto;
  final Widget engranaje;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(titulo, style: e.titulo(25))),
          engranaje,
        ],
      ),
      const SizedBox(height: 6),
      Divisor(e),
      const SizedBox(height: 24),
      Marco(
        e,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
        child: Column(
          children: [
            Emblema(e, icono, size: 64),
            const SizedBox(height: 14),
            Text('Próximamente', style: e.titulo(18)),
            const SizedBox(height: 8),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: e.texto(16, c: e.suave),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Barra extends StatelessWidget {
  const _Barra(this.e, this.actual, this.alTocar);

  final Estilo e;
  final int actual;
  final ValueChanged<int> alTocar;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: BarraPainter(e),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        child: Row(
          children: [
            for (var i = 0; i < secciones.length; i++)
              Expanded(child: _sitio(i)),
          ],
        ),
      ),
    ),
  );

  Widget _sitio(int i) {
    final on = i == actual;
    final color = on ? e.barraAcento : e.barraTinta;
    return Semantics(
      button: true,
      selected: on,
      label: secciones[i].rotulo,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => alTocar(i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconoRol(
              secciones[i].dibujo,
              size: on ? 32 : 28,
              color: color,
              brillo: on,
            ),
            const SizedBox(height: 3),
            ExcludeSemantics(
              child: Text(
                secciones[i].rotulo,
                maxLines: 1,
                style: e.titulo(
                  10.5,
                  c: color,
                  w: on ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 3),
            CustomPaint(
              size: const Size(26, 6),
              painter: on ? _MarcaPainter(color) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _MarcaPainter extends CustomPainter {
  const _MarcaPainter(this.color);

  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final p = Paint()
      ..strokeWidth = 1
      ..color = color;
    c.drawLine(Offset(0, o.dy), Offset(o.dx - 6, o.dy), p);
    c.drawLine(Offset(o.dx + 6, o.dy), Offset(s.width, o.dy), p);
    c.drawPath(rombo(o, 3), p);
  }

  @override
  bool shouldRepaint(_MarcaPainter old) => old.color != color;
}
