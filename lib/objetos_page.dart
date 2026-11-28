import 'package:flutter/material.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'dinero_page.dart';
import 'estilo.dart';
import 'objeto_form.dart';
import 'personajes.dart';
import 'piezas.dart';

/// El icono de cada tipo de objeto. Las armas llevan una espada dibujada.
IconData iconoTipo(String tipo) => switch (tipo) {
  'armadura' => Icons.shield_outlined,
  'escudo' => Icons.security,
  'municion' => Icons.north_east,
  'consumible' => Icons.local_drink_outlined,
  'magico' => Icons.auto_awesome,
  'tesoro' => Icons.diamond_outlined,
  'herramienta' => Icons.build_outlined,
  'ropa' => Icons.checkroom,
  'montura' => Icons.pets,
  _ => Icons.category_outlined,
};

/// La sección Objetos: lo que lleva el personaje elegido, en tres pestañas
/// que son la MISMA lista filtrada (equipar es una casilla, no un traslado).
class ObjetosPage extends StatefulWidget {
  const ObjetosPage({
    super.key,
    required this.partida,
    required this.engranaje,
  });

  final Partida partida;
  final Widget engranaje;

  @override
  State<ObjetosPage> createState() => _ObjetosPageState();
}

class _ObjetosPageState extends State<ObjetosPage> {
  Zona _zona = Zona.equipado;
  bool _buscando = false;
  final _busca = TextEditingController();
  String? _tipo;

  /// El objeto desplegado, si hay alguno.
  String? _abierto;

  Partida get partida => widget.partida;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partida,
    builder: (context, _) {
      final e = Tema.of(context);
      final p = partida.actual;
      if (p == null) return _vacio(e);
      final filtrados = partida.filtrados(
        p.nombre,
        texto: _busca.text,
        tipo: _tipo,
      );
      int cuenta(Zona z) => filtrados.where((o) => o.zona == z).length;
      return Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecera(e, p),
              const SizedBox(height: 8),
              Divisor(e),
              const SizedBox(height: 8),
              ..._datosFicha(e, p),
              _bolsa(e, p),
              const SizedBox(height: 10),
              if (_buscando) ...[_buscador(e), const SizedBox(height: 10)],
              Row(
                children: [
                  _pestana(e, 'Equipado', Zona.equipado, cuenta(Zona.equipado)),
                  const SizedBox(width: 6),
                  _pestana(
                    e,
                    'Mochila',
                    Zona.sinEquipar,
                    cuenta(Zona.sinEquipar),
                  ),
                  const SizedBox(width: 6),
                  _pestana(
                    e,
                    'Histórico',
                    Zona.historico,
                    cuenta(Zona.historico),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _lista(
                  e,
                  filtrados.where((o) => o.zona == _zona).toList(),
                ),
              ),
            ],
          ),
          Positioned(
            right: 0,
            bottom: 14,
            child: Semantics(
              button: true,
              label: 'Añadir objeto',
              child: GestureDetector(
                onTap: () => _anadir(p),
                child: Sello(
                  e,
                  size: 62,
                  child: Icon(Icons.add, size: 30, color: Sello.tinta(e)),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  // --- Sin personajes -------------------------------------------------------

  Widget _vacio(Estilo e) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text('Objetos', style: e.titulo(25))),
          widget.engranaje,
        ],
      ),
      const SizedBox(height: 6),
      Divisor(e),
      const SizedBox(height: 24),
      Marco(
        e,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Emblema(e, Icons.backpack_outlined, size: 64)),
            const SizedBox(height: 14),
            Text(
              'Aún no hay nadie',
              textAlign: TextAlign.center,
              style: e.titulo(18),
            ),
            const SizedBox(height: 8),
            Text(
              'Crea tu primer personaje para empezar a apuntar lo que '
              'lleva, o carga unos datos de ejemplo para ver cómo queda.',
              textAlign: TextAlign.center,
              style: e.texto(16, c: e.suave),
            ),
            const SizedBox(height: 16),
            Boton(
              'Crear personaje',
              on: true,
              alTocar: () => editarPersonaje(context, partida, null),
            ),
            const SizedBox(height: 8),
            Boton(
              'Cargar datos de ejemplo',
              alTocar: () => partida.importar(partidaDeEjemplo()),
            ),
          ],
        ),
      ),
    ],
  );

  // --- Cabecera -------------------------------------------------------------

  Widget _cabecera(Estilo e, Personaje p) {
    final quien = [
      partida.dato(p.nombre, 'Raza'),
      partida.dato(p.nombre, 'Clase y nivel'),
    ].where((t) => t.isNotEmpty).join(' · ');
    final sub = quien.isNotEmpty
        ? quien
        : p.esBaul
        ? 'El alijo del grupo'
        : p.jugador.isNotEmpty
        ? 'Lo lleva ${p.jugador}'
        : 'Personaje';
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Cambiar de personaje',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => elegirPersonaje(context, partida),
              child: Row(
                children: [
                  Sello(
                    e,
                    child: p.esBaul
                        ? Icon(Icons.inventory_2, color: Sello.tinta(e))
                        : Text(
                            p.nombre.characters.first.toUpperCase(),
                            style: e.titulo(
                              25,
                              c: Sello.tinta(e),
                              w: FontWeight.w900,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: e.titulo(24),
                              ),
                            ),
                            Icon(Icons.expand_more, color: e.suave),
                          ],
                        ),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: e.texto(15.5, c: e.suave, fs: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Buscar',
          onPressed: () => setState(() {
            _buscando = !_buscando;
            if (!_buscando) {
              _busca.clear();
              _tipo = null;
            }
          }),
          icon: Icon(
            _buscando ? Icons.search_off : Icons.search,
            color: _buscando ? e.acento : e.suave,
            size: 26,
          ),
        ),
        widget.engranaje,
      ],
    );
  }

  /// La CA y los puntos de golpe, si la ficha los trae. Se enseñan tal cual
  /// están escritos: la ficha no calcula nada.
  List<Widget> _datosFicha(Estilo e, Personaje p) {
    final ca = partida.dato(p.nombre, 'Clase de armadura');
    final max = partida.dato(p.nombre, 'Puntos de golpe máximos');
    final ahora = partida.dato(p.nombre, 'Puntos de golpe actuales');
    if (ca.isEmpty && max.isEmpty) return const [];
    Widget dato(IconData icono, String rotulo, String valor) => Expanded(
      child: Placa(
        e,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 18, color: e.acento),
            const SizedBox(width: 6),
            Text(rotulo, style: e.titulo(11.5, c: e.suave)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                valor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: e.titulo(15),
              ),
            ),
          ],
        ),
      ),
    );
    return [
      Row(
        children: [
          if (ca.isNotEmpty) dato(Icons.shield_outlined, 'CA', ca),
          if (ca.isNotEmpty && max.isNotEmpty) const SizedBox(width: 8),
          if (max.isNotEmpty)
            dato(
              Icons.favorite_border,
              'PG',
              ahora.isEmpty ? max : '$ahora / $max',
            ),
        ],
      ),
      const SizedBox(height: 10),
    ];
  }

  Widget _bolsa(Estilo e, Personaje p) {
    final m = deCobre(partida.saldoDe(p.nombre));
    final vinculos = partida.vinculadosDe(p.nombre);
    Widget moneda(Color c1, Color c2, int n) => Row(
      children: [
        Moneda(c1, c2),
        const SizedBox(width: 6),
        Text('$n', style: e.titulo(19)),
      ],
    );
    return Semantics(
      button: true,
      label: 'Dinero',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DineroPage(partida: partida, personaje: p),
          ),
        ),
        child: Marco(
          e,
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              // Con mucho dinero o pantalla estrecha, las monedas se encogen.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      moneda(
                        const Color(0xFFF2D272),
                        const Color(0xFFA9781C),
                        m.oro,
                      ),
                      const SizedBox(width: 14),
                      moneda(
                        const Color(0xFFE4E4E4),
                        const Color(0xFF858585),
                        m.plata,
                      ),
                      const SizedBox(width: 14),
                      moneda(
                        const Color(0xFFE2A27A),
                        const Color(0xFF8A4B24),
                        m.cobre,
                      ),
                    ],
                  ),
                ),
              ),
              if (vinculos > 0) ...[
                const SizedBox(width: 8),
                Icon(Icons.link, size: 18, color: e.acento),
                const SizedBox(width: 3),
                Text('$vinculos', style: e.titulo(15)),
              ],
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, color: e.suave, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buscador(Estilo e) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Campo(
          '',
          _busca,
          pista: 'Buscar en sus objetos…',
          foco: true,
          alCambiar: (_) => setState(() {}),
        ),
      ),
      const SizedBox(width: 8),
      Boton(
        _tipo == null ? 'Tipo' : nombreTipo(_tipo!),
        icono: Icons.filter_list,
        on: _tipo != null,
        alTocar: _elegirTipo,
      ),
    ],
  );

  Future<void> _elegirTipo() async {
    final elegido = await hoja<String>(
      context,
      titulo: 'Ver solo…',
      builder: (context) => Opciones<String>(
        valores: {'*': 'Todos', ...tipos},
        elegido: _tipo ?? '*',
        alElegir: (t) => Navigator.of(context).pop(t),
      ),
    );
    if (elegido != null) setState(() => _tipo = elegido == '*' ? null : elegido);
  }

  Widget _pestana(Estilo e, String t, Zona zona, int n) {
    final on = _zona == zona;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        label: '$t, $n',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            _zona = zona;
            _abierto = null;
          }),
          child: Placa(
            e,
            on: on,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
            child: ExcludeSemantics(
              child: Text(
                '$t · $n',
                maxLines: 1,
                style: e.titulo(11.5, c: on ? e.acentoTinta : e.suave),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- La lista -------------------------------------------------------------

  Widget _lista(Estilo e, List<Objeto> visibles) {
    if (visibles.isEmpty) {
      final hayFiltro = _busca.text.isNotEmpty || _tipo != null;
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Text(
          hayFiltro
              ? 'Nada aquí con ese filtro.'
              : switch (_zona) {
                  Zona.equipado => 'No lleva nada puesto.',
                  Zona.sinEquipar => 'La mochila está vacía.',
                  Zona.historico => 'Nada gastado, perdido ni vendido.',
                },
          textAlign: TextAlign.center,
          style: e.texto(16.5, c: e.suave, fs: FontStyle.italic),
        ),
      );
    }
    // Agrupados por tipo, en el orden de siempre y lo sin clasificar al
    // final; dentro de cada grupo, por nombre.
    final grupos = <String, List<Objeto>>{};
    for (final t in [...tipos.keys, '']) {
      final suyos = visibles.where((o) => (tipos.containsKey(o.tipo) ? o.tipo : '') == t)
          .toList()
        ..sort((a, b) => paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre)));
      if (suyos.isNotEmpty) grupos[t] = suyos;
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final g in grupos.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 4, 2, 7),
            child: Text(
              '${nombreTipo(g.key)} · ${g.value.length}',
              style: e.titulo(12.5, c: e.suave),
            ),
          ),
          for (final o in g.value) _tarjeta(e, o),
        ],
      ],
    );
  }

  Widget _tarjeta(Estilo e, Objeto o) {
    final abierto = _abierto == o.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _abierto = abierto ? null : o.id),
        child: Marco(
          e,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Emblema(e, iconoTipo(o.tipo), espada: o.tipo == 'arma'),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // El nombre nunca comparte línea con las chapitas.
                        Text(o.nombre, style: e.titulo(16)),
                        if (o.descripcion.isNotEmpty && !abierto) ...[
                          const SizedBox(height: 4),
                          Text(
                            o.descripcion.replaceAll(RegExp(r'\s+'), ' '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: e.texto(15, c: e.suave),
                          ),
                        ],
                        if (o.bonus.isNotEmpty || !o.activo) ...[
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              if (!o.activo) ...[
                                _chapa(e, estados[o.estado] ?? o.estado),
                                const SizedBox(width: 6),
                              ],
                              if (o.bonus.isNotEmpty)
                                Flexible(
                                  child: _chapa(e, o.bonus, fuerte: true),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  // En la esquina: cuántos hay y si está vinculado.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (o.cantidad > 1)
                        Text('×${o.cantidad}', style: e.titulo(16, c: e.acento)),
                      if (o.requiereVinculo)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Icon(
                            o.vinculado ? Icons.link : Icons.link_off,
                            size: 19,
                            color: o.vinculado ? e.acento : e.suave,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (abierto) ..._desplegado(e, o),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chapa(Estilo e, String t, {bool fuerte = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    decoration: BoxDecoration(
      color: fuerte ? e.acento.withValues(alpha: 0.13) : null,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: fuerte ? e.acento : e.borde),
    ),
    child: Text(
      t,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: e.texto(
        13.5,
        c: fuerte ? e.tinta : e.suave,
        w: fuerte ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
  );

  /// Lo que se ve al tocar una tarjeta: todo el texto y los botones.
  List<Widget> _desplegado(Estilo e, Objeto o) => [
    if (o.descripcion.isNotEmpty) ...[
      const SizedBox(height: 10),
      Text(o.descripcion, style: e.texto(16)),
    ],
    if (o.listaEtiquetas.isNotEmpty) ...[
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final t in o.listaEtiquetas) _chapa(e, t)],
      ),
    ],
    const SizedBox(height: 8),
    Text(
      [
        if (o.fecha.isNotEmpty) 'Desde el ${fechaBonita(o.fecha)}',
        estados[o.estado] ?? o.estado,
        if (o.requiereVinculo)
          o.vinculado ? 'Vinculado' : 'Requiere vínculo',
      ].join(' · '),
      style: e.texto(14, c: e.suave, fs: FontStyle.italic),
    ),
    const SizedBox(height: 10),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (o.activo) ...[
          Boton('−1', alTocar: () => _menosUno(o)),
          Boton('+1', alTocar: () => partida.cambiarCantidad(o, 1)),
          Boton(
            o.equipado ? 'Quitar' : 'Equipar',
            icono: Icons.shield_outlined,
            alTocar: () => partida.equipar(o, !o.equipado),
          ),
          if (o.requiereVinculo)
            Boton(
              o.vinculado ? 'Desvincular' : 'Vincular',
              icono: Icons.link,
              alTocar: () => partida.vincular(o, !o.vinculado),
            ),
        ],
        Boton(
          'Editar',
          icono: Icons.edit_outlined,
          alTocar: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ObjetoForm(partida: partida, objeto: o),
            ),
          ),
        ),
        if (o.activo) ...[
          Boton('Mover', icono: Icons.redo, alTocar: () => _mover(o)),
          Boton(
            'Vender',
            icono: Icons.paid_outlined,
            alTocar: () => _vender(o),
          ),
          Boton(
            'Gastado',
            icono: Icons.check,
            alTocar: () {
              partida.ponerEstado(o, 'usado');
              aviso(context, '${o.nombre}: al histórico');
            },
          ),
        ] else
          Boton(
            'Recuperar',
            icono: Icons.undo,
            alTocar: () => partida.ponerEstado(o, 'activo'),
          ),
        Boton('', icono: Icons.delete_outline, alTocar: () => _borrar(o)),
      ],
    ),
  ];

  // --- Acciones -------------------------------------------------------------

  Future<void> _menosUno(Objeto o) async {
    if (o.cantidad > 1) return partida.cambiarCantidad(o, -1);
    if (await confirmar(
      context,
      'Es el último «${o.nombre}». ¿Lo marco como gastado?',
      si: 'Sí, gastado',
    )) {
      partida.ponerEstado(o, 'usado');
    }
  }

  Future<void> _borrar(Objeto o) async {
    if (await confirmar(
      context,
      'Se borra «${o.nombre}» del todo, sin dejar rastro. Es solo para lo '
      'que se apuntó por error: si lo has gastado o perdido, mejor «Gastado».',
      si: 'Borrar',
    )) {
      partida.borrarObjeto(o);
    }
  }

  Future<void> _mover(Objeto o) async {
    final destinos = partida.seleccionables
        .where((p) => norm(p.nombre) != norm(o.personaje))
        .toList();
    if (destinos.isEmpty) {
      return aviso(context, 'No hay nadie más a quien dárselo.');
    }
    var cuantos = o.cantidad;
    final destino = await hoja<Personaje>(
      context,
      titulo: 'Mover «${o.nombre}»',
      builder: (context) => StatefulBuilder(
        builder: (context, pintar) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (o.cantidad > 1) ...[
              const Rotulo('¿Cuántos?'),
              Center(
                child: Contador(
                  cuantos,
                  (n) => pintar(() => cuantos = n),
                  max: o.cantidad,
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Rotulo('¿A quién?'),
            for (final p in destinos)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Boton(
                  p.nombre,
                  icono: p.esBaul ? Icons.inventory_2 : Icons.person_outline,
                  alTocar: () => Navigator.of(context).pop(p),
                ),
              ),
          ],
        ),
      ),
    );
    if (destino == null || !mounted) return;
    partida.mover(o, destino.nombre, cuantos);
    aviso(context, '${o.nombre}: ahora lo tiene ${destino.nombre}');
  }

  Future<void> _vender(Objeto o) async {
    var cuantos = o.cantidad;
    final oro = TextEditingController();
    final plata = TextEditingController();
    final cobre = TextEditingController();
    final vendido = await hoja<bool>(
      context,
      titulo: 'Vender «${o.nombre}»',
      builder: (context) => StatefulBuilder(
        builder: (context, pintar) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (o.cantidad > 1) ...[
              const Rotulo('¿Cuántos?'),
              Center(
                child: Contador(
                  cuantos,
                  (n) => pintar(() => cuantos = n),
                  max: o.cantidad,
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Rotulo('¿Por cuánto en total?'),
            CampoMonedas(oro, plata, cobre),
            const SizedBox(height: 16),
            Boton(
              'Vender',
              on: true,
              alTocar: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
    if (vendido == true) {
      partida.vender(o, cuantos, CampoMonedas.leer(oro, plata, cobre));
    }
  }

  Future<void> _anadir(Personaje p) async {
    final comprar = await hoja<bool>(
      context,
      titulo: 'Añadir a ${p.nombre}',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Boton(
            'Objeto nuevo',
            icono: Icons.add,
            on: true,
            alTocar: () => Navigator.of(context).pop(false),
          ),
          const SizedBox(height: 8),
          Boton(
            'Comprar (descuenta el dinero)',
            icono: Icons.shopping_bag_outlined,
            alTocar: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (comprar == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ObjetoForm(
          partida: partida,
          personaje: p.nombre,
          comprar: comprar,
          // Lo nuevo nace en la pestaña que se está mirando.
          equipado: _zona == Zona.equipado,
        ),
      ),
    );
  }
}
