import 'package:flutter/material.dart';

import 'adornos.dart';
import 'cabecera.dart';
import 'conjuro_form.dart';
import 'datos/compendio.dart' show Perfil;
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'datos/reglas.dart';
import 'estilo.dart';
import 'ficha_cabecera.dart' show ChispasPainter, DestelloPainter;
import 'iconos.dart';
import 'piezas.dart';

/// El icono de cada escuela de magia.
IconData iconoEscuela(String escuela) => switch (escuela) {
  'abjuracion' => Icons.shield_outlined,
  'adivinacion' => Icons.visibility_outlined,
  'conjuracion' => Icons.blur_circular,
  'encantamiento' => Icons.favorite_border,
  'evocacion' => Icons.local_fire_department_outlined,
  'ilusion' => Icons.theater_comedy_outlined,
  'nigromancia' => Icons.nights_stay_outlined,
  'transmutacion' => Icons.autorenew,
  _ => Icons.auto_awesome,
};

/// Un espacio de conjuro: un rombo lleno (libre) o hueco (gastado).
class Rombo extends StatelessWidget {
  const Rombo({super.key, required this.lleno, this.size = 22});

  final bool lleno;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _RomboPainter(Tema.of(context), lleno),
  );
}

class _RomboPainter extends CustomPainter {
  const _RomboPainter(this.tema, this.lleno);

  final Estilo tema;

  /// Sus colores sin teñir: el tinte se pone al final, una sola vez.
  Estilo get e => tema.origen ?? tema;
  final bool lleno;

  @override
  void paint(Canvas c, Size s) =>
      conTinte(c, s, tema, () => _pintarSinTinte(c, s));

  void _pintarSinTinte(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.width / 2 - 2;
    final forma = rombo(o, r);
    if (lleno) {
      c.drawPath(
        forma.shift(const Offset(0, 1.5)),
        Paint()
          ..color = e.sombra
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      c.drawPath(
        forma,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 0.95,
            colors: [
              Color.lerp(e.acento, Colors.white, 0.45)!,
              e.acento,
              Color.lerp(e.acento, Colors.black, 0.35)!,
            ],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
      // El brillo de la gema.
      c.drawPath(
        rombo(o.translate(-r * 0.2, -r * 0.25), r * 0.28),
        Paint()..color = Colors.white.withValues(alpha: 0.45),
      );
    }
    c.drawPath(
      forma,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = lleno ? e.borde : e.suave.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_RomboPainter old) =>
      old.tema != tema || old.lleno != lleno;
}

/// La sección Conjuros: los espacios de conjuro arriba y sus conjuros
/// debajo, por nivel.
class ConjurosPage extends StatefulWidget {
  const ConjurosPage({
    super.key,
    required this.partida,
    required this.engranaje,
    this.alBuscarEnElLibro,
  });

  final Partida partida;
  final Widget engranaje;

  /// Salta al Libro, a la pestaña de conjuros (para buscar uno y dárselo).
  final VoidCallback? alBuscarEnElLibro;

  @override
  State<ConjurosPage> createState() => _ConjurosPageState();
}

class _ConjurosPageState extends State<ConjurosPage>
    with SingleTickerProviderStateMixin {
  /// El destello de un conjuro recién lanzado y las chispas del espacio
  /// que se acaba de gastar.
  late final _efecto = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  String? _lanzado;
  String? _gastada;
  int _sitioGastado = -1;

  /// Arranca el efecto: [ranura] es la que acaba de perder un espacio.
  void _chispas(Ranura? ranura, {String? conjuro}) {
    setState(() {
      _lanzado = conjuro;
      _gastada = ranura?.id;
      _sitioGastado = ranura?.libres ?? -1;
    });
    _efecto.forward(from: 0);
  }

  bool _soloPreparados = false;
  bool _buscando = false;
  final _busca = TextEditingController();
  String? _abierto;

  Partida get partida => widget.partida;

  @override
  void dispose() {
    _efecto.dispose();
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partida,
    builder: (context, _) {
      final e = Tema.of(context);
      final p = partida.actual;
      if (p == null) {
        return SinPersonajes(
          titulo: 'Conjuros',
          icono: Icons.auto_fix_high_outlined,
          partida: partida,
          engranaje: widget.engranaje,
        );
      }
      final q = paraBuscar(_busca.text);
      final suyos = partida.conjurosDe(p.nombre);
      final vistos = suyos
          .where(
            (c) =>
                q.isEmpty ||
                paraBuscar(
                  [
                    c.nombre,
                    c.nombreEN,
                    c.descripcion,
                    c.etiquetas,
                    escuelas[c.escuela] ?? c.escuela,
                  ].join(' '),
                ).contains(q),
          )
          .toList();
      final preparados = vistos.where((c) => c.preparado).length;
      // Bardos, brujos, hechiceros… no preparan: la pestaña sobra. Sale si
      // su clase prepara, si no se sabe su clase o si ya tiene alguno.
      final clases = Perfil(partida, p.nombre).clases;
      final prepara =
          preparados > 0 ||
          clases.isEmpty ||
          clases.any(
            (c) => const ['Clérigo', 'Druida', 'Mago', 'Paladín'].contains(c),
          );
      final lista = _soloPreparados && prepara
          ? vistos.where((c) => c.preparado).toList()
          : vistos;
      return Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CabeceraPersonaje(
                partida: partida,
                personaje: p,
                acciones: [
                  IconButton(
                    tooltip: 'Buscar',
                    onPressed: () => setState(() {
                      _buscando = !_buscando;
                      if (!_buscando) _busca.clear();
                    }),
                    icon: Icon(
                      _buscando ? Icons.search_off : Icons.search,
                      color: _buscando ? e.acento : e.suave,
                      size: 26,
                    ),
                  ),
                  widget.engranaje,
                ],
              ),
              const SizedBox(height: 10),
              if (_buscando) ...[
                Campo(
                  '',
                  _busca,
                  pista: 'Buscar en sus conjuros…',
                  foco: true,
                  alCambiar: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
              ],
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    ..._magia(e, p),
                    _espacios(e, p),
                    const SizedBox(height: 10),
                    if (prepara) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Pestana(
                              'Todos · ${vistos.length}',
                              on: !_soloPreparados,
                              alTocar: () =>
                                  setState(() => _soloPreparados = false),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Pestana(
                              'Preparados · $preparados',
                              on: _soloPreparados,
                              alTocar: () =>
                                  setState(() => _soloPreparados = true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    ..._conjuros(e, p, lista, suyos.isEmpty),
                  ],
                ),
              ),
            ],
          ),
          BotonAnadir('Añadir conjuro', alTocar: () => _anadir(p)),
        ],
      );
    },
  );

  /// La magia de su ficha, arriba: las cuatro casillas de la hoja oficial
  /// (clase lanzadora, aptitud, CD y ataque, estos dos calculados si no se
  /// han escrito) y lo demás que haya apuntado en «Conjuros». Tocar una la
  /// cambia. Vivía también en Combate; el usuario la quiso solo aquí.
  List<Widget> _magia(Estilo e, Personaje p) {
    const fijos = [
      ('Clase lanzadora', 'Clase'),
      ('Aptitud mágica', 'Aptitud'),
      ('CD de salvación de conjuros', 'CD'),
      ('Bonificador de ataque de conjuro', 'Ataque'),
    ];
    final datos = partida
        .fichaDe(p.nombre)
        .where((f) => f.bloque == 'Conjuros')
        .toList();
    // Quien no lanza conjuros no necesita las casillas vacías.
    if (datos.every((f) => f.valor.isEmpty) &&
        partida.conjurosDe(p.nombre).isEmpty &&
        partida.ranurasDe(p.nombre).isEmpty) {
      return const [];
    }
    final reglas = Reglas(partida, p.nombre);
    String escrito(String campo) =>
        partida.lineaFicha(p.nombre, campo, bloque: 'Conjuros')?.valor ?? '';
    String visto(String campo) {
      final w = escrito(campo);
      if (w.isNotEmpty) return w;
      final cuenta = reglas.cuentaDe(campo);
      if (cuenta == null) return '';
      return campo.startsWith('CD') ? '$cuenta' : conSigno(cuenta);
    }

    final otros = datos
        .where((f) => f.valor.isNotEmpty && !fijos.any((x) => x.$1 == f.campo))
        .toList();
    Widget chapa(String campo, String rotulo, String valor) => Semantics(
      button: true,
      label: '$campo: ${valor.isEmpty ? 'sin apuntar' : valor}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _editarMagia(p, campo, escrito(campo)),
        child: Placa(
          e,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$rotulo  ',
                    style: e.titulo(11, c: e.suave),
                  ),
                  if (valor.isEmpty)
                    TextSpan(text: '—', style: e.titulo(14))
                  else
                    ..._valorConExtras(e, campo, valor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (campo, rotulo) in fijos)
            chapa(campo, rotulo, visto(campo)),
          for (final f in otros) chapa(f.campo, f.campo, f.valor),
        ],
      ),
      const SizedBox(height: 10),
    ];
  }

  /// Cambiar una casilla de magia de su ficha. En blanco, la CD y el
  /// ataque vuelven a salir calculados.
  Future<void> _editarMagia(Personaje p, String campo, String antes) async {
    final c = TextEditingController(text: antes);
    final cuenta = Reglas(partida, p.nombre).cuentaDe(campo);
    await hoja<void>(
      context,
      titulo: campo,
      builder: (context) {
        final e = Tema.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Campo(campo, c, foco: true),
            if (cuenta != null) ...[
              const SizedBox(height: 6),
              Text(
                'Déjalo en blanco y sale la cuenta '
                '(${campo.startsWith('CD') ? '$cuenta' : conSigno(cuenta)}). '
                'Lo que añadas detrás («+1 laúd») se enseña aparte.',
                style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 12),
            Boton(
              'Guardar',
              on: true,
              alTocar: () {
                partida.ponerDato(p.nombre, 'Conjuros', campo, c.text.trim());
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
    c.dispose();
  }

  /// La CD y el ataque como «15 (+1 laúd)»: la suma grande y el extra
  /// aparte. Lo demás, tal cual.
  List<TextSpan> _valorConExtras(Estilo e, String campo, String valor) {
    final n = campo.startsWith('CD') || campo.startsWith('Bonificador')
        ? numeroConExtras(valor.replaceFirst(RegExp(r'^\s*\+'), ''))
        : null;
    if (n == null || n.extra.isEmpty) {
      return [TextSpan(text: valor, style: e.titulo(14))];
    }
    final signo = campo.startsWith('Bonificador') ? '+' : '';
    return [
      TextSpan(text: '$signo${n.total}', style: e.titulo(14)),
      TextSpan(
        text: '  (${n.extra})',
        style: e.texto(13, c: e.suave, fs: FontStyle.italic),
      ),
    ];
  }

  // --- Espacios de conjuro --------------------------------------------------

  Widget _espacios(Estilo e, Personaje p) {
    final ranuras = partida.ranurasDe(p.nombre);
    return Marco(
      e,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Espacios de conjuro', style: e.titulo(14.5)),
              ),
              Semantics(
                button: true,
                label: 'Cambiar los espacios',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _configurar(p),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.tune, size: 21, color: e.suave),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (ranuras.isEmpty)
            Text(
              'Sin espacios apuntados. Toca los mandos de arriba para decir '
              'cuántos tiene de cada nivel.',
              style: e.texto(15.5, c: e.suave, fs: FontStyle.italic),
            )
          else ...[
            for (final r in ranuras) _filaDeEspacios(e, r),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Boton(
                'Descanso largo',
                icono: Icons.nights_stay_outlined,
                alTocar: ranuras.any((r) => r.usadas > 0)
                    ? () {
                        partida.descansoLargo(p.nombre);
                        aviso(context, 'Recupera todos los espacios.');
                      }
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Los espacios de un nivel: los libres llenos y los gastados huecos.
  /// Tocar uno libre lo gasta; tocar uno gastado lo recupera.
  Widget _filaDeEspacios(Estilo e, Ranura r) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 62,
          child: Text('Nivel ${r.nivel}', style: e.titulo(12.5, c: e.suave)),
        ),
        Expanded(
          child: Wrap(
            children: [
              for (var i = 0; i < r.total; i++)
                Semantics(
                  button: true,
                  label: i < r.libres
                      ? 'Gastar un espacio de nivel ${r.nivel}'
                      : 'Recuperar un espacio de nivel ${r.nivel}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final gasta = i < r.libres;
                      partida.gastarRanura(r, gasta ? 1 : -1);
                      if (gasta) _chispas(r);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 3,
                      ),
                      child: r.id == _gastada && i == _sitioGastado
                          ? AnimatedBuilder(
                              animation: _efecto,
                              builder: (context, rombo) => CustomPaint(
                                foregroundPainter: ChispasPainter(
                                  e.acento,
                                  _efecto.value,
                                ),
                                child: rombo,
                              ),
                              child: Rombo(lleno: i < r.libres, size: 24),
                            )
                          : Rombo(lleno: i < r.libres, size: 24),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Text('${r.libres}/${r.total}', style: e.titulo(14)),
      ],
    ),
  );

  Future<void> _configurar(Personaje p) => hoja<void>(
    context,
    titulo: 'Espacios de ${p.nombre}',
    builder: (context) => ListenableBuilder(
      listenable: partida,
      builder: (context, _) {
        final e = Tema.of(context);
        final ahora = {
          for (final r in partida.ranurasDe(p.nombre)) r.nivel: r.total,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cuántos espacios tiene de cada nivel (lo dice la tabla de su '
              'clase). Los niveles a cero no salen.',
              style: e.texto(15.5, c: e.suave),
            ),
            const SizedBox(height: 10),
            for (var nivel = 1; nivel <= 9; nivel++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(child: Text('Nivel $nivel', style: e.titulo(14))),
                    Contador(
                      ahora[nivel] ?? 0,
                      (n) => partida.ponerRanuras(p.nombre, nivel, n),
                      min: 0,
                      max: 9,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Boton(
              'Hecho',
              on: true,
              alTocar: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    ),
  );

  // --- La lista -------------------------------------------------------------

  List<Widget> _conjuros(
    Estilo e,
    Personaje p,
    List<Conjuro> lista,
    bool ninguno,
  ) {
    if (lista.isEmpty && ninguno) {
      return [
        Vacio(
          dibujo: 'lorc-fairy-wand',
          titulo: 'Aún no tiene conjuros',
          texto:
              'Se buscan en el Libro (los oficiales) o se apuntan a mano '
              'los que no estén.',
          boton: 'Añadir conjuro',
          alTocar: () => _anadir(p),
        ),
      ];
    }
    if (lista.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Text(
            ninguno
                ? 'No tiene conjuros apuntados. Con el botón de abajo se '
                      'busca uno en el Libro o se apunta a mano.'
                : _soloPreparados
                ? 'No tiene ninguno preparado.'
                : 'Ninguno con ese texto.',
            textAlign: TextAlign.center,
            style: e.texto(16.5, c: e.suave, fs: FontStyle.italic),
          ),
        ),
      ];
    }
    final libres = {for (final r in partida.ranurasDe(p.nombre)) r.nivel: r};
    return [
      for (var nivel = 0; nivel <= 9; nivel++)
        if (lista.any((c) => c.nivel == nivel)) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 7),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${nombreNivel(nivel)} · '
                    '${lista.where((c) => c.nivel == nivel).length}',
                    style: e.titulo(12.5, c: e.suave),
                  ),
                ),
                if (libres[nivel] != null)
                  Text(
                    '${libres[nivel]!.libres} de ${libres[nivel]!.total} '
                    'espacios',
                    style: e.texto(14, c: e.suave, fs: FontStyle.italic),
                  ),
              ],
            ),
          ),
          for (final c
              in lista.where((c) => c.nivel == nivel).toList()..sort(
                (a, b) => paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre)),
              ))
            TarjetaConjuro(
              c,
              abierto: _abierto == c.id,
              personalizado: partida.esPersonalizado(c),
              destello: _lanzado == c.id ? _efecto : null,
              alTocar: () =>
                  setState(() => _abierto = _abierto == c.id ? null : c.id),
              esquina: c.preparado
                  ? Icon(Icons.bookmark, size: 20, color: e.acento)
                  : Icon(
                      Icons.bookmark_border,
                      size: 20,
                      color: e.suave.withValues(alpha: 0.6),
                    ),
              botones: [
                if (c.nivel > 0)
                  Boton(
                    'Lanzar',
                    icono: Icons.auto_fix_high,
                    on: true,
                    alTocar: () => _lanzar(c),
                  ),
                Boton(
                  c.preparado ? 'Quitar preparado' : 'Preparar',
                  icono: c.preparado ? Icons.bookmark : Icons.bookmark_border,
                  alTocar: () {
                    c.preparado = !c.preparado;
                    partida.conjuroCambiado();
                  },
                ),
                Boton(
                  'Editar',
                  icono: Icons.edit_outlined,
                  alTocar: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ConjuroForm(partida: partida, conjuro: c),
                    ),
                  ),
                ),
                Boton(
                  '',
                  icono: Icons.delete_outline,
                  alTocar: () => _borrar(c),
                ),
              ],
            ),
        ],
    ];
  }

  // --- Acciones -------------------------------------------------------------

  Future<void> _lanzar(Conjuro c) async {
    // Un ritual se puede lanzar despacio sin gastar espacio: se pregunta.
    if (c.ritual) {
      final comoRitual = await hoja<bool>(
        context,
        titulo: 'Lanzar «${c.nombre}»',
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Boton(
              'Gastando un espacio',
              icono: Icons.auto_fix_high,
              on: true,
              alTocar: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: 8),
            Boton(
              'Como ritual (no gasta)',
              icono: Icons.hourglass_bottom,
              alTocar: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      );
      if (comoRitual == null || !mounted) return;
      if (comoRitual) {
        return aviso(context, '${c.nombre}: como ritual, sin gastar espacio.');
      }
    }
    final nivel = partida.lanzar(c);
    if (!mounted) return;
    if (nivel != null) {
      _chispas(
        partida
            .ranurasDe(c.personaje)
            .where((r) => r.nivel == nivel)
            .firstOrNull,
        conjuro: c.id,
      );
    }
    aviso(
      context,
      nivel == null
          ? 'No le queda ningún espacio de nivel ${c.nivel} o más.'
          : nivel == c.nivel
          ? '${c.nombre}: gasta un espacio de nivel $nivel.'
          : '${c.nombre}: no quedaban de nivel ${c.nivel}; gasta uno de '
                'nivel $nivel.',
    );
  }

  Future<void> _borrar(Conjuro c) async {
    if (await confirmar(
      context,
      partida.esPersonalizado(c)
          ? 'Se quita «${c.nombre}» de sus conjuros. Es personalizado (no '
                'está en el Libro): para recuperarlo habría que apuntarlo otra '
                'vez a mano.'
          : 'Se quita «${c.nombre}» de sus conjuros. En el Libro sigue.',
      si: 'Quitar',
    )) {
      partida.borrarConjuro(c);
    }
  }

  Future<void> _anadir(Personaje p) async {
    final delLibro = await hoja<bool>(
      context,
      titulo: 'Conjuro para ${p.nombre}',
      builder: (context) {
        final e = Tema.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.alBuscarEnElLibro != null) ...[
              Boton(
                'Buscar en el Libro',
                icono: Icons.menu_book_outlined,
                on: true,
                alTocar: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 6),
              Text(
                'Los ${partida.conjurosOficiales.length} oficiales del SRD, '
                'con su ficha entera.',
                style: e.texto(15, c: e.suave, fs: FontStyle.italic),
              ),
              const SizedBox(height: 10),
            ],
            Boton(
              'Escribirlo a mano',
              icono: Icons.edit_outlined,
              alTocar: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: 6),
            Text(
              'Para los que no estén en el Libro: saldrán como «Personalizado».',
              style: e.texto(15, c: e.suave, fs: FontStyle.italic),
            ),
          ],
        );
      },
    );
    if (delLibro == null || !mounted) return;
    if (delLibro) {
      widget.alBuscarEnElLibro?.call();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConjuroForm(partida: partida, personaje: p.nombre),
      ),
    );
  }
}

/// La tarjeta de un conjuro: cerrada enseña lo justo para la mesa; abierta,
/// la ficha entera y los botones que se le pasen.
class TarjetaConjuro extends StatelessWidget {
  const TarjetaConjuro(
    this.c, {
    super.key,
    required this.abierto,
    required this.alTocar,
    this.esquina,
    this.botones = const [],
    this.destello,
    this.personalizado = false,
  });

  /// No está en el Libro: lo apuntó él a mano o es de otro libro.
  final bool personalizado;

  /// Si se da, el emblema suelta un destello mientras corre (de 0 a 1).
  final Animation<double>? destello;

  final Conjuro c;
  final bool abierto;
  final VoidCallback alTocar;
  final Widget? esquina;
  final List<Widget> botones;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final resumen = [
      c.tiempo,
      c.alcance,
      c.duracion,
    ].where((t) => t.isNotEmpty).join(' · ');
    // Lo que se lee en la mesa al lanzarlo.
    final tirada = [
      c.ataqueSalvar,
      [c.dado, c.tipoDano].where((t) => t.isNotEmpty).join(' '),
    ].where((t) => t.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: Marco(
          e,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (destello == null)
                    _emblema(e)
                  else
                    AnimatedBuilder(
                      animation: destello!,
                      builder: (context, emblema) => CustomPaint(
                        painter: DestelloPainter(e.acento, destello!.value),
                        child: emblema,
                      ),
                      child: _emblema(e),
                    ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // El nombre nunca comparte línea con las chapitas.
                        Text(c.nombre, style: e.titulo(16)),
                        if (resumen.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(resumen, style: e.texto(15, c: e.suave)),
                        ],
                        const SizedBox(height: 6),
                        // La concentración y el ritual, con todas las letras.
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            if (escuelas[c.escuela] != null)
                              Chapa(escuelas[c.escuela]!),
                            if (c.concentracion)
                              const Chapa('Concentración', fuerte: true),
                            if (c.ritual) const Chapa('Ritual', fuerte: true),
                            if (personalizado) const Chapa('Personalizado'),
                            if (tirada.isNotEmpty && !abierto) Chapa(tirada),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (esquina != null) ...[const SizedBox(width: 6), esquina!],
                ],
              ),
              if (abierto) ..._ficha(context, e),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emblema(Estilo e) => Emblema(
    e,
    iconoEscuela(c.escuela),
    dibujo: dibujoDeEscuela[c.escuela] ?? dibujoDeEscuela[''],
  );

  List<Widget> _ficha(BuildContext context, Estilo e) {
    Widget linea(String rotulo, String valor) => Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$rotulo  ',
              style: e.titulo(11.5, c: e.suave),
            ),
            TextSpan(text: valor, style: e.texto(16)),
          ],
        ),
      ),
    );
    final lineas = <Widget>[
      if (c.tiempo.isNotEmpty) linea('Tiempo', c.tiempo),
      if (c.alcance.isNotEmpty) linea('Alcance', c.alcance),
      if (c.area.isNotEmpty) linea('Área', c.area),
      if (c.componentes.isNotEmpty)
        linea(
          'Componentes',
          c.materialNota.isEmpty
              ? c.componentes
              : '${c.componentes} (${c.materialNota})',
        ),
      if (c.duracion.isNotEmpty) linea('Duración', c.duracion),
      if (c.ataqueSalvar.isNotEmpty)
        linea('Ataque o salvación', c.ataqueSalvar),
      if (c.dado.isNotEmpty || c.tipoDano.isNotEmpty)
        linea(
          'Daño',
          [c.dado, c.tipoDano].where((t) => t.isNotEmpty).join(' '),
        ),
      if (c.clases.isNotEmpty) linea('Clases', c.clases),
    ];
    final etiquetas = c.etiquetas
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    return [
      if (lineas.isNotEmpty) ...[const SizedBox(height: 10), ...lineas],
      if (c.descripcion.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(c.descripcion, style: e.texto(16)),
      ],
      if (etiquetas.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final t in etiquetas) Chapa(t)],
        ),
      ],
      if (c.nombreEN.isNotEmpty || c.fuente.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          [c.nombreEN, c.fuente].where((t) => t.isNotEmpty).join(' · '),
          style: e.texto(14, c: e.suave, fs: FontStyle.italic),
        ),
      ],
      if (botones.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: botones),
      ],
    ];
  }
}
