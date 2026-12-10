import 'package:flutter/material.dart';

import 'adornos.dart';
import 'cabecera.dart';
import 'dados/tirada.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'datos/reglas.dart';
import 'estilo.dart';
import 'iconos.dart';
import 'ficha_adornos.dart';
import 'ficha_cabecera.dart';
import 'ficha_exportar.dart';
import 'piezas.dart';
import 'tirar.dart';

// La ficha del personaje. **No calcula nada**: cada dato es un texto y se
// enseña tal cual está escrito («15+1 capa» es una clase de armadura
// válida). Lo único que la app toca por su cuenta son los contadores que se
// mueven durante la partida: puntos de golpe, inspiración y salvaciones
// contra muerte.
//
// Va en cuatro pestañas, como la app web en el móvil: Combate, Atributos,
// Perfil y Rasgos.

const _ca = 'Clase de armadura';
const _cajasBasicas = ['Iniciativa', 'Velocidad', 'Dados de golpe'];
const _cajasAtributos = ['Bonificador por competencia', 'Percepción pasiva'];
const _atributos = [
  'Fuerza',
  'Destreza',
  'Constitución',
  'Inteligencia',
  'Sabiduría',
  'Carisma',
];

/// Los datos de combate que tienen su sitio fijo en la pestaña.
const _fijosDeCombate = [
  _ca,
  ..._cajasBasicas,
  ..._cajasAtributos,
  inspiracion,
  pgMaximos,
  pgActuales,
  pgTemporales,
  exitosMuerte,
  fallosMuerte,
];

/// Los bloques que ya tienen su sitio: el resto sale en «Rasgos».
const _bloquesColocados = [
  'Identidad',
  'Combate',
  'Atributos',
  'Tiradas de salvación',
  'Habilidades',
  'Ataques',
  'Conjuros',
  'Competencias e idiomas',
  'Personalidad',
  'Aspecto',
  'Rasgos y atributos',
];

/// «16 (+3)» → el modificador al centro y la puntuación en la plaquita.
/// Cualquier otra cosa se enseña entera: no se interpreta.
(String, String) partirAtributo(String valor) {
  final m = RegExp(r'^\s*(\d+)\s*\(\s*([+\-−]?\d+)\s*\)\s*$').firstMatch(valor);
  if (m != null) return (m.group(2)!, m.group(1)!);
  return (valor.isEmpty ? '—' : valor, '');
}

class FichaPage extends StatefulWidget {
  const FichaPage({
    super.key,
    required this.partida,
    required this.engranaje,
    this.alTirar,
  });

  final Partida partida;
  final Widget engranaje;

  /// Tirar los dados desde la ficha: se le pasa la tirada y la sección
  /// Dados se encarga. Sin esto, no salen los dados junto a las tiradas.
  final ValueChanged<Formula>? alTirar;

  @override
  State<FichaPage> createState() => _FichaPageState();
}

class _FichaPageState extends State<FichaPage> {
  int _pestana = 0;
  String? _abierto;

  Partida get partida => widget.partida;

  static const _pestanas = ['Combate', 'Atributos', 'Perfil', 'Rasgos'];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partida,
    builder: (context, _) {
      final e = Tema.of(context);
      final p = partida.actual;
      if (p == null) {
        return SinPersonajes(
          titulo: 'Ficha',
          icono: Icons.assignment_ind_outlined,
          partida: partida,
          engranaje: widget.engranaje,
        );
      }
      final filas = partida.fichaDe(p.nombre);
      List<DatoFicha> bloque(String nombre) =>
          filas.where((f) => norm(f.bloque) == norm(nombre)).toList();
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
                    tooltip: 'Ficha en PDF',
                    onPressed: () => menuPdf(context, partida, p),
                    icon: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: e.suave,
                      size: 26,
                    ),
                  ),
                  widget.engranaje,
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < _pestanas.length; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: Pestana(
                        _pestanas[i],
                        on: _pestana == i,
                        alTocar: () => setState(() => _pestana = i),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  key: PageStorageKey('ficha$_pestana'),
                  padding: const EdgeInsets.only(bottom: 96),
                  children: switch (_pestana) {
                    0 => _combate(e, p, filas, bloque),
                    1 => _atributosYTiradas(e, p, bloque),
                    2 => _perfil(e, p, bloque),
                    _ => _rasgos(e, p, filas, bloque),
                  },
                ),
              ),
            ],
          ),
          // En Atributos todo es fijo (se toca para cambiarlo): sin «+».
          if (_pestana != 1)
            BotonAnadir(
              'Añadir dato',
              alTocar: () => _pestana == 0
                  ? _anadirEnCombate(p)
                  : _editar(
                      p,
                      bloque: _pestana == 2
                          ? 'Identidad'
                          : 'Rasgos y atributos',
                    ),
            ),
        ],
      );
    },
  );

  // --- Combate --------------------------------------------------------------

  /// Combate, en una pantalla (lo pidió el usuario: «que se vea todo de
  /// golpe»): lo de la pelea, armadura incluida. La magia (clase
  /// lanzadora, aptitud, CD, ataque…) está arriba en Conjuros.
  List<Widget> _combate(
    Estilo e,
    Personaje p,
    List<DatoFicha> filas,
    List<DatoFicha> Function(String) bloque,
  ) {
    final fijos = _fijosDeCombate.map(norm).toSet();
    final resto = bloque('Combate')
        .where((f) => !fijos.contains(norm(f.campo)))
        .toList();
    final ataques = bloque('Ataques');
    return [
      if (filas.isEmpty) ...[
        Text(
          'Ficha en blanco: tráela del PDF (botón de arriba) o toca cualquier '
          'casilla para rellenarla.',
          textAlign: TextAlign.center,
          style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
        ),
        const SizedBox(height: 6),
      ],
      Row(
        children: [
          _escudoDeCA(e, p),
          const SizedBox(width: 8),
          Expanded(child: _puntosDeGolpe(e, p)),
        ],
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          for (final campo in _cajasBasicas) ...[
            if (campo != _cajasBasicas.first) const SizedBox(width: 6),
            Expanded(child: _caja(e, p, 'Combate', campo)),
          ],
        ],
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Expanded(child: _contador(e, p, pgTemporales, 'Temporales')),
          const SizedBox(width: 6),
          Expanded(child: _contador(e, p, inspiracion, 'Inspiración')),
        ],
      ),
      const SizedBox(height: 6),
      _muerte(e, p),
      if (ataques.isNotEmpty) ...[
        const SizedBox(height: 6),
        _lineas(e, p, 'Ataques', ataques),
      ],
      // La armadura, a la vista: importa en la pelea (lo pidió el usuario).
      if (resto.isNotEmpty) ...[
        const SizedBox(height: 6),
        _lineas(e, p, 'Armadura y demás', resto),
      ],
    ];
  }

  /// Un botón que abre una lista de la ficha en una hoja (lo que no cabe
  /// en la pantalla).
  Widget _verMas(Estilo e, Personaje p, String titulo, List<DatoFicha> filas) =>
      Boton(
        '$titulo (${filas.length})',
        icono: Icons.unfold_more,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        alTocar: () => hoja<void>(
          context,
          titulo: titulo,
          builder: (context) => ListenableBuilder(
            listenable: partida,
            builder: (context, _) => _lista(
              Tema.of(context),
              p,
              titulo,
              partida
                  .fichaDe(p.nombre)
                  .where((f) => filas.any((x) => x.id == f.id))
                  .toList(),
            ),
          ),
        ),
      );

  /// Los ataques o la armadura, una línea fina cada uno (tocar, para
  /// cambiarlo).
  Widget _lineas(Estilo e, Personaje p, String titulo, List<DatoFicha> filas) =>
      Marco(
        e,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: e.titulo(12.5)),
            for (final f in filas)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _editar(p, linea: f),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${f.campo}  ',
                          style: e.texto(13.5, c: e.suave),
                        ),
                        TextSpan(
                          text: f.valor.isEmpty ? '—' : f.valor,
                          style: e.texto(15, w: FontWeight.w700),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
      );

  /// «15+1 capa»: el 16 grande y «15 +1 capa» pequeño debajo.
  List<Widget> _numeroDeEscudo(Estilo e, String valor) {
    final n = numeroConExtras(valor);
    if (n == null || n.extra.isEmpty) {
      return [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            valor.isEmpty ? '—' : valor,
            maxLines: 1,
            style: e.titulo(valor.length > 3 ? 19 : 27),
          ),
        ),
      ];
    }
    return [
      Text('${n.total}', style: e.titulo(25)),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '${n.base} ${n.extra}',
          maxLines: 1,
          style: e.texto(11, c: e.suave, fs: FontStyle.italic),
        ),
      ),
    ];
  }

  Widget _escudoDeCA(Estilo e, Personaje p) {
    final valor = partida.dato(p.nombre, _ca);
    return Semantics(
      button: true,
      label: 'Clase de armadura: ${valor.isEmpty ? 'sin apuntar' : valor}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _editar(p, bloque: 'Combate', campo: _ca),
        child: Escudo(
          e,
          size: 84,
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ..._numeroDeEscudo(e, valor),
                Text('CA', style: e.titulo(10.5, c: e.suave)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Los puntos de golpe: el corazón con lo que le queda y − y + a los
  /// lados (te pegan, bajas; te curan, subes). Tocar el corazón deja meter
  /// un golpe o una cura de varios puntos de una vez.
  Widget _puntosDeGolpe(Estilo e, Personaje p) {
    final max = partida.dato(p.nombre, pgMaximos);
    final ahora = partida.dato(p.nombre, pgActuales);
    final visto = ahora.isNotEmpty ? ahora : max;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _masMenos(
              e,
              '−',
              'Quitar un punto de golpe',
              () => partida.sumarContador(p.nombre, pgActuales, -1),
            ),
            const SizedBox(width: 4),
            Semantics(
              button: true,
              label:
                  'Puntos de golpe: ${visto.isEmpty ? 'sin apuntar' : visto}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _golpe(p),
                child: ExcludeSemantics(
                  child: CorazonVivo(
                    e,
                    size: 74,
                    texto: visto.isEmpty ? '—' : visto,
                    valor: visto.isEmpty ? null : Partida.numeroDe(visto),
                    nivel: _vida(max, visto),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            _masMenos(
              e,
              '+',
              'Sumar un punto de golpe',
              () => partida.sumarContador(p.nombre, pgActuales, 1),
            ),
          ],
        ),
        const SizedBox(height: 2),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _editar(p, bloque: 'Combate', campo: pgMaximos),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
            child: Text(
              max.isEmpty
                  ? 'Puntos de golpe · máximos sin apuntar'
                  : 'de $max puntos de golpe',
              textAlign: TextAlign.center,
              style: e.titulo(10.5, c: e.suave),
            ),
          ),
        ),
      ],
    );
  }

  /// Cuánta vida le queda, de 0 a 1, para pintar el corazón. Si no se
  /// sabe (sin máximos, o sin números), el corazón sale entero.
  static double _vida(String max, String ahora) {
    final tope = Partida.numeroDe(max);
    if (tope <= 0 || ahora.isEmpty) return 1;
    return (Partida.numeroDe(ahora) / tope).clamp(0.0, 1.0);
  }

  /// Tirar un d20 con lo que tenga escrito una salvación o una habilidad:
  /// el número grande más lo que sumen los extras («+6» y «+1 capa» → +7).
  Future<void> _tirarDado(Tirada t) async {
    final v = t.valor;
    final tirada = await elegirTirada(
      context,
      que: sinAtributo(t.nombre),
      mod: (v ?? 0) + sumaDeExtras(t.extra),
      detalle: [
        if (v != null) conSigno(v),
        if (t.extra.isNotEmpty) t.extra,
      ].join(' · '),
    );
    if (tirada != null) widget.alTirar?.call(tirada);
  }

  Widget _masMenos(
    Estilo e,
    String signo,
    String rotulo,
    VoidCallback alTocar,
  ) => Semantics(
    button: true,
    label: rotulo,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: alTocar,
      child: Placa(
        e,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        child: ExcludeSemantics(child: Text(signo, style: e.titulo(19))),
      ),
    ),
  );

  /// Un golpe o una cura de varios puntos.
  Future<void> _golpe(Personaje p) async {
    final cuanto = TextEditingController();
    await hoja<void>(
      context,
      titulo: 'Puntos de golpe',
      builder: (context) {
        void hacer(int signo) {
          final n = int.tryParse(cuanto.text) ?? 0;
          if (n > 0) {
            if (signo == 0) {
              partida.ponerContador(p.nombre, pgActuales, n);
            } else {
              partida.sumarContador(p.nombre, pgActuales, signo * n);
            }
          }
          Navigator.of(context).pop();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Campo('¿Cuántos puntos?', cuanto, numero: true, foco: true),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Boton(
                    'Daño',
                    icono: Icons.remove,
                    alTocar: () => hacer(-1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Boton(
                    'Cura',
                    icono: Icons.add,
                    on: true,
                    alTocar: () => hacer(1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Boton('Dejarlos en esa cifra', alTocar: () => hacer(0)),
          ],
        );
      },
    );
    cuanto.dispose();
  }

  /// Una casilla: el valor grande y debajo cómo se llama.
  Widget _caja(
    Estilo e,
    Personaje p,
    String bloque,
    String campo, {
    String? rotulo,
  }) {
    final escrito =
        partida.lineaFicha(p.nombre, campo, bloque: bloque)?.valor ?? '';
    // Las casillas con cuenta (iniciativa, competencia, percepción pasiva):
    // sin nada escrito, sale la cuenta; si lo escrito no cuadra, se avisa.
    final cuenta = Reglas(partida, p.nombre).cuentaDe(campo);
    final conSignoSiempre =
        campo != 'Percepción pasiva' && campo != 'CD de salvación de conjuros';
    final textoCuenta = cuenta == null
        ? ''
        : (conSignoSiempre ? conSigno(cuenta) : '$cuenta');
    final valor = escrito.isEmpty ? textoCuenta : escrito;
    final noCuadra =
        cuenta != null &&
        escrito.isNotEmpty &&
        RegExp(r'^\s*[+\-−]?\d+\s*$').hasMatch(escrito) &&
        Partida.numeroDe(escrito) != cuenta;
    return Semantics(
      button: true,
      label: '$campo: ${valor.isEmpty ? 'sin apuntar' : valor}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _editar(p, bloque: bloque, campo: campo),
        child: Placa(
          e,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: ExcludeSemantics(
            child: SizedBox(
              height: 40,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      valor.isEmpty ? '—' : valor,
                      maxLines: 1,
                      style: e.titulo(19),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      noCuadra
                          ? 'La cuenta da $textoCuenta'
                          : (rotulo ?? campo),
                      maxLines: 1,
                      style: e.titulo(9.5, c: noCuadra ? e.acento : e.suave),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Un contador con − y +: los temporales y la inspiración.
  Widget _contador(Estilo e, Personaje p, String campo, String rotulo) {
    final valor =
        partida.lineaFicha(p.nombre, campo, bloque: 'Combate')?.valor ?? '';
    Widget boton(String signo, int d) => Semantics(
      button: true,
      label: '$rotulo ${d > 0 ? 'más' : 'menos'} uno',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => partida.sumarContador(p.nombre, campo, d),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
          child: ExcludeSemantics(
            child: Text(signo, style: e.titulo(19, c: e.acento)),
          ),
        ),
      ),
    );
    return Placa(
      e,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Row(
        children: [
          boton('−', -1),
          Expanded(
            child: Semantics(
              button: true,
              label: '$rotulo: ${valor.isEmpty ? '0' : valor}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _editar(p, bloque: 'Combate', campo: campo),
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          valor.isEmpty ? '0' : valor,
                          maxLines: 1,
                          style: e.titulo(19),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          rotulo,
                          maxLines: 1,
                          style: e.titulo(9.5, c: e.suave),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          boton('+', 1),
        ],
      ),
    );
  }

  /// Las salvaciones contra muerte: tres corazones y tres calaveras. Tocar
  /// la que ya está encendida la apaga.
  Widget _muerte(Estilo e, Personaje p) {
    Widget lado(String campo, String rotulo, bool exito) {
      final n = partida.contador(p.nombre, campo).clamp(0, 3);
      return Column(
        children: [
          Text(rotulo, style: e.titulo(9.5, c: e.suave)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 3; i++)
                Semantics(
                  button: true,
                  label: '$rotulo contra muerte: $i',
                  selected: i <= n,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => partida.ponerContador(
                      p.nombre,
                      campo,
                      n == i ? i - 1 : i,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: exito
                          ? Corazon(e, size: 23, lleno: i <= n)
                          : Calavera(e, size: 23, llena: i <= n),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    // En una línea: el rótulo, los tres corazones y las tres calaveras.
    return Marco(
      e,
      padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Salvaciones\ncontra muerte',
              style: e.titulo(11.5, c: e.suave),
            ),
          ),
          lado(exitosMuerte, 'Éxitos', true),
          Container(
            width: 1,
            height: 34,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: e.borde.withValues(alpha: 0.5),
          ),
          lado(fallosMuerte, 'Fallos', false),
        ],
      ),
    );
  }

  // --- Atributos ------------------------------------------------------------

  List<Widget> _atributosYTiradas(
    Estilo e,
    Personaje p,
    List<DatoFicha> Function(String) bloque,
  ) {
    final reglas = Reglas(partida, p.nombre);
    final seis = _atributos.map(norm).toList();
    final otros = bloque('Atributos')
        .where((f) => !seis.contains(norm(f.campo)))
        .toList();
    // Las 18 de la hoja siempre; las que se hayan apuntado con otro nombre,
    // al final.
    final claves = habilidadesDeLaHoja.map((h) => claveHabilidad(h.$1)).toSet();
    final sueltas = bloque('Habilidades')
        .where((f) => !claves.contains(claveHabilidad(f.campo)))
        .toList();
    Widget medallon(String campo) {
      final valor =
          partida.lineaFicha(p.nombre, campo, bloque: 'Atributos')?.valor ?? '';
      final puntos = reglas.puntuacion(campo);
      final mod = reglas.mod(campo);
      // Con puntuación, el modificador sale de la cuenta; si no, lo escrito.
      final (grande, chico) = mod == null
          ? partirAtributo(valor)
          : (conSigno(mod), '$puntos');
      // Los seis en una fila: el medallón se encoge al hueco.
      return Expanded(
        child: Semantics(
          button: true,
          label: '$campo: ${valor.isEmpty ? 'sin apuntar' : valor}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _editar(p, bloque: 'Atributos', campo: campo),
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Medallon(
                  e,
                  rotulo: _abreviatura(campo),
                  grande: grande,
                  chico: chico,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // En una pantalla (lo pidió el usuario): los seis medallones en una
    // fila y salvaciones y habilidades en dos columnas. Tocar una la
    // cambia; su dado la tira.
    return [
      Row(children: [for (final a in _atributos) medallon(a)]),
      const SizedBox(height: 6),
      Row(
        children: [
          for (final (campo, rotulo) in const [
            ('Bonificador por competencia', 'Competencia'),
            ('Percepción pasiva', 'Percepción pasiva'),
          ]) ...[
            if (rotulo != 'Competencia') const SizedBox(width: 6),
            Expanded(child: _caja(e, p, 'Combate', campo, rotulo: rotulo)),
          ],
        ],
      ),
      const SizedBox(height: 6),
      _tiradas(e, p, 'Tiradas de salvación', [
        for (final (c, _) in caracteristicas) reglas.salvacion(c),
      ]),
      const SizedBox(height: 6),
      _tiradas(e, p, 'Habilidades', [
        for (final (h, _) in habilidadesDeLaHoja) reglas.habilidad(h),
      ]),
      if (sueltas.isNotEmpty || otros.isNotEmpty) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            if (otros.isNotEmpty)
              Expanded(child: _verMas(e, p, 'Más atributos', otros)),
            if (otros.isNotEmpty && sueltas.isNotEmpty)
              const SizedBox(width: 6),
            if (sueltas.isNotEmpty)
              Expanded(child: _verMas(e, p, 'Otras habilidades', sueltas)),
          ],
        ),
      ],
      const SizedBox(height: 5),
      Text(
        reglas.competencia == null
            ? 'Pon el nivel en «Clase y nivel» (Perfil) para sumar la '
                  'competencia. Toca para cambiar; el dado tira.'
            : 'Toca para cambiar; el dado tira. En rojo, lo que se suma '
                  'aparte.',
        textAlign: TextAlign.center,
        style: e.texto(13, c: e.suave, fs: FontStyle.italic),
      ),
    ];
  }

  /// Salvaciones o habilidades en dos columnas (la mitad en cada una, de
  /// arriba abajo, en el orden de la hoja).
  Widget _tiradas(Estilo e, Personaje p, String titulo, List<Tirada> filas) {
    final mitad = (filas.length + 1) ~/ 2;
    Widget celda(Tirada? t) =>
        t == null ? const SizedBox.shrink() : _tiradaCompacta(e, p, titulo, t);
    return Marco(
      e,
      padding: const EdgeInsets.fromLTRB(11, 7, 11, 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: e.titulo(12.5)),
          const SizedBox(height: 2),
          for (var i = 0; i < mitad; i++)
            Row(
              children: [
                Expanded(child: celda(filas[i])),
                const SizedBox(width: 10),
                Expanded(
                  child: celda(
                    i + mitad < filas.length ? filas[i + mitad] : null,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// Una salvación o una habilidad en una línea fina: la casilla de
  /// competencia, el número, el nombre y, en rojo, lo que suman los extras.
  /// Tocarla la cambia; el dado de al lado la tira.
  Widget _tiradaCompacta(Estilo e, Personaje p, String titulo, Tirada t) {
    final v = t.valor;
    final extra = sumaDeExtras(t.extra);
    // Tocar la fila la cambia; el dado de la derecha la tira (como antes).
    final fila = Semantics(
      button: true,
      label: 'Cambiar ${t.nombre}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _editarTirada(p, titulo, t),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 3.5),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: e.borde.withValues(alpha: 0.25)),
            ),
          ),
          child: ExcludeSemantics(
            child: Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: t.pericia ? e.acento : e.tinta,
                      width: t.pericia ? 1.8 : 1.1,
                    ),
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: t.competente
                      ? ColoredBox(color: t.pericia ? e.acento : e.tinta)
                      : null,
                ),
                const SizedBox(width: 5),
                SizedBox(
                  width: 27,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      v == null ? '—' : conSigno(v),
                      maxLines: 1,
                      style: e.titulo(14.5, w: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    sinAtributo(t.nombre),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: e.texto(14, c: t.noCuadra ? e.acento : e.tinta),
                  ),
                ),
                if (extra != 0)
                  Text(
                    conSigno(extra),
                    style: e.texto(12.5, c: e.acento, w: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (widget.alTirar == null) return fila;
    return Row(
      children: [
        Expanded(child: fila),
        Semantics(
          button: true,
          label: 'Tirar ${t.nombre}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _tirarDado(t),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 3, 0, 3),
              child: IconoRol(
                'delapouite-rolling-dices',
                color: e.acento,
                size: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Cambiar una salvación o habilidad: competencia, pericia, extras y,
  /// si se quiere, fijar el número a mano.
  Future<void> _editarTirada(Personaje p, String bloque, Tirada t) =>
      hoja<void>(
        context,
        titulo: sinAtributo(t.nombre),
        builder: (context) => _FormTirada(
          partida: partida,
          personaje: p.nombre,
          bloque: bloque,
          tirada: t,
        ),
      );

  // --- Perfil y rasgos ------------------------------------------------------

  List<Widget> _perfil(
    Estilo e,
    Personaje p,
    List<DatoFicha> Function(String) bloque,
  ) {
    final partes = [
      for (final b in const [
        'Identidad',
        'Aspecto',
        'Personalidad',
        'Competencias e idiomas',
      ])
        if (bloque(b).isNotEmpty) _lista(e, p, b, bloque(b)),
    ];
    if (partes.isEmpty) {
      return [
        Text(
          'Aquí va quién es: raza, clase, trasfondo, aspecto, personalidad, '
          'idiomas… Se añade con el botón de abajo.',
          textAlign: TextAlign.center,
          style: e.texto(15.5, c: e.suave, fs: FontStyle.italic),
        ),
      ];
    }
    return [
      for (final parte in partes) ...[parte, const SizedBox(height: 10)],
    ];
  }

  List<Widget> _rasgos(
    Estilo e,
    Personaje p,
    List<DatoFicha> filas,
    List<DatoFicha> Function(String) bloque,
  ) {
    final rasgos = bloque('Rasgos y atributos');
    final colocados = _bloquesColocados.map(norm).toSet();
    // Lo demás (Historia, Otros y los bloques que se invente el jugador),
    // cada uno con su nombre y en el orden en que aparecen.
    final sueltos = <String, List<DatoFicha>>{};
    for (final f in filas) {
      if (!colocados.contains(norm(f.bloque))) {
        sueltos.putIfAbsent(f.bloque, () => []).add(f);
      }
    }
    if (rasgos.isEmpty && sueltos.isEmpty) {
      return [
        Text(
          'Aquí van los rasgos de su raza y de su clase, las dotes y lo que '
          'no tenga otro sitio. Se añade con el botón de abajo.',
          textAlign: TextAlign.center,
          style: e.texto(15.5, c: e.suave, fs: FontStyle.italic),
        ),
      ];
    }
    return [
      for (final f in rasgos) _rasgo(e, p, f),
      for (final s in sueltos.entries) ...[
        _lista(e, p, s.key, s.value),
        const SizedBox(height: 10),
      ],
    ];
  }

  /// Un rasgo: su nombre y el texto, que se despliega al tocarlo.
  Widget _rasgo(Estilo e, Personaje p, DatoFicha f) {
    final abierto = _abierto == f.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _abierto = abierto ? null : f.id),
        child: Marco(
          e,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(f.campo, style: e.titulo(15)),
              if (f.valor.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  abierto ? f.valor : f.valor.replaceAll(RegExp(r'\s+'), ' '),
                  maxLines: abierto ? null : 2,
                  overflow: abierto ? null : TextOverflow.ellipsis,
                  style: e.texto(16, c: abierto ? e.tinta : e.suave),
                ),
              ],
              if (abierto) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Boton(
                    'Editar',
                    icono: Icons.edit_outlined,
                    alTocar: () => _editar(p, linea: f),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Un bloque como lista: lo corto en una línea (nombre a la izquierda y
  /// valor a la derecha) y lo largo con el nombre encima.
  Widget _lista(Estilo e, Personaje p, String titulo, List<DatoFicha> filas) =>
      Marco(
        e,
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: e.titulo(13.5)),
            const SizedBox(height: 6),
            for (final f in filas)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _editar(p, linea: f),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: e.borde.withValues(alpha: 0.28)),
                    ),
                  ),
                  child: f.valor.length > 24 || f.valor.contains('\n')
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.campo, style: e.titulo(11.5, c: e.suave)),
                            const SizedBox(height: 2),
                            Text(f.valor, style: e.texto(16)),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                f.campo,
                                style: e.texto(15.5, c: e.suave),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                f.valor.isEmpty ? '—' : f.valor,
                                textAlign: TextAlign.right,
                                style: e.texto(16, w: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        ),
      );

  // --- Editar ---------------------------------------------------------------

  /// Corregir una línea, rellenar una casilla fija ([campo] con su
  /// [bloque]) o añadir un dato nuevo (sin [linea] ni [campo]).
  /// El «+» de Combate: ¿un ataque o algo de la armadura?
  Future<void> _anadirEnCombate(Personaje p) async {
    final bloque = await hoja<String>(
      context,
      titulo: 'Añadir en Combate',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Boton(
            'Un ataque',
            icono: Icons.gps_fixed,
            on: true,
            alTocar: () => Navigator.of(context).pop('Ataques'),
          ),
          const SizedBox(height: 8),
          Boton(
            'Algo de la armadura',
            icono: Icons.shield_outlined,
            alTocar: () => Navigator.of(context).pop('Combate'),
          ),
        ],
      ),
    );
    if (bloque != null && mounted) await _editar(p, bloque: bloque);
  }

  Future<void> _editar(
    Personaje p, {
    DatoFicha? linea,
    String bloque = 'Otros',
    String? campo,
  }) {
    final suya =
        linea ??
        (campo == null
            ? null
            : partida.lineaFicha(p.nombre, campo, bloque: bloque));
    return hoja<void>(
      context,
      titulo: campo ?? linea?.campo ?? 'Dato nuevo',
      builder: (context) => _FormDato(
        partida: partida,
        personaje: p.nombre,
        linea: suya,
        bloque: suya?.bloque ?? bloque,
        campo: campo,
      ),
    );
  }
}

class _FormDato extends StatefulWidget {
  const _FormDato({
    required this.partida,
    required this.personaje,
    required this.linea,
    required this.bloque,
    required this.campo,
  });

  final Partida partida;
  final String personaje;
  final DatoFicha? linea;
  final String bloque;

  /// Si se da, es una casilla fija: ya sabe cómo se llama y dónde va, y
  /// solo se pide el valor.
  final String? campo;

  @override
  State<_FormDato> createState() => _FormDatoState();
}

class _FormDatoState extends State<_FormDato> {
  late final _campo = TextEditingController(
    text: widget.campo ?? widget.linea?.campo ?? '',
  );
  late final _valor = TextEditingController(text: widget.linea?.valor ?? '');
  late String _bloque = widget.bloque;
  String _error = '';

  bool get _fija => widget.campo != null;

  bool get _esTirada =>
      const ['tiradasdesalvacion', 'habilidades'].contains(norm(_bloque));

  @override
  void dispose() {
    _campo.dispose();
    _valor.dispose();
    super.dispose();
  }

  void _guardar() {
    final campo = _campo.text.trim();
    if (campo.isEmpty) {
      return setState(() => _error = 'Dile cómo se llama el dato.');
    }
    widget.partida.ponerDato(
      widget.personaje,
      _bloque,
      campo,
      _valor.text,
      linea: widget.linea,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final largo = !_fija || (widget.linea?.valor.length ?? 0) > 30;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_fija) ...[
          Campo('Cómo se llama', _campo, foco: widget.linea == null),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_error, style: e.texto(15, c: e.acento)),
            ),
          const SizedBox(height: 12),
        ],
        Campo(
          _fija ? '' : 'Valor',
          _valor,
          lineas: largo ? 3 : 1,
          foco: _fija,
          pista: _esTirada
              ? '+6; competente; +1 capa'
              : 'Tal cual lo apuntarías: la app no calcula nada',
          mayusculas: TextCapitalization.none,
        ),
        if (_esTirada)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Tres cosas separadas por punto y coma: el número sale '
              'grande, «competente» marca la casilla y lo demás («+1 capa») '
              'sale aparte.',
              style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
            ),
          ),
        if (!_fija) ...[
          const SizedBox(height: 12),
          const Rotulo('En qué parte de la ficha'),
          Opciones<String>(
            valores: {
              for (final b in bloquesDeFicha) b: b,
              if (!bloquesDeFicha.contains(_bloque)) _bloque: _bloque,
            },
            elegido: _bloque,
            alElegir: (b) => setState(() => _bloque = b),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            if (widget.linea != null && !_fija) ...[
              Boton(
                '',
                icono: Icons.delete_outline,
                alTocar: () async {
                  final linea = widget.linea!;
                  if (await confirmar(
                    context,
                    'Se borra «${linea.campo}» de la ficha.',
                    si: 'Borrar',
                  )) {
                    widget.partida.borrarDato(linea);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
              ),
              const SizedBox(width: 8),
            ],
            Expanded(child: Boton('Guardar', on: true, alTocar: _guardar)),
          ],
        ),
      ],
    );
  }
}

/// Cambiar una salvación o habilidad: sin competencia, competente o con
/// pericia; los extras que se suman aparte («+1 capa»); y, si hace falta,
/// fijar el número a mano (entonces manda lo escrito, no la cuenta).
class _FormTirada extends StatefulWidget {
  const _FormTirada({
    required this.partida,
    required this.personaje,
    required this.bloque,
    required this.tirada,
  });

  final Partida partida;
  final String personaje;
  final String bloque;
  final Tirada tirada;

  @override
  State<_FormTirada> createState() => _FormTiradaState();
}

class _FormTiradaState extends State<_FormTirada> {
  late int _nivel; // 0 nada, 1 competente, 2 pericia
  late bool _fija;
  late final TextEditingController _extra;
  late final TextEditingController _mano;

  Tirada get t => widget.tirada;

  @override
  void initState() {
    super.initState();
    _nivel = t.pericia ? 2 : (t.competente ? 1 : 0);
    _fija = t.fija;
    _extra = TextEditingController(text: t.extra);
    _mano = TextEditingController(
      text: t.valor == null ? '' : conSigno(t.valor!),
    );
  }

  @override
  void dispose() {
    _extra.dispose();
    _mano.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final reglas = Reglas(widget.partida, widget.personaje);
    final mod = reglas.mod(t.caracteristica);
    final comp = reglas.competencia;
    final cuenta = mod == null ? null : mod + (comp ?? 0) * _nivel;
    final explicacion = mod == null
        ? 'Falta la puntuación de ${t.caracteristica}: apúntala en su '
              'medallón y la cuenta saldrá sola.'
        : _cuentaEnTexto([
            '${t.caracteristica} ${conSigno(mod)}',
            if (_nivel > 0)
              '${_nivel == 2 ? 'competencia ×2' : 'competencia'} '
                  '${comp == null ? '(sin nivel)' : conSigno(comp * _nivel)}',
          ], cuenta!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(explicacion, style: e.texto(16.5)),
        const SizedBox(height: 12),
        Opciones<int>(
          valores: const {0: 'Sin competencia', 1: 'Competente', 2: 'Pericia'},
          elegido: _nivel,
          alElegir: (v) => setState(() => _nivel = v),
        ),
        const SizedBox(height: 12),
        Campo('Extras (se suman al tirar)', _extra, pista: '+1 capa'),
        const SizedBox(height: 10),
        Interruptor(
          'Fijar el número a mano',
          _fija,
          (v) => setState(() => _fija = v),
          detalle:
              'Para cuando la cuenta no sirve. Entonces manda lo que '
              'escribas.',
        ),
        if (_fija) ...[
          const SizedBox(height: 8),
          Campo('Número', _mano, pista: '+5'),
        ],
        const SizedBox(height: 16),
        Boton(
          'Guardar',
          on: true,
          alTocar: () {
            final fijo = _fija
                ? Partida.numeroDe(_mano.text)
                : (cuenta ??
                      (t.escrito.isEmpty ? null : Partida.numeroDe(t.escrito)));
            final nueva = Tirada(
              nombre: t.nombre,
              caracteristica: t.caracteristica,
              competente: _nivel >= 1,
              pericia: _nivel == 2,
              fija: _fija,
              extra: _extra.text.trim(),
              escrito: '',
              calculado: fijo,
              linea: t.linea,
            );
            widget.partida.ponerDato(
              widget.personaje,
              widget.bloque,
              t.linea?.campo ?? t.nombre,
              nueva.texto(valor: fijo),
              linea: t.linea,
            );
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

/// «Destreza +3 + competencia +3 = +6».
String _cuentaEnTexto(List<String> partes, int total) =>
    '${partes.join(' + ')} = ${conSigno(total)}';

/// «FUERZA» cabe mal en un medallón de una fila de seis: «FUE», «DES»…
String _abreviatura(String campo) =>
    caracteristicas.where((c) => c.$1 == campo).firstOrNull?.$2.toUpperCase() ??
    campo.toUpperCase();
