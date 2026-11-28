import 'package:flutter/material.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'piezas.dart';

/// La hoja para cambiar de personaje: cada uno con lo que lleva y lo que
/// tiene, el baúl al final y, debajo, los archivados.
Future<void> elegirPersonaje(BuildContext context, Partida partida) =>
    hoja<void>(
      context,
      titulo: '¿De quién?',
      builder: (context) => ListenableBuilder(
        listenable: partida,
        builder: (context, _) {
          final e = Tema.of(context);
          final actual = partida.actual;
          final archivados = partida.personajes
              .where((p) => !p.activo && p.tipo != 'grupo')
              .toList();
          Widget fila(Personaje p) {
            final n = partida.objetosDe(p.nombre).where((o) => o.activo).length;
            final on = p == actual;
            final tinta = on ? e.acentoTinta : e.tinta;
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: p.activo
                          ? () {
                              partida.elegir(p);
                              Navigator.of(context).pop();
                            }
                          : null,
                      child: Placa(
                        e,
                        on: on,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              p.esBaul
                                  ? Icons.inventory_2
                                  : Icons.person_outline,
                              color: tinta,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.nombre,
                                    style: e.titulo(15.5, c: tinta),
                                  ),
                                  Text(
                                    p.activo
                                        ? '$n ${n == 1 ? 'objeto' : 'objetos'} · '
                                              '${fmtMonedas(partida.saldoDe(p.nombre))}'
                                        : 'Archivado',
                                    style: e.texto(
                                      14.5,
                                      c: on ? e.acentoTinta : e.suave,
                                    ),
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
                    tooltip: 'Editar a ${p.nombre}',
                    onPressed: () => editarPersonaje(context, partida, p),
                    icon: Icon(Icons.edit_outlined, color: e.suave, size: 21),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in partida.seleccionables) fila(p),
              if (archivados.isNotEmpty) ...[
                const SizedBox(height: 6),
                const Rotulo('Archivados'),
                for (final p in archivados) fila(p),
              ],
              const SizedBox(height: 6),
              Boton(
                'Nuevo personaje o baúl',
                icono: Icons.add,
                alTocar: () => editarPersonaje(context, partida, null),
              ),
            ],
          );
        },
      ),
    );

Future<void> editarPersonaje(
  BuildContext context,
  Partida partida,
  Personaje? p,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => PersonajeForm(partida: partida, personaje: p),
  ),
);

/// Crear o editar un personaje (o un baúl).
class PersonajeForm extends StatefulWidget {
  const PersonajeForm({super.key, required this.partida, this.personaje});

  final Partida partida;
  final Personaje? personaje;

  @override
  State<PersonajeForm> createState() => _PersonajeFormState();
}

class _PersonajeFormState extends State<PersonajeForm> {
  late final Personaje? p = widget.personaje;
  late final _nombre = TextEditingController(text: p?.nombre ?? '');
  late final _jugador = TextEditingController(text: p?.jugador ?? '');
  late final _notas = TextEditingController(text: p?.notas ?? '');
  late String _tipo = p?.tipo == 'baul' ? 'baul' : 'personaje';
  late bool _activo = p?.activo ?? true;
  String _error = '';

  @override
  void dispose() {
    _nombre.dispose();
    _jugador.dispose();
    _notas.dispose();
    super.dispose();
  }

  void _guardar() {
    final error = widget.partida.guardarPersonaje(
      p,
      nombre: _nombre.text,
      tipo: _tipo,
      jugador: _jugador.text,
      notas: _notas.text,
      activo: _activo,
    );
    if (error != null) return setState(() => _error = error);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final viejo = p;
    final conCosas = viejo != null && widget.partida.tieneFilas(viejo);
    return Pagina(
      titulo: viejo == null ? 'Nuevo' : 'Editar a ${viejo.nombre}',
      children: [
        Campo(
          'Nombre',
          _nombre,
          foco: viejo == null,
          mayusculas: TextCapitalization.words,
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_error, style: e.texto(15, c: e.acento)),
          ),
        if (viejo != null && conCosas)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Si le cambias el nombre, se cambia en todo lo que tiene '
              'apuntado.',
              style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
            ),
          ),
        const SizedBox(height: 12),
        const Rotulo('Qué es'),
        Opciones<String>(
          valores: const {
            'personaje': 'Personaje',
            'baul': 'Baúl del grupo',
          },
          elegido: _tipo,
          alElegir: (t) => setState(() => _tipo = t),
        ),
        const SizedBox(height: 12),
        if (_tipo == 'personaje') ...[
          Campo(
            'Quién lo lleva',
            _jugador,
            mayusculas: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
        ],
        Campo('Notas', _notas, lineas: 3),
        if (viejo != null) ...[
          const SizedBox(height: 12),
          Marco(
            e,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Interruptor(
              'Activo',
              _activo,
              (v) => setState(() => _activo = v),
              detalle: 'Si lo quitas, se archiva: no sale en la lista '
                  'pero no se pierde nada',
            ),
          ),
        ],
        const SizedBox(height: 20),
        Boton(
          'Guardar',
          on: true,
          alTocar: _guardar,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        if (viejo != null) ...[
          const SizedBox(height: 10),
          if (conCosas)
            Text(
              'Tiene cosas apuntadas, así que no se puede borrar: '
              'archívalo quitándole «Activo».',
              textAlign: TextAlign.center,
              style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
            )
          else
            Boton(
              'Borrar',
              icono: Icons.delete_outline,
              alTocar: () async {
                if (await confirmar(
                  context,
                  'Se borra a «${viejo.nombre}», que no tiene nada apuntado.',
                  si: 'Borrar',
                )) {
                  widget.partida.borrarPersonaje(viejo);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            ),
        ],
      ],
    );
  }
}
