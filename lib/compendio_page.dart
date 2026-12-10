import 'package:flutter/material.dart';

import 'adornos.dart';
import 'cabecera.dart';
import 'conjuros_page.dart';
import 'dados/tirada.dart';
import 'datos/compendio.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'datos/reglas.dart';
import 'estilo.dart';
import 'piezas.dart';
import 'tirar.dart';

// El Compendio: armas, armaduras, conjuros y criaturas del SRD 5.1 (ver
// datos/compendio.dart), como un catálogo. Desde cada cosa se AÑADE al
// personaje elegido arriba, comprobando antes las restricciones (su clase,
// su nivel, sus competencias, el conjuro que invoca). Las restricciones son
// avisos: se puede añadir igualmente.
//
// Las criaturas invocadas se quedan en el personaje (pestaña INVOCACIONES)
// con sus PG, y salen arriba en Criaturas con sus ataques a mano.

class CompendioPage extends StatefulWidget {
  const CompendioPage({
    super.key,
    required this.partida,
    required this.compendio,
    required this.engranaje,
    this.alTirar,
  });

  final Partida partida;
  final Compendio compendio;
  final Widget engranaje;
  final ValueChanged<Formula>? alTirar;

  @override
  State<CompendioPage> createState() => _CompendioPageState();
}

enum _Vista { criaturas, conjuros, armas, armaduras, magicos }

class _CompendioPageState extends State<CompendioPage> {
  var _vista = _Vista.criaturas;
  final _busca = TextEditingController();
  String? _abierto;

  // Filtros de cada pestaña.
  bool _soloInvocables = false;
  int? _nivel;
  bool _soloSuClase = false;
  bool _soloLosSuyos = false;
  String? _categoria;
  String? _rareza;
  bool _soloSintonia = false;
  bool _soloLosQueLleva = false;

  Partida get partida => widget.partida;
  Compendio get c => widget.compendio;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  bool _casa(List<String> campos) {
    final q = paraBuscar(_busca.text);
    return q.isEmpty || paraBuscar(campos.join(' ')).contains(q);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partida,
    builder: (context, _) {
      final e = Tema.of(context);
      final p = partida.actual;
      if (p == null) {
        return SinPersonajes(
          titulo: 'Compendio',
          icono: Icons.menu_book_outlined,
          partida: partida,
          engranaje: widget.engranaje,
        );
      }
      final perfil = Perfil(partida, p.nombre);
      const nombres = {
        _Vista.criaturas: 'Criaturas',
        _Vista.conjuros: 'Conjuros',
        _Vista.armas: 'Armas',
        _Vista.armaduras: 'Armaduras',
        _Vista.magicos: 'Mágicos',
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraPersonaje(
            partida: partida,
            personaje: p,
            detalle: 'Compendio · SRD 5.1',
            acciones: [widget.engranaje],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final v in _Vista.values) ...[
                if (v != _Vista.criaturas) const SizedBox(width: 5),
                Expanded(
                  child: Pestana(
                    nombres[v]!,
                    on: _vista == v,
                    alTocar: () => setState(() {
                      _vista = v;
                      _abierto = null;
                      _categoria = null;
                    }),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Campo(
            '',
            _busca,
            pista: 'Buscar en ${nombres[_vista]!.toLowerCase()}…',
            alCambiar: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _filtros(e, perfil),
          const SizedBox(height: 8),
          Expanded(
            child: switch (_vista) {
              _Vista.criaturas => _criaturas(e, p, perfil),
              _Vista.conjuros => _conjuros(e, p, perfil),
              _Vista.armas => _armas(e, p, perfil),
              _Vista.armaduras => _armaduras(e, p, perfil),
              _Vista.magicos => _magicos(e, p, perfil),
            },
          ),
        ],
      );
    },
  );

  // --- Filtros ----------------------------------------------------------------

  Widget _chip(String texto, bool on, VoidCallback alTocar) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Boton(
      texto,
      on: on,
      alTocar: alTocar,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    ),
  );

  Widget _filtros(Estilo e, Perfil perfil) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: switch (_vista) {
        _Vista.criaturas => [
          _chip('Todas', !_soloInvocables && _categoria == null, () {
            setState(() {
              _soloInvocables = false;
              _categoria = null;
            });
          }),
          _chip(
            'Las que invoca',
            _soloInvocables,
            () => setState(() => _soloInvocables = !_soloInvocables),
          ),
          for (final t in ['Bestia', 'Feérico', 'Elemental', 'Celestial'])
            _chip(
              t,
              _categoria == t,
              () => setState(() => _categoria = _categoria == t ? null : t),
            ),
        ],
        _Vista.conjuros => [
          _chip(
            'Los que tiene',
            _soloLosSuyos,
            () => setState(() => _soloLosSuyos = !_soloLosSuyos),
          ),
          _chip(
            perfil.clases.isEmpty
                ? 'De su clase'
                : 'De ${perfil.clases.join('/')}',
            _soloSuClase,
            () => setState(() => _soloSuClase = !_soloSuClase),
          ),
          for (final n in <int?>[null, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9])
            _chip(
              n == null
                  ? 'Todos'
                  : n == 0
                  ? 'Trucos'
                  : '$n',
              _nivel == n,
              () => setState(() => _nivel = n),
            ),
        ],
        _Vista.armas => [
          for (final t in [
            null,
            'Sencilla',
            'Marcial',
            'Cuerpo a cuerpo',
            'A distancia',
          ])
            _chip(
              t ?? 'Todas',
              _categoria == t,
              () => setState(() => _categoria = t),
            ),
        ],
        _Vista.armaduras => [
          for (final t in [null, 'Ligera', 'Media', 'Pesada', 'Escudo'])
            _chip(
              t ?? 'Todas',
              _categoria == t,
              () => setState(() => _categoria = t),
            ),
        ],
        _Vista.magicos => [
          _chip(
            'Los que lleva',
            _soloLosQueLleva,
            () => setState(() => _soloLosQueLleva = !_soloLosQueLleva),
          ),
          _chip(
            'Sintonía',
            _soloSintonia,
            () => setState(() => _soloSintonia = !_soloSintonia),
          ),
          for (final r in [
            'Común',
            'Infrecuente',
            'Raro',
            'Muy raro',
            'Legendario',
          ])
            _chip(
              r,
              _rareza == r,
              () => setState(() => _rareza = _rareza == r ? null : r),
            ),
          for (final (t, rotulo) in _tiposMagicos)
            _chip(
              rotulo,
              _categoria == t,
              () => setState(() => _categoria = _categoria == t ? null : t),
            ),
        ],
      },
    ),
  );

  Widget _vacio(Estilo e, String texto) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: e.texto(16.5, c: e.suave, fs: FontStyle.italic),
    ),
  );

  // --- Criaturas ----------------------------------------------------------------

  Widget _criaturas(Estilo e, Personaje p, Perfil perfil) {
    final lista =
        c.criaturas
            .where(
              (x) =>
                  _casa([x.nombre, x.nombreEN, x.tipo]) &&
                  (_categoria == null ||
                      paraBuscar(x.tipo).startsWith(paraBuscar(_categoria!))) &&
                  (!_soloInvocables || perfil.puedeInvocar(x).conjuro != null),
            )
            .toList()
          ..sort((a, b) {
            final n = a.nd.compareTo(b.nd);
            return n != 0
                ? n
                : paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre));
          });
    final invocadas = partida.invocacionesDe(p.nombre);
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        if (invocadas.isNotEmpty) ...[
          Text('Invocadas por ${p.nombre}', style: e.titulo(14, c: e.acento)),
          const SizedBox(height: 6),
          for (final f in invocadas) _invocada(e, f),
          const SizedBox(height: 6),
          Divisor(e),
          const SizedBox(height: 8),
        ],
        if (lista.isEmpty)
          _vacio(
            e,
            _soloInvocables
                ? '${p.nombre} no tiene ningún conjuro de invocar (Conjurar '
                      'animales, Encontrar familiar…).'
                : 'Ninguna con ese filtro.',
          ),
        for (final x in lista) _tarjetaCriatura(e, p, perfil, x),
      ],
    );
  }

  /// Una criatura invocada: sus PG con − y +, y sus ataques a mano.
  Widget _invocada(Estilo e, Map<String, dynamic> f) {
    final x = c.criatura('${f['Criatura']}');
    final pg = int.tryParse('${f['PG']}') ?? 0;
    final max = int.tryParse('${f['PGMax']}') ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Marco(
        e,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Emblema(
                  e,
                  Icons.pets,
                  dibujo: _dibujoDe(x?.tipo ?? ''),
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${f['Criatura']}', style: e.titulo(16)),
                      Text(
                        'Con ${f['Conjuro']}',
                        style: e.texto(14, c: e.suave),
                      ),
                    ],
                  ),
                ),
                _botonPG(e, '−', () => partida.pgDeInvocacion(f, -1)),
                SizedBox(
                  width: 62,
                  child: Column(
                    children: [
                      Text(
                        '$pg',
                        style: e.titulo(20, c: pg == 0 ? e.acento : e.tinta),
                      ),
                      Text('de $max PG', style: e.texto(12, c: e.suave)),
                      Text(
                        'CA ${x?.ca ?? '—'}',
                        style: e.titulo(11, c: e.acento),
                      ),
                    ],
                  ),
                ),
                _botonPG(e, '+', () => partida.pgDeInvocacion(f, 1)),
              ],
            ),
            if (x != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in x.acciones.where(
                    (a) => a.bonificador.isNotEmpty,
                  ))
                    ..._botonesDeAtaque(e, a),
                  Boton(
                    'Despedir',
                    icono: Icons.close,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    alTocar: () => partida.despedir(f),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _botonPG(Estilo e, String signo, VoidCallback hacer) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: hacer,
        child: Placa(
          e,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(signo, style: e.titulo(18)),
        ),
      );

  /// «Mordisco +4» (tira el d20) y «2d4+2» (tira el daño).
  List<Widget> _botonesDeAtaque(Estilo e, AccionCriatura a) {
    final ataque = Partida.numeroDe(a.bonificador);
    final dano = a.dano.contains('d')
        ? TiradaDeArma.de('+0 ${a.dano}')?.dano
        : null;
    return [
      Boton(
        '${a.nombre} ${a.bonificador}',
        icono: Icons.gps_fixed,
        on: true,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        alTocar: widget.alTirar == null
            ? null
            : () async {
                final f = await elegirTirada(
                  context,
                  que: a.nombre,
                  mod: ataque,
                  detalle: a.alcance,
                );
                if (f != null) widget.alTirar!(f);
              },
      ),
      if (dano != null)
        Boton(
          a.dano,
          icono: Icons.whatshot_outlined,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          alTocar: widget.alTirar == null ? null : () => widget.alTirar!(dano),
        ),
    ];
  }

  Widget _tarjetaCriatura(Estilo e, Personaje p, Perfil perfil, Criatura x) {
    final abierta = _abierto == 'c:${x.nombre}';
    final inv = perfil.puedeInvocar(x);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            setState(() => _abierto = abierta ? null : 'c:${x.nombre}'),
        child: Marco(
          e,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Emblema(e, Icons.pets, dibujo: _dibujoDe(x.tipo), size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(x.nombre, style: e.titulo(16.5)),
                        Text(
                          '${x.tipo} ${x.tamano.toLowerCase()}',
                          style: e.texto(14, c: e.suave, fs: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                  _mini(e, 'CA', x.ca),
                  const SizedBox(width: 6),
                  _mini(e, 'PG', x.pg),
                  const SizedBox(width: 6),
                  _mini(e, 'ND', x.desafio, acento: true),
                ],
              ),
              if (x.invocableCon.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final n in x.invocableCon)
                      Chapa(n, fuerte: inv.conjuro == n),
                  ],
                ),
              ],
              if (abierta) ...[
                const SizedBox(height: 8),
                Divisor(e),
                const SizedBox(height: 6),
                _bloqueDeCriatura(e, x),
                const SizedBox(height: 10),
                Boton(
                  inv.conjuro != null
                      ? 'Invocar con ${inv.conjuro}'
                      : 'Invocar para ${p.nombre}',
                  icono: Icons.auto_awesome,
                  on: inv.conjuro != null,
                  alTocar: () => _invocar(p, perfil, x),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _mini(Estilo e, String rotulo, String valor, {bool acento = false}) =>
      Column(
        children: [
          Text(rotulo, style: e.titulo(9.5, c: e.suave)),
          Text(
            valor.isEmpty ? '—' : valor,
            style: e.titulo(15, c: acento ? e.acento : e.tinta),
          ),
        ],
      );

  /// La ficha de la criatura como en el bestiario: atributos, rasgos y
  /// acciones, con los ataques listos para tirar.
  Widget _bloqueDeCriatura(Estilo e, Criatura x) {
    Widget linea(String k, String v) => v.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$k ',
                    style: e.texto(14.5, w: FontWeight.w700, c: e.acento),
                  ),
                  TextSpan(text: v, style: e.texto(14.5)),
                ],
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        linea(
          'Clase de Armadura',
          '${x.ca}${x.caNota.isEmpty ? '' : ' (${x.caNota})'}',
        ),
        linea('Puntos de golpe', '${x.pg} (${x.dadosPG})'),
        linea('Velocidad', x.velocidad),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final a in ['FUE', 'DES', 'CON', 'INT', 'SAB', 'CAR'])
              Expanded(
                child: Column(
                  children: [
                    Text(a, style: e.titulo(10.5, c: e.acento)),
                    Text(
                      conSigno(modificador(x.puntos(a))),
                      style: e.titulo(16),
                    ),
                    Text('${x.puntos(a)}', style: e.texto(12.5, c: e.suave)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        linea('Salvaciones', x.salvaciones),
        linea('Habilidades', x.habilidades),
        linea('Vulnerable a', x.vulnerabilidades),
        linea('Resistente a', x.resistencias),
        linea('Inmune a', x.inmunidades),
        linea('Inmune a estados', x.inmuneEstados),
        linea('Sentidos', x.sentidos),
        linea('Idiomas', x.idiomas),
        linea('Desafío', '${x.desafio}${x.px.isEmpty ? '' : ' (${x.px} PX)'}'),
        if (x.rasgos.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final r in x.rasgos.split('\n'))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _parrafo(e, r),
            ),
        ],
        if (x.acciones.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Acciones', style: e.titulo(14, c: e.acento)),
          const SizedBox(height: 4),
          for (final a in x.acciones)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _parrafo(e, '${a.nombre}. ${a.texto}'),
                  if (a.bonificador.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _botonesDeAtaque(e, a),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  /// «Nombre. Texto» con el nombre en negrita cursiva, como el bestiario.
  Widget _parrafo(Estilo e, String t) {
    final i = t.indexOf('. ');
    if (i < 0 || i > 70) return Text(t, style: e.texto(14.5));
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: t.substring(0, i + 1),
            style: e.texto(14.5, w: FontWeight.w700, fs: FontStyle.italic),
          ),
          TextSpan(text: t.substring(i + 1), style: e.texto(14.5)),
        ],
      ),
    );
  }

  Future<void> _invocar(Personaje p, Perfil perfil, Criatura x) async {
    final inv = perfil.puedeInvocar(x);
    final si = await _comprobar(
      titulo: 'Invocar ${x.nombre}',
      que:
          '${x.nombre} se queda con ${p.nombre} con sus ${x.pg} PG, '
          'arriba en Criaturas, con sus ataques a mano.',
      avisos: inv.avisos,
      boton: 'Invocar',
    );
    if (!si) return;
    partida.invocar(
      p.nombre,
      x.nombre,
      inv.conjuro ?? (x.invocableCon.firstOrNull ?? 'a mano'),
      int.tryParse(x.pg) ?? 1,
    );
    if (mounted) aviso(context, '${x.nombre} invocado.');
  }

  /// La hoja de antes de añadir: lo que se hace y, si las hay, las
  /// restricciones que no se cumplen. Devuelve si se sigue.
  Future<bool> _comprobar({
    required String titulo,
    required String que,
    required List<Aviso> avisos,
    required String boton,
    Widget? extra,
  }) async =>
      await hoja<bool>(
        context,
        titulo: titulo,
        builder: (context) {
          final e = Tema.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(que, style: e.texto(16.5)),
              const SizedBox(height: 10),
              if (avisos.isEmpty)
                Row(
                  children: [
                    Icon(Icons.verified_outlined, color: e.acento),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cumple las reglas.',
                        style: e.texto(16, w: FontWeight.w700),
                      ),
                    ),
                  ],
                )
              else
                for (final a in avisos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: e.acento,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(a.texto, style: e.texto(15.5))),
                      ],
                    ),
                  ),
              ?extra,
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Boton(
                      'Cancelar',
                      alTocar: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Boton(
                      avisos.isEmpty ? boton : '$boton igualmente',
                      on: true,
                      alTocar: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ) ??
      false;

  // --- Conjuros ------------------------------------------------------------------

  Widget _conjuros(Estilo e, Personaje p, Perfil perfil) {
    final clases = perfil.clases.map(paraBuscar).toSet();
    final lista =
        c.conjuros
            .where(
              (x) =>
                  _casa([x.nombre, x.nombreEN, x.escuela, x.tipoDano]) &&
                  (_nivel == null || x.nivel == _nivel) &&
                  (!_soloLosSuyos ||
                      partida.tieneConjuro(p.nombre, x.nombre)) &&
                  (!_soloSuClase ||
                      x.clases
                          .split(',')
                          .any((k) => clases.contains(paraBuscar(k.trim())))),
            )
            .toList()
          ..sort((a, b) {
            final n = a.nivel.compareTo(b.nivel);
            return n != 0
                ? n
                : paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre));
          });
    final enlaces = enlacesDeConjuros(partida, p.nombre, c);
    final pendientes = enlaces
        .where((x) => x.oficial != null && !x.yaEsta)
        .toList();
    final cabeza = <Widget>[
      if (pendientes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Marco(
            e,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${pendientes.length} conjuros de ${p.nombre} están en el '
                  'compendio oficial',
                  style: e.titulo(14.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Enlazarlos los cambia por la versión oficial (nombre, '
                  'ficha y texto) y así salen en «Los que tiene».',
                  style: e.texto(15, c: e.suave),
                ),
                const SizedBox(height: 10),
                Boton(
                  'Enlazar sus conjuros',
                  icono: Icons.link,
                  on: true,
                  alTocar: () => _enlazar(p, enlaces),
                ),
              ],
            ),
          ),
        ),
    ];
    if (lista.isEmpty) {
      return ListView(
        children: [...cabeza, _vacio(e, 'Ninguno con ese filtro.')],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: lista.length + cabeza.length,
      itemBuilder: (context, i) {
        if (i < cabeza.length) return cabeza[i];
        final x = lista[i - cabeza.length];
        final avisos = perfil.avisosDeConjuro(x);
        final loTiene = partida.tieneConjuro(p.nombre, x.nombre);
        final puede = avisos.isEmpty;
        return TarjetaConjuro(
          x,
          key: ValueKey('cj:${x.nombre}'),
          abierto: _abierto == 'cj:${x.nombre}',
          alTocar: () => setState(
            () => _abierto = _abierto == 'cj:${x.nombre}'
                ? null
                : 'cj:${x.nombre}',
          ),
          esquina: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                x.nivel == 0 ? 'Truco' : 'Nv ${x.nivel}',
                style: e.titulo(12.5, c: e.acento),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Icon(
                  loTiene
                      ? Icons.check_circle
                      : (puede ? Icons.check_circle_outline : Icons.block),
                  size: 19,
                  color: loTiene || puede ? e.acento : e.suave,
                ),
              ),
            ],
          ),
          botones: [
            Boton(
              loTiene ? 'Ya lo tiene' : 'Dárselo a ${p.nombre}',
              icono: loTiene ? Icons.check : Icons.add,
              on: !loTiene && puede,
              alTocar: loTiene
                  ? null
                  : () async {
                      final si = await _comprobar(
                        titulo: x.nombre,
                        que:
                            'Se copia a los conjuros de ${p.nombre}, con su '
                            'ficha entera.',
                        avisos: avisos,
                        boton: 'Dárselo',
                      );
                      if (!si) return;
                      partida.darConjuro(p.nombre, x);
                      if (context.mounted) {
                        aviso(context, '${x.nombre}: apuntado.');
                      }
                    },
            ),
          ],
        );
      },
    );
  }

  /// Enseña qué se enlaza con qué (y qué se queda como está) y lo hace.
  Future<void> _enlazar(Personaje p, List<Enlace> enlaces) async {
    final cambian = enlaces
        .where((x) => x.oficial != null && !x.yaEsta)
        .toList();
    final ya = enlaces.where((x) => x.yaEsta).length;
    final quedan = enlaces.where((x) => x.oficial == null).toList();
    final si = await hoja<bool>(
      context,
      titulo: 'Enlazar con el compendio',
      builder: (context) {
        final e = Tema.of(context);
        Widget fila(IconData i, String a, String b, {bool aviso = false}) =>
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(i, size: 19, color: aviso ? e.suave : e.acento),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: a, style: e.texto(15.5)),
                          TextSpan(
                            text: b,
                            style: e.texto(
                              15.5,
                              c: e.suave,
                              fs: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Se cambian por la versión oficial del SRD 5.1. Si los tenía '
              'preparados, siguen preparados.',
              style: e.texto(16),
            ),
            const SizedBox(height: 10),
            for (final x in cambian)
              fila(
                Icons.link,
                x.suyo.nombre,
                x.suyo.nombre == x.oficial!.nombre
                    ? '  (mismo nombre)'
                    : '  → ${x.oficial!.nombre}',
              ),
            if (quedan.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'No están en el compendio libre: se quedan como están',
                style: e.titulo(13, c: e.suave),
              ),
              const SizedBox(height: 4),
              for (final x in quedan)
                fila(Icons.remove, x.suyo.nombre, '', aviso: true),
            ],
            if (ya > 0) ...[
              const SizedBox(height: 6),
              Text(
                '$ya ya estaban enlazados.',
                style: e.texto(15, c: e.suave, fs: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Boton(
                    'Cancelar',
                    alTocar: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Boton(
                    'Enlazar ${cambian.length}',
                    on: true,
                    alTocar: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
    if (si != true) return;
    partida.enlazarConjuros([for (final x in cambian) (x.suyo, x.oficial!)]);
    if (mounted) aviso(context, '${cambian.length} conjuros enlazados.');
  }

  // --- Objetos mágicos -------------------------------------------------------------

  Widget _magicos(Estilo e, Personaje p, Perfil perfil) {
    final suyos = {for (final o in partida.objetosDe(p.nombre)) norm(o.nombre)};
    final lista = c.objetosMagicos
        .where(
          (x) =>
              _casa([x.nombre, x.tipo, x.subtipo, x.descripcion]) &&
              (_rareza == null || x.rareza == _rareza) &&
              (_categoria == null || x.tipo == _categoria) &&
              (!_soloSintonia || x.sintonizacion) &&
              (!_soloLosQueLleva || suyos.contains(norm(x.nombre))),
        )
        .toList();
    final enlaces = enlacesDeObjetos(partida, p.nombre, c);
    final pendientes = enlaces.where((x) => !x.yaEsta).toList();
    final cabeza = <Widget>[
      if (pendientes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Marco(
            e,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pendientes.length == 1
                      ? '1 objeto de ${p.nombre} está en el compendio oficial'
                      : '${pendientes.length} objetos de ${p.nombre} están en '
                            'el compendio oficial',
                  style: e.titulo(14.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Enlazarlos les pone el nombre y el texto del libro, y si '
                  'requieren sintonización. Lo tuyo se queda.',
                  style: e.texto(15, c: e.suave),
                ),
                const SizedBox(height: 10),
                Boton(
                  'Enlazar sus objetos',
                  icono: Icons.link,
                  on: true,
                  alTocar: () => _enlazarObjetos(p, pendientes),
                ),
              ],
            ),
          ),
        ),
    ];
    if (lista.isEmpty) {
      return ListView(
        children: [
          ...cabeza,
          _vacio(
            e,
            _soloLosQueLleva
                ? 'No lleva ninguno del compendio (o aún no están enlazados).'
                : 'Ninguno con ese filtro.',
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: lista.length + cabeza.length,
      itemBuilder: (context, i) {
        if (i < cabeza.length) return cabeza[i];
        final x = lista[i - cabeza.length];
        return _tarjetaMagico(e, p, perfil, x, suyos.contains(norm(x.nombre)));
      },
    );
  }

  Widget _tarjetaMagico(
    Estilo e,
    Personaje p,
    Perfil perfil,
    ObjetoMagico x,
    bool loLleva,
  ) {
    final clave = 'm:${x.nombre}';
    final abierta = _abierto == clave;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _abierto = abierta ? null : clave),
        child: Marco(
          e,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Emblema(
                    e,
                    Icons.auto_awesome,
                    dibujo: _dibujoDeMagico(x.tipo),
                    size: 42,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(x.nombre, style: e.titulo(16)),
                        Text(
                          x.tipo + (x.subtipo.isEmpty ? '' : ' (${x.subtipo})'),
                          maxLines: abierta ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: e.texto(14, c: e.suave, fs: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                  if (loLleva)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.check_circle,
                        size: 19,
                        color: e.acento,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Chapa(
                    x.rareza,
                    fuerte: x.rareza != 'Común' && x.rareza != 'Infrecuente',
                  ),
                  if (x.sintonizacion)
                    Chapa(
                      x.condicionSintonia.isEmpty
                          ? 'Sintonía'
                          : 'Sintonía ${x.condicionSintonia}',
                    ),
                ],
              ),
              if (abierta) ...[
                const SizedBox(height: 8),
                Divisor(e),
                const SizedBox(height: 6),
                for (final par in x.descripcion.split('\n'))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(par, style: e.texto(15)),
                  ),
                Text(
                  'SRD 5.1',
                  style: e.texto(13, c: e.suave, fs: FontStyle.italic),
                ),
                const SizedBox(height: 10),
                Boton(
                  loLleva ? 'Ya lo lleva' : 'A la mochila de ${p.nombre}',
                  icono: loLleva ? Icons.check : Icons.add,
                  on: !loLleva,
                  alTocar: loLleva ? null : () => _anadirMagico(p, perfil, x),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _anadirMagico(Personaje p, Perfil perfil, ObjetoMagico x) async {
    final si = await _comprobar(
      titulo: x.nombre,
      que:
          'Va a la mochila de ${p.nombre} con el texto del libro'
          '${x.sintonizacion ? ', marcado como «requiere vínculo»' : ''}.',
      avisos: perfil.avisosDeObjeto(x),
      boton: 'Añadir',
    );
    if (!si) return;
    partida.anadirObjeto(
      Objeto(
        personaje: p.nombre,
        nombre: x.nombre,
        tipo: x.tipoDeMochila,
        requiereVinculo: x.sintonizacion,
        descripcion: x.descripcion,
        etiquetas: [x.rareza.toLowerCase(), x.fuente].join(' · '),
      ),
    );
    if (mounted) aviso(context, '${x.nombre}: a la mochila.');
  }

  /// Enseña qué objetos suyos se enlazan con cuál (se puede quitar
  /// cualquiera) y lo hace.
  Future<void> _enlazarObjetos(Personaje p, List<EnlaceObjeto> enlaces) async {
    final elegidos = {for (final x in enlaces) x.suyo.id};
    final si = await hoja<bool>(
      context,
      titulo: 'Enlazar con el compendio',
      builder: (context) => StatefulBuilder(
        builder: (context, set) {
          final e = Tema.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cada uno toma el nombre y el texto del libro, y si requiere '
                'sintonización. Se queda con lo suyo: cantidad, equipado, '
                'vínculo y bonus; lo que tenía escrito va debajo. Quita los '
                'que no sean el mismo objeto.',
                style: e.texto(16),
              ),
              const SizedBox(height: 10),
              for (final x in enlaces)
                Interruptor(
                  x.suyo.nombre,
                  elegidos.contains(x.suyo.id),
                  (v) => set(
                    () => v
                        ? elegidos.add(x.suyo.id)
                        : elegidos.remove(x.suyo.id),
                  ),
                  detalle: x.suyo.nombre == x.oficial.nombre
                      ? '${x.oficial.rareza} · mismo nombre'
                      : '→ ${x.oficial.nombre} (${x.oficial.rareza.toLowerCase()})',
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Boton(
                      'Cancelar',
                      alTocar: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Boton(
                      'Enlazar ${elegidos.length}',
                      on: elegidos.isNotEmpty,
                      alTocar: elegidos.isEmpty
                          ? null
                          : () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    if (si != true) return;
    final pares = [
      for (final x in enlaces)
        if (elegidos.contains(x.suyo.id))
          (
            x.suyo,
            x.oficial.nombre,
            x.oficial.descripcion,
            x.oficial.sintonizacion,
          ),
    ];
    partida.enlazarObjetos(pares);
    if (mounted) {
      aviso(
        context,
        pares.length == 1
            ? '1 objeto enlazado.'
            : '${pares.length} objetos enlazados.',
      );
    }
  }

  // --- Armas y armaduras ---------------------------------------------------------

  Widget _armas(Estilo e, Personaje p, Perfil perfil) {
    final lista = c.armas
        .where(
          (x) =>
              _casa([x.nombre, x.propiedades, x.tipoDano]) &&
              (_categoria == null ||
                  x.categoria == _categoria ||
                  x.tipo == _categoria),
        )
        .toList();
    if (lista.isEmpty) return _vacio(e, 'Ninguna con ese filtro.');
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        for (final x in lista)
          _tarjetaEquipo(
            e,
            clave: 'a:${x.nombre}',
            dibujo: x.aDistancia ? 'lorc-high-shot' : 'lorc-broadsword',
            nombre: x.nombre,
            linea: '${x.categoria} · ${x.tipo.toLowerCase()}',
            grande: x.dano.isEmpty ? '—' : x.dano,
            chico: x.tipoDano,
            detalles: [
              if (x.versatil.isNotEmpty) ('Versátil', x.versatil),
              if (x.alcance.isNotEmpty) ('Alcance', x.alcance),
              if (x.propiedades.isNotEmpty) ('Propiedades', x.propiedades),
              ('Peso', x.peso),
              ('Precio', x.precio),
            ],
            competente: perfil.competenteCon(x),
            boton: 'A la mochila de ${p.nombre}',
            alAnadir: () => _anadirArma(p, perfil, x),
          ),
      ],
    );
  }

  Widget _armaduras(Estilo e, Personaje p, Perfil perfil) {
    final lista = c.armaduras
        .where(
          (x) =>
              _casa([x.nombre]) &&
              (_categoria == null || x.categoria == _categoria),
        )
        .toList();
    if (lista.isEmpty) return _vacio(e, 'Ninguna con ese filtro.');
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        for (final x in lista)
          _tarjetaEquipo(
            e,
            clave: 'ar:${x.nombre}',
            dibujo: x.categoria == 'Escudo'
                ? 'lorc-checked-shield'
                : 'lorc-breastplate',
            nombre: x.nombre,
            linea: x.categoria == 'Escudo'
                ? 'Escudo'
                : 'Armadura ${x.categoria.toLowerCase()}',
            grande: x.caEnTexto,
            chico: 'CA',
            detalles: [
              if (x.fuerzaMinima.isNotEmpty) ('Fuerza', x.fuerzaMinima),
              if (x.desventajaSigilo) ('Sigilo', 'desventaja'),
              ('Peso', x.peso),
              ('Precio', x.precio),
            ],
            competente: perfil.competenteConArmadura(x),
            boton: 'A la mochila de ${p.nombre}',
            alAnadir: () => _anadirArmadura(p, perfil, x),
          ),
      ],
    );
  }

  Widget _tarjetaEquipo(
    Estilo e, {
    required String clave,
    required String dibujo,
    required String nombre,
    required String linea,
    required String grande,
    required String chico,
    required List<(String, String)> detalles,
    required bool competente,
    required String boton,
    required VoidCallback alAnadir,
  }) {
    final abierta = _abierto == clave;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _abierto = abierta ? null : clave),
        child: Marco(
          e,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Emblema(e, Icons.pets, dibujo: dibujo, size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nombre, style: e.titulo(16.5)),
                        Text(
                          linea,
                          style: e.texto(14, c: e.suave, fs: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(grande, style: e.titulo(16)),
                      Text(chico, style: e.texto(13, c: e.suave)),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    competente ? Icons.check_circle_outline : Icons.block,
                    size: 19,
                    color: competente ? e.acento : e.suave,
                  ),
                ],
              ),
              if (abierta) ...[
                const SizedBox(height: 8),
                Divisor(e),
                const SizedBox(height: 6),
                for (final (k, v) in detalles)
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$k ',
                          style: e.texto(14.5, w: FontWeight.w700, c: e.acento),
                        ),
                        TextSpan(text: v, style: e.texto(14.5)),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Boton(boton, icono: Icons.add, on: true, alTocar: alAnadir),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _anadirArma(Personaje p, Perfil perfil, Arma x) async {
    var competente = perfil.competenteCon(x);
    var equipar = true;
    final si = await hoja<bool>(
      context,
      titulo: x.nombre,
      builder: (context) => StatefulBuilder(
        builder: (context, set) {
          final e = Tema.of(context);
          final bonus = perfil.bonusDeArma(x, competente: competente);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Va a la mochila de ${p.nombre} con su ataque y su daño, '
                'para tirarlos desde Objetos:',
                style: e.texto(16),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  bonus.isEmpty ? '—' : bonus,
                  style: e.titulo(26, c: e.acento),
                ),
              ),
              const SizedBox(height: 8),
              for (final a in perfil.avisosDeArma(x))
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: e.acento,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(a.texto, style: e.texto(15.5))),
                  ],
                ),
              const SizedBox(height: 6),
              Interruptor(
                'Competente',
                competente,
                (v) => set(() => competente = v),
                detalle: 'Suma la competencia al ataque.',
              ),
              Interruptor(
                'Equiparla ya',
                equipar,
                (v) => set(() => equipar = v),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Boton(
                      'Cancelar',
                      alTocar: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Boton(
                      'Añadir',
                      on: true,
                      alTocar: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    if (si != true) return;
    partida.anadirObjeto(
      Objeto(
        personaje: p.nombre,
        nombre: x.nombre,
        tipo: 'arma',
        equipado: equipar,
        bonus: perfil.bonusDeArma(x, competente: competente),
        descripcion: [
          '${x.dano} ${x.tipoDano}'.trim(),
          if (x.propiedades.isNotEmpty) x.propiedades,
        ].join(' · '),
        etiquetas: x.fuente,
      ),
    );
    if (mounted) aviso(context, '${x.nombre}: a la mochila.');
  }

  Future<void> _anadirArmadura(Personaje p, Perfil perfil, Armadura x) async {
    final si = await _comprobar(
      titulo: x.nombre,
      que: 'Va a la mochila de ${p.nombre} (CA ${x.caEnTexto}).',
      avisos: perfil.avisosDeArmadura(x),
      boton: 'Añadir',
    );
    if (!si) return;
    partida.anadirObjeto(
      Objeto(
        personaje: p.nombre,
        nombre: x.nombre,
        tipo: x.categoria == 'Escudo' ? 'escudo' : 'armadura',
        bonus: x.categoria == 'Escudo' ? '+2 CA' : 'CA ${x.caEnTexto}',
        descripcion: [
          if (x.fuerzaMinima.isNotEmpty) 'Fuerza ${x.fuerzaMinima}',
          if (x.desventajaSigilo) 'desventaja en Sigilo',
        ].join(' · '),
        etiquetas: x.fuente,
      ),
    );
    if (mounted) aviso(context, '${x.nombre}: a la mochila.');
  }
}

/// Un dibujo para cada tipo de criatura.
String _dibujoDe(String tipo) {
  final t = paraBuscar(tipo);
  if (t.startsWith('bestia') || t.startsWith('enjambre')) {
    return 'lorc-horse-head';
  }
  if (t.startsWith('dragon')) return 'lorc-fire-silhouette';
  if (t.startsWith('muerto')) return 'lorc-crowned-skull';
  if (t.startsWith('celestial')) return 'lorc-holy-symbol';
  if (t.startsWith('infernal')) return 'lorc-evil-book';
  if (t.startsWith('feer') || t.startsWith('fata')) return 'lorc-fairy-wand';
  if (t.startsWith('elemental')) return 'lorc-magic-swirl';
  if (t.startsWith('constructo')) return 'lorc-checked-shield';
  if (t.startsWith('planta')) return 'lorc-sprout';
  if (t.startsWith('humanoide')) return 'lorc-cowled';
  if (t.startsWith('gigante')) return 'lorc-battle-axe';
  if (t.startsWith('aberracion')) return 'lorc-third-eye';
  return 'lorc-crystal-ball';
}

/// Los tipos de objeto mágico para el filtro, con su rótulo.
const _tiposMagicos = [
  ('Objeto maravilloso', 'Maravillosos'),
  ('Anillo', 'Anillos'),
  ('Varita', 'Varitas'),
  ('Vara', 'Varas'),
  ('Bastón', 'Bastones'),
  ('Poción', 'Pociones'),
  ('Pergamino', 'Pergaminos'),
  ('Arma', 'Armas'),
  ('Armadura', 'Armaduras'),
];

/// Un dibujo para cada tipo de objeto mágico.
String _dibujoDeMagico(String tipo) => switch (tipo) {
  'Anillo' => 'lorc-gems',
  'Varita' => 'lorc-fairy-wand',
  'Vara' || 'Bastón' => 'lorc-wizard-staff',
  'Poción' => 'lorc-round-bottom-flask',
  'Pergamino' => 'lorc-scroll-unfurled',
  'Arma' => 'lorc-broadsword',
  'Armadura' => 'lorc-breastplate',
  _ => 'lorc-crystal-ball',
};
