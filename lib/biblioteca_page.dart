import 'package:flutter/material.dart';

import 'adornos.dart';
import 'conjuros_page.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'fondo.dart';
import 'piezas.dart';

/// La biblioteca de conjuros: se busca uno y se le da al personaje. Dárselo
/// lo COPIA: luego puede corregirlo a su gusto sin tocar la biblioteca.
class BibliotecaPage extends StatefulWidget {
  const BibliotecaPage({
    super.key,
    required this.partida,
    required this.personaje,
  });

  final Partida partida;
  final String personaje;

  @override
  State<BibliotecaPage> createState() => _BibliotecaPageState();
}

class _BibliotecaPageState extends State<BibliotecaPage> {
  final _busca = TextEditingController();
  int? _nivel;
  String? _clase;
  String? _abierto;

  Partida get partida => widget.partida;

  /// Las clases que salen en la biblioteca, para el filtro.
  late final List<String> _clases = () {
    final todas = <String, String>{};
    for (final c in partida.biblioteca) {
      for (final clase in c.clases.split(',')) {
        final t = clase.trim();
        if (t.isNotEmpty) todas.putIfAbsent(paraBuscar(t), () => t);
      }
    }
    return todas.values.toList()
      ..sort((a, b) => paraBuscar(a).compareTo(paraBuscar(b)));
  }();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  List<Conjuro> get _vistos {
    final q = paraBuscar(_busca.text);
    final clase = _clase == null ? null : paraBuscar(_clase!);
    return partida.biblioteca
        .where(
          (c) =>
              (_nivel == null || c.nivel == _nivel) &&
              (clase == null ||
                  c.clases.split(',').any((t) => paraBuscar(t.trim()) == clase)) &&
              (q.isEmpty ||
                  paraBuscar(
                    [
                      c.nombre,
                      c.nombreEN,
                      escuelas[c.escuela] ?? c.escuela,
                      c.tipoDano,
                    ].join(' '),
                  ).contains(q)),
        )
        .toList()
      ..sort((a, b) {
        final n = a.nivel.compareTo(b.nivel);
        return n != 0
            ? n
            : paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre));
      });
  }

  Future<void> _elegirClase() async {
    final elegida = await hoja<String>(
      context,
      titulo: 'Conjuros de…',
      builder: (context) => Opciones<String>(
        valores: {'*': 'Todas', for (final c in _clases) c: c},
        elegido: _clase ?? '*',
        alElegir: (c) => Navigator.of(context).pop(c),
      ),
    );
    if (elegida != null) {
      setState(() => _clase = elegida == '*' ? null : elegida);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Scaffold(
      backgroundColor: e.base,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: FondoPainter(e))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: ListenableBuilder(
                listenable: partida,
                builder: (context, _) {
                  final vistos = _vistos;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Volver',
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: Icon(Icons.arrow_back, color: e.tinta),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Biblioteca',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: e.titulo(22),
                            ),
                          ),
                          Text(
                            '${vistos.length}',
                            style: e.titulo(15, c: e.suave),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Divisor(e),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Campo(
                              '',
                              _busca,
                              pista: 'Buscar por nombre…',
                              alCambiar: (_) => setState(() {}),
                            ),
                          ),
                          if (_clases.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Boton(
                              _clase ?? 'Clase',
                              icono: Icons.filter_list,
                              on: _clase != null,
                              alTocar: _elegirClase,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final n in <int?>[
                              null,
                              0,
                              1,
                              2,
                              3,
                              4,
                              5,
                              6,
                              7,
                              8,
                              9,
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Boton(
                                  n == null
                                      ? 'Todos'
                                      : n == 0
                                      ? 'Trucos'
                                      : '$n',
                                  on: _nivel == n,
                                  alTocar: () => setState(() => _nivel = n),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: vistos.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: Text(
                                  'Ninguno con ese filtro.',
                                  textAlign: TextAlign.center,
                                  style: e.texto(
                                    16.5,
                                    c: e.suave,
                                    fs: FontStyle.italic,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 28),
                                itemCount: vistos.length,
                                itemBuilder: (context, i) =>
                                    _tarjeta(context, vistos[i]),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta(BuildContext context, Conjuro c) {
    final e = Tema.of(context);
    final loTiene = partida.tieneConjuro(widget.personaje, c.nombre);
    return TarjetaConjuro(
      c,
      key: ValueKey(c.id),
      abierto: _abierto == c.id,
      alTocar: () => setState(() => _abierto = _abierto == c.id ? null : c.id),
      esquina: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            c.nivel == 0 ? 'Truco' : 'Nv ${c.nivel}',
            style: e.titulo(12.5, c: e.acento),
          ),
          if (loTiene)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(Icons.check_circle, size: 19, color: e.acento),
            ),
        ],
      ),
      botones: [
        Boton(
          loTiene ? 'Ya lo tiene' : 'Dárselo a ${widget.personaje}',
          icono: loTiene ? Icons.check : Icons.add,
          on: !loTiene,
          alTocar: loTiene
              ? null
              : () {
                  partida.darConjuro(widget.personaje, c);
                  aviso(context, '${c.nombre}: apuntado.');
                },
        ),
      ],
    );
  }
}
