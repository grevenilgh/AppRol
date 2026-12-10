import 'package:flutter/material.dart';

import 'adornos.dart';
import 'cabecera.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'estilo.dart';
import 'piezas.dart';

/// La sección Notas: las del personaje elegido y las de la campaña, que son
/// de todos. Las fijadas van arriba; el resto, de la más nueva a la más vieja.
class NotasPage extends StatefulWidget {
  const NotasPage({super.key, required this.partida, required this.engranaje});

  final Partida partida;
  final Widget engranaje;

  @override
  State<NotasPage> createState() => _NotasPageState();
}

class _NotasPageState extends State<NotasPage> {
  bool _delGrupo = false;
  bool _buscando = false;
  final _busca = TextEditingController();
  String? _abierta;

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
      if (p == null) {
        return SinPersonajes(
          titulo: 'Notas',
          icono: Icons.menu_book_outlined,
          partida: partida,
          engranaje: widget.engranaje,
        );
      }
      final suyas = partida.notasDe(p.nombre, texto: _busca.text);
      final grupo = partida.notasDe(Partida.grupo, texto: _busca.text);
      final lista = _delGrupo ? grupo : suyas;
      final de = _delGrupo ? Partida.grupo : p.nombre;
      return Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CabeceraPersonaje(
                partida: partida,
                personaje: p,
                detalle: 'Cuaderno de notas',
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
                  pista: 'Buscar en las notas…',
                  foco: true,
                  alCambiar: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: Pestana(
                      'De ${p.nombre} · ${suyas.length}',
                      on: !_delGrupo,
                      alTocar: () => setState(() {
                        _delGrupo = false;
                        _abierta = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Pestana(
                      'Del grupo · ${grupo.length}',
                      on: _delGrupo,
                      alTocar: () => setState(() {
                        _delGrupo = true;
                        _abierta = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: lista.isEmpty && _busca.text.isEmpty
                    ? SingleChildScrollView(
                        child: Vacio(
                          dibujo: _delGrupo
                              ? 'lorc-scroll-unfurled'
                              : 'delapouite-scroll-quill',
                          titulo: _delGrupo
                              ? 'El cuaderno del grupo está en blanco'
                              : 'Aún no tiene notas',
                          texto: _delGrupo
                              ? 'Lo que es de todos: misiones, deudas, nombres '
                                    'que no hay que olvidar.'
                              : 'Pistas, secretos, lo que le debe a quién… '
                                    'Se puede dictar con el micrófono del teclado.',
                          boton: 'Escribir la primera',
                          alTocar: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  NotaForm(partida: partida, personaje: de),
                            ),
                          ),
                        ),
                      )
                    : lista.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Text(
                          _busca.text.isNotEmpty
                              ? 'Ninguna con ese texto.'
                              : _delGrupo
                              ? 'Aún no hay notas de la campaña. Aquí va lo '
                                    'que es de todos: misiones, deudas, '
                                    'nombres que no hay que olvidar.'
                              : 'Aún no tiene notas.',
                          textAlign: TextAlign.center,
                          style: e.texto(
                            16.5,
                            c: e.suave,
                            fs: FontStyle.italic,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 96),
                        children: [for (final n in lista) _tarjeta(e, n)],
                      ),
              ),
            ],
          ),
          BotonAnadir(
            'Añadir nota',
            alTocar: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NotaForm(partida: partida, personaje: de),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _tarjeta(Estilo e, Nota n) {
    final abierta = _abierta == n.id;
    final etiquetas = n.etiquetas
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _abierta = abierta ? null : n.id),
        child: Marco(
          e,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      n.titulo.isEmpty ? 'Sin título' : n.titulo,
                      style: e.titulo(16),
                    ),
                  ),
                  if (n.fijada) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.push_pin, size: 19, color: e.acento),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                fechaBonita(n.fecha),
                style: e.texto(14, c: e.suave, fs: FontStyle.italic),
              ),
              if (n.texto.isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(
                  abierta ? n.texto : n.texto.replaceAll(RegExp(r'\s+'), ' '),
                  maxLines: abierta ? null : 3,
                  overflow: abierta ? null : TextOverflow.ellipsis,
                  style: e.texto(16),
                ),
              ],
              if (etiquetas.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final t in etiquetas) Chapa(t)],
                ),
              ],
              if (abierta) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Boton(
                      n.fijada ? 'Soltar' : 'Fijar arriba',
                      icono: n.fijada
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                      alTocar: () {
                        n.fijada = !n.fijada;
                        partida.notaCambiada();
                      },
                    ),
                    Boton(
                      'Editar',
                      icono: Icons.edit_outlined,
                      alTocar: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NotaForm(partida: partida, nota: n),
                        ),
                      ),
                    ),
                    Boton(
                      '',
                      icono: Icons.delete_outline,
                      alTocar: () async {
                        if (await confirmar(
                          context,
                          'Se borra la nota '
                          '«${n.titulo.isEmpty ? 'Sin título' : n.titulo}».',
                          si: 'Borrar',
                        )) {
                          partida.borrarNota(n);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Escribir una nota nueva o corregir una.
class NotaForm extends StatefulWidget {
  const NotaForm({
    super.key,
    required this.partida,
    this.nota,
    this.personaje = '',
  });

  final Partida partida;
  final Nota? nota;

  /// De quién es la nueva (un personaje o `Partida.grupo`).
  final String personaje;

  @override
  State<NotaForm> createState() => _NotaFormState();
}

class _NotaFormState extends State<NotaForm> {
  late final Nota? n = widget.nota;
  late final _titulo = TextEditingController(text: n?.titulo ?? '');
  late final _texto = TextEditingController(text: n?.texto ?? '');
  late final _etiquetas = TextEditingController(text: n?.etiquetas ?? '');
  late bool _fijada = n?.fijada ?? false;
  String _error = '';

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    _etiquetas.dispose();
    super.dispose();
  }

  void _guardar() {
    final titulo = _titulo.text.trim();
    final texto = _texto.text.trim();
    if (titulo.isEmpty && texto.isEmpty) {
      return setState(() => _error = 'Escribe algo: un título o el texto.');
    }
    final vieja = n;
    if (vieja == null) {
      widget.partida.anadirNota(
        Nota(
          personaje: widget.personaje,
          titulo: titulo,
          texto: texto,
          etiquetas: _etiquetas.text.trim(),
          fijada: _fijada,
        ),
      );
    } else {
      vieja
        ..titulo = titulo
        ..texto = texto
        ..etiquetas = _etiquetas.text.trim()
        ..fijada = _fijada;
      widget.partida.notaCambiada();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final delGrupo =
        norm(n?.personaje ?? widget.personaje) == norm(Partida.grupo);
    return Pagina(
      titulo: n != null
          ? 'Editar nota'
          : delGrupo
          ? 'Nota del grupo'
          : 'Nota de ${widget.personaje}',
      children: [
        Campo('Título', _titulo, foco: n == null),
        const SizedBox(height: 12),
        Campo(
          'Texto',
          _texto,
          lineas: 8,
          pista: 'Lo que pasó, lo que falta por hacer, a quién se le debe…',
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_error, style: e.texto(15, c: e.acento)),
          ),
        const SizedBox(height: 12),
        Campo(
          'Etiquetas',
          _etiquetas,
          pista: 'misión, pnj, dinero…',
          mayusculas: TextCapitalization.none,
        ),
        const SizedBox(height: 12),
        Marco(
          e,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Interruptor(
            'Fijada arriba',
            _fijada,
            (v) => setState(() => _fijada = v),
            detalle: 'Sale la primera, por vieja que sea',
          ),
        ),
        const SizedBox(height: 20),
        Boton(
          'Guardar',
          on: true,
          alTocar: _guardar,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ],
    );
  }
}
