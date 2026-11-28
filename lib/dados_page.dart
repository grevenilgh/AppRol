import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adornos.dart';
import 'ajustes.dart';
import 'dado_dibujo.dart';
import 'dados/bandeja.dart';
import 'dados/bandeja_fondo.dart';
import 'dados/modelos.dart';
import 'dados/tirada.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Una tirada guardada con nombre: «Bola de fuego», 8d6.
class TiradaGuardada {
  const TiradaGuardada(this.nombre, this.formula);

  final String nombre;
  final Formula formula;
}

/// La sección Dados: una bandeja grande donde ruedan, y debajo lo justo
/// para elegir qué se tira. Se tira con el botón, tocando la bandeja o
/// agitando el móvil como un cubilete.
class DadosPage extends StatefulWidget {
  const DadosPage({
    super.key,
    required this.engranaje,
    required this.activa,
    required this.ajustes,
    this.pedido,
  });

  /// Una tirada pedida desde otra sección (la ficha): al llegar, se pone
  /// en la bandeja y se lanza.
  final ValueNotifier<Formula?>? pedido;

  /// De aquí salen la bandeja y el juego de dados elegidos, y aquí se
  /// guarda el juego cuando se cambia.
  final Ajustes ajustes;

  final Widget engranaje;

  /// Si es la sección que se está viendo: solo entonces se escucha el
  /// sensor de movimiento, para no tirar dados desde otra pantalla.
  final bool activa;

  @override
  State<DadosPage> createState() => _DadosPageState();
}

class _DadosPageState extends State<DadosPage> {
  static const _clave = 'dados_v1';

  Formula _formula = const Formula(dados: {20: 1});

  /// Los dados que hay en la bandeja (un d100 son dos; un d20 con ventaja,
  /// también).
  List<DadoDeMesa> _deMesa = const [];
  Resultado? _resultado;

  /// Sube con cada tirada del botón: la bandeja los lanza al verlo cambiar.
  int _lanzamiento = 0;
  bool _rodando = false;

  final _historial = <Resultado>[];
  var _guardadas = <TiradaGuardada>[];

  @override
  void initState() {
    super.initState();
    _prever();
    _cargar();
    widget.pedido?.addListener(_atender);
  }

  @override
  void dispose() {
    widget.pedido?.removeListener(_atender);
    super.dispose();
  }

  /// Pone en la bandeja la tirada pedida y la lanza. No se guarda como
  /// «la última»: esa es la que se elige aquí.
  void _atender() {
    final pedida = widget.pedido?.value;
    if (pedida == null || pedida.vacia) return;
    widget.pedido!.value = null;
    HapticFeedback.mediumImpact();
    setState(() {
      _formula = pedida;
      _prever();
      _lanzamiento++;
      _rodando = true;
    });
  }

  // --- Lo que se recuerda entre una vez y otra -------------------------------

  Future<void> _cargar() async {
    try {
      final texto = (await SharedPreferences.getInstance()).getString(_clave);
      if (texto == null || !mounted) return;
      final j = jsonDecode(texto) as Map<String, dynamic>;
      setState(() {
        if (j['ultima'] is Map) {
          final f = Formula.deJson((j['ultima'] as Map).cast());
          if (!f.vacia) _formula = f;
        }
        _guardadas = [
          for (final g in j['guardadas'] as List? ?? const [])
            if (g is Map && g['formula'] is Map)
              TiradaGuardada(
                '${g['nombre'] ?? ''}',
                Formula.deJson((g['formula'] as Map).cast()),
              ),
        ];
        _prever();
      });
    } catch (_) {
      // Lo guardado no se entiende: se empieza con un d20.
    }
  }

  Future<void> _recordar() async {
    try {
      (await SharedPreferences.getInstance()).setString(
        _clave,
        jsonEncode({
          'ultima': _formula.aJson(),
          'guardadas': [
            for (final g in _guardadas)
              {'nombre': g.nombre, 'formula': g.formula.aJson()},
          ],
        }),
      );
    } catch (_) {
      // Sin sitio: no pasa nada, es solo comodidad.
    }
  }

  // --- Elegir y tirar --------------------------------------------------------

  /// Deja en la bandeja los dados elegidos, quietos, a la espera.
  void _prever() {
    _resultado = null;
    _deMesa = _formula.deMesa;
  }

  void _cambiar(Formula nueva) {
    if (_rodando) return;
    setState(() {
      _formula = nueva;
      _prever();
    });
    _recordar();
  }

  /// El botón (o un toque en la bandeja): lanza los dados al aire.
  void _tirar() {
    if (_formula.vacia || _rodando) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _resultado = null;
      _lanzamiento++;
      _rodando = true;
    });
  }

  /// Una sacudida del móvil ha puesto los dados en marcha.
  void _alEmpezar() {
    if (!mounted || _rodando) return;
    setState(() {
      _resultado = null;
      _rodando = true;
    });
  }

  /// Los dados se han parado: [valores] es lo que ha quedado arriba en
  /// cada uno. El resultado sale de ahí, no se decide antes.
  void _alAcabar(List<int> valores) {
    if (!mounted || valores.length != _deMesa.length) return;
    final r = _formula.resultadoDe(valores);
    setState(() {
      _resultado = r;
      _rodando = false;
      _historial.insert(0, r);
      if (_historial.length > 30) _historial.removeLast();
    });
    r.critico || r.pifia
        ? HapticFeedback.heavyImpact()
        : HapticFeedback.lightImpact();
  }

  // --- Pantalla --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Dados', style: e.titulo(22))),
            IconButton(
              tooltip: 'Elegir dados',
              onPressed: _elegirDados,
              icon: Icon(Icons.palette_outlined, color: e.suave, size: 24),
            ),
            IconButton(
              tooltip: 'Tiradas guardadas',
              onPressed: _verGuardadas,
              icon: Icon(Icons.bookmark_border, color: e.suave, size: 24),
            ),
            IconButton(
              tooltip: 'Historial',
              onPressed: _verHistorial,
              icon: Icon(Icons.history, color: e.suave, size: 24),
            ),
            widget.engranaje,
          ],
        ),
        // La bandeja se queda con todo el sitio que sobre.
        Expanded(
          child: Semantics(
            button: true,
            label: 'Bandeja: toca para tirar',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _tirar,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Bandeja(
                    tapete: widget.ajustes.tapete,
                    modelo: widget.ajustes.dado,
                    dados: _deMesa,
                    lanzamiento: _lanzamiento,
                    apagados: _resultado?.descartados ?? const {},
                    activa: widget.activa,
                    reservaAbajo: 62,
                    alEmpezar: _alEmpezar,
                    alAcabar: _alAcabar,
                  ),
                  if (_formula.vacia)
                    Center(
                      child: Text(
                        'Elige abajo qué dados tirar',
                        style: e.texto(
                          17,
                          c: Colors.white70,
                          fs: FontStyle.italic,
                        ),
                      ),
                    ),
                  Positioned(
                    left: FondoBandejaPainter.marco,
                    right: FondoBandejaPainter.marco,
                    bottom: FondoBandejaPainter.marco,
                    child: _marcador(e),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final c in dadosDeRol)
              // En pantallas estrechas se encogen un poco, no se salen.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, right: 6, left: 2),
                    child: _eleccion(e, c),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
              width: 38,
              child: Boton(
                '−',
                alTocar: () =>
                    _cambiar(_formula.conModificador(_formula.modificador - 1)),
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '${_formula.modificador >= 0 ? '+' : '−'}'
                '${_formula.modificador.abs()}',
                textAlign: TextAlign.center,
                style: e.titulo(17),
              ),
            ),
            SizedBox(
              width: 38,
              child: Boton(
                '+',
                alTocar: () =>
                    _cambiar(_formula.conModificador(_formula.modificador + 1)),
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
            const SizedBox(width: 8),
            // En pantallas estrechas los botones se encogen, no se salen.
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  children: [
                    Boton(
                      'Ventaja',
                      on: _formula.modo == Modo.ventaja,
                      alTocar: () => _cambiar(_formula.conModo(Modo.ventaja)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Boton(
                      'Desventaja',
                      on: _formula.modo == Modo.desventaja,
                      alTocar: () =>
                          _cambiar(_formula.conModo(Modo.desventaja)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Boton(
                      '',
                      icono: Icons.backspace_outlined,
                      alTocar: () => _cambiar(const Formula()),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Boton(
          'TIRAR',
          on: true,
          alTocar: _formula.vacia || _rodando ? null : _tirar,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  /// La franja de abajo de la bandeja: qué se tira y cuánto ha salido.
  Widget _marcador(Estilo e) {
    final r = _rodando ? null : _resultado;
    const claro = Color(0xFFFFF6DC);
    final destacado = r == null
        ? null
        : r.critico
        ? '¡Crítico!'
        : r.pifia
        ? '¡Pifia!'
        : null;
    return IgnorePointer(
      child: Container(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(5)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xCC000000)],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 22, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (destacado != null)
                    Text(
                      destacado,
                      style: e.titulo(
                        17,
                        c: r!.critico
                            ? const Color(0xFFFFD75E)
                            : const Color(0xFFFF8A7A),
                      ),
                    ),
                  Text(
                    _formula.texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: e.titulo(15, c: claro),
                  ),
                  if (r != null)
                    Text(
                      r.desglose,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: e.texto(
                        15,
                        c: claro.withValues(alpha: 0.85),
                        fs: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              r == null ? (_rodando ? '…' : '') : '${r.total}',
              style: e
                  .titulo(
                    50,
                    c: r?.critico == true
                        ? const Color(0xFFFFD75E)
                        : r?.pifia == true
                        ? const Color(0xFFFF8A7A)
                        : claro,
                    w: FontWeight.w900,
                  )
                  .copyWith(height: 1),
            ),
          ],
        ),
      ),
    );
  }

  /// Un dado del selector: un toque añade uno; mantener pulsado quita uno.
  Widget _eleccion(Estilo e, int caras) {
    final n = _formula.cuantos(caras);
    return Semantics(
      button: true,
      label: 'd$caras, $n. Toca para añadir, mantén para quitar',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _cambiar(_formula.mas(caras)),
        onLongPress: () {
          HapticFeedback.selectionClick();
          _cambiar(_formula.menos(caras));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Opacity(
                    opacity: n > 0 ? 1 : 0.7,
                    child: DadoIcono(e, caras, size: 36),
                  ),
                  if (n > 0)
                    Positioned(
                      right: -9,
                      top: -8,
                      child: Sello(
                        e,
                        size: 24,
                        child: Text(
                          '$n',
                          style: e.titulo(
                            11.5,
                            c: Sello.tinta(e),
                            w: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              ExcludeSemantics(
                child: Text(
                  'd$caras',
                  style: e.titulo(11.5, c: n > 0 ? e.acento : e.suave),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- El juego de dados -----------------------------------------------------

  /// La hoja con todos los modelos, cada uno con un d20 de muestra. El
  /// elegido se guarda en Ajustes y vale para las siguientes veces.
  Future<void> _elegirDados() => hoja<void>(
    context,
    titulo: 'Dados y bandeja',
    builder: (context) => ListenableBuilder(
      listenable: widget.ajustes,
      builder: (context, _) {
        final e = Tema.of(context);
        final ajustes = widget.ajustes;
        // Una casilla de la parrilla: la muestra encima y el nombre debajo.
        Widget casilla({
          required String nombre,
          required bool on,
          required Widget muestra,
          required VoidCallback alElegir,
        }) => Semantics(
          button: true,
          selected: on,
          label: nombre,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              alElegir();
            },
            child: SizedBox(
              width: 98,
              child: Placa(
                e,
                on: on,
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    muestra,
                    const SizedBox(height: 6),
                    ExcludeSemantics(
                      child: Text(
                        nombre,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: e.titulo(11, c: on ? e.acentoTinta : e.tinta),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Rotulo('Dados'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final m in modelosDeDado)
                  casilla(
                    nombre: m.nombre,
                    on: m.id == ajustes.dado.id,
                    muestra: DadoDeMuestra(m, size: 62),
                    alElegir: () => ajustes.dado = m,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Rotulo('Bandeja'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final t in Tapete.values)
                  casilla(
                    nombre: t.nombre,
                    on: t == ajustes.tapete,
                    muestra: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      // La bandeja entera, pintada en grande y encogida.
                      child: SizedBox(
                        height: 62,
                        child: FittedBox(
                          child: SizedBox(
                            width: 250,
                            height: 190,
                            child: CustomPaint(painter: FondoBandejaPainter(t)),
                          ),
                        ),
                      ),
                    ),
                    alElegir: () => ajustes.tapete = t,
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );

  // --- Historial y guardadas -------------------------------------------------

  Future<void> _verHistorial() async {
    final elegida = await hoja<Formula>(
      context,
      titulo: 'Últimas tiradas',
      builder: (context) {
        final e = Tema.of(context);
        if (_historial.isEmpty) {
          return Text(
            'Aún no has tirado nada.',
            style: e.texto(16.5, c: e.suave, fs: FontStyle.italic),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in _historial)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(r.formula),
                  child: Placa(
                    e,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.formula.texto, style: e.titulo(14)),
                              Text(
                                r.desglose,
                                style: e.texto(14.5, c: e.suave),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${r.total}', style: e.titulo(24, c: e.acento)),
                      ],
                    ),
                  ),
                ),
              ),
            Text(
              'Toca una para volver a prepararla.',
              style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
            ),
          ],
        );
      },
    );
    if (elegida != null) _cambiar(elegida);
  }

  Future<void> _verGuardadas() async {
    final nombre = TextEditingController();
    final elegida = await hoja<Formula>(
      context,
      titulo: 'Tiradas guardadas',
      builder: (context) => StatefulBuilder(
        builder: (context, pintar) {
          final e = Tema.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_guardadas.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Guarda aquí las que repites: el ataque con tu arma, '
                    'la bola de fuego…',
                    style: e.texto(16, c: e.suave, fs: FontStyle.italic),
                  ),
                ),
              for (final g in _guardadas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(context).pop(g.formula),
                          child: Placa(
                            e,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(g.nombre, style: e.titulo(14.5)),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  g.formula.texto,
                                  style: e.texto(15, c: e.suave),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Quitar ${g.nombre}',
                        onPressed: () {
                          pintar(() => _guardadas.remove(g));
                          _recordar();
                        },
                        icon: Icon(
                          Icons.delete_outline,
                          color: e.suave,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                ),
              if (!_formula.vacia) ...[
                const SizedBox(height: 6),
                Campo(
                  'Guardar «${_formula.texto}» como…',
                  nombre,
                  pista: 'Bola de fuego',
                ),
                const SizedBox(height: 8),
                Boton(
                  'Guardar',
                  icono: Icons.bookmark_add_outlined,
                  alTocar: () {
                    final n = nombre.text.trim();
                    if (n.isEmpty) return;
                    pintar(() {
                      _guardadas.add(TiradaGuardada(n, _formula));
                      nombre.clear();
                    });
                    _recordar();
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
    if (elegida != null) _cambiar(elegida);
  }
}
