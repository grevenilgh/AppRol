import 'package:flutter/material.dart';

import 'adornos.dart';
import 'ajustes.dart';
import 'ajustes_page.dart';
import 'datos/partida.dart';
import 'estilo.dart';
import 'fondo.dart';
import 'iconos.dart';
import 'conjuros_page.dart';
import 'dados/tirada.dart';
import 'dados_page.dart';
import 'ficha_page.dart';
import 'notas_page.dart';
import 'objetos_page.dart';
import 'update_badge.dart';
import 'cabecera.dart';
import 'compendio_page.dart';
import 'datos/compendio.dart';
import 'datos/copia_drive.dart';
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
  Seccion(Icons.menu_book_outlined, 'Notas', 'delapouite-scroll-quill'),
  Seccion(Icons.menu_book_outlined, 'Libro', 'lorc-evil-book'),
  Seccion(Icons.casino_outlined, 'Dados', 'delapouite-rolling-dices'),
];

/// La pantalla principal: el fondo del tema, la sección elegida y la barra
/// de abajo para cambiar de una a otra.
class Inicio extends StatefulWidget {
  const Inicio({
    super.key,
    required this.estilo,
    required this.ajustes,
    required this.updater,
    this.copia,
    required this.partida,
    this.compendio,
    this.seccion = 0,
  });

  final Estilo estilo;
  final Ajustes ajustes;
  final Updater updater;

  /// La copia en Google Drive; null en el navegador y en los tests.
  final CopiaDrive? copia;
  final Partida partida;

  /// El compendio (SRD 5.1); vacío en los tests.
  final Compendio? compendio;

  /// La sección con la que se abre.
  final int seccion;

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  late int _actual = widget.seccion.clamp(0, secciones.length - 1);

  /// Sube cuando Conjuros pide «Buscar en el Libro»: el Libro se abre en su
  /// pestaña de conjuros.
  final _libroConjuros = ValueNotifier<int>(0);

  /// La tirada que pide la ficha, para que Dados la lance.
  final _pedido = ValueNotifier<Formula?>(null);

  @override
  void dispose() {
    _pedido.dispose();
    _libroConjuros.dispose();
    super.dispose();
  }

  /// Salta a Dados con una tirada puesta y rodando (la piden la ficha y
  /// las armas).
  void _tirar(Formula formula) {
    setState(() => _actual = 5);
    _pedido.value = formula;
  }

  void _abrirAjustes() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AjustesPage(
        ajustes: widget.ajustes,
        updater: widget.updater,
        partida: widget.partida,
        copia: widget.copia,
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
              child: EscondeAlBajar(
                seccion: _actual,
                child: IndexedStack(
                  index: _actual,
                  children: [
                    ObjetosPage(
                      partida: widget.partida,
                      engranaje: engranaje,
                      alTirar: _tirar,
                    ),
                    ConjurosPage(
                      partida: widget.partida,
                      engranaje: engranaje,
                      alBuscarEnElLibro: () {
                        _libroConjuros.value++;
                        setState(() => _actual = 4);
                      },
                    ),
                    FichaPage(
                      partida: widget.partida,
                      engranaje: engranaje,
                      // Se salta a Dados con la tirada puesta y rodando.
                      alTirar: _tirar,
                    ),
                    NotasPage(partida: widget.partida, engranaje: engranaje),
                    CompendioPage(
                      partida: widget.partida,
                      compendio: widget.compendio ?? Compendio.vacio,
                      engranaje: engranaje,
                      alTirar: _tirar,
                      abrirConjuros: _libroConjuros,
                    ),
                    DadosPage(
                      engranaje: engranaje,
                      activa: _actual == 5,
                      ajustes: widget.ajustes,
                      pedido: _pedido,
                    ),
                  ],
                ),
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
              child: FittedBox(
                fit: BoxFit.scaleDown,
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
