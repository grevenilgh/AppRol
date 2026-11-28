import 'package:flutter/material.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'piezas.dart';

/// Escribir un conjuro a mano o corregir uno que ya tiene.
class ConjuroForm extends StatefulWidget {
  const ConjuroForm({
    super.key,
    required this.partida,
    this.conjuro,
    this.personaje = '',
  });

  final Partida partida;

  /// El que se edita; null si es nuevo.
  final Conjuro? conjuro;

  /// Para quién es el nuevo.
  final String personaje;

  @override
  State<ConjuroForm> createState() => _ConjuroFormState();
}

class _ConjuroFormState extends State<ConjuroForm> {
  late final Conjuro? c = widget.conjuro;
  late final _nombre = TextEditingController(text: c?.nombre ?? '');
  late final _tiempo = TextEditingController(text: c?.tiempo ?? '');
  late final _alcance = TextEditingController(text: c?.alcance ?? '');
  late final _area = TextEditingController(text: c?.area ?? '');
  late final _componentes = TextEditingController(text: c?.componentes ?? '');
  late final _material = TextEditingController(text: c?.materialNota ?? '');
  late final _duracion = TextEditingController(text: c?.duracion ?? '');
  late final _ataque = TextEditingController(text: c?.ataqueSalvar ?? '');
  late final _dado = TextEditingController(text: c?.dado ?? '');
  late final _dano = TextEditingController(text: c?.tipoDano ?? '');
  late final _descripcion = TextEditingController(text: c?.descripcion ?? '');
  late final _etiquetas = TextEditingController(text: c?.etiquetas ?? '');
  late int _nivel = c?.nivel ?? 0;
  late String _escuela = c?.escuela ?? '';
  late bool _concentracion = c?.concentracion ?? false;
  late bool _ritual = c?.ritual ?? false;
  late bool _preparado = c?.preparado ?? true;
  String _error = '';

  List<TextEditingController> get _todos => [
    _nombre,
    _tiempo,
    _alcance,
    _area,
    _componentes,
    _material,
    _duracion,
    _ataque,
    _dado,
    _dano,
    _descripcion,
    _etiquetas,
  ];

  @override
  void dispose() {
    for (final t in _todos) {
      t.dispose();
    }
    super.dispose();
  }

  void _guardar() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return setState(() => _error = 'Ponle un nombre.');
    final viejo = c;
    if (viejo == null &&
        widget.partida.tieneConjuro(widget.personaje, nombre)) {
      return setState(() => _error = 'Ya tiene un conjuro con ese nombre.');
    }
    final suyo = viejo ?? Conjuro(personaje: widget.personaje, nombre: nombre);
    suyo
      ..nombre = nombre
      ..nivel = _nivel
      ..escuela = _escuela
      ..tiempo = _tiempo.text.trim()
      ..alcance = _alcance.text.trim()
      ..area = _area.text.trim()
      ..componentes = _componentes.text.trim()
      ..materialNota = _material.text.trim()
      ..duracion = _duracion.text.trim()
      ..ataqueSalvar = _ataque.text.trim()
      ..dado = _dado.text.trim()
      ..tipoDano = _dano.text.trim()
      ..descripcion = _descripcion.text.trim()
      ..etiquetas = _etiquetas.text.trim()
      ..concentracion = _concentracion
      ..ritual = _ritual
      ..preparado = _preparado;
    if (viejo == null) {
      widget.partida.anadirConjuro(suyo);
    } else {
      widget.partida.conjuroCambiado();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    Widget dos(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 8),
        Expanded(child: b),
      ],
    );
    return Pagina(
      titulo: c != null ? 'Editar conjuro' : 'Conjuro nuevo',
      children: [
        Campo('Nombre', _nombre, foco: c == null),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_error, style: e.texto(15, c: e.acento)),
          ),
        const SizedBox(height: 12),
        const Rotulo('Nivel'),
        Opciones<int>(
          valores: {0: 'Truco', for (var n = 1; n <= 9; n++) n: '$n'},
          elegido: _nivel,
          alElegir: (n) => setState(() => _nivel = n),
        ),
        const SizedBox(height: 12),
        const Rotulo('Escuela'),
        Opciones<String>(
          valores: {...escuelas, '': 'Sin escuela'},
          elegido: escuelas.containsKey(_escuela) ? _escuela : '',
          alElegir: (s) => setState(() => _escuela = s),
        ),
        const SizedBox(height: 12),
        dos(
          Campo('Tiempo', _tiempo, pista: '1 acción'),
          Campo('Alcance', _alcance, pista: '60 pies'),
        ),
        const SizedBox(height: 12),
        dos(
          Campo('Duración', _duracion, pista: 'Instantáneo'),
          Campo('Área', _area, pista: 'Esfera 20 pies'),
        ),
        const SizedBox(height: 12),
        dos(
          Campo(
            'Componentes',
            _componentes,
            pista: 'V, S, M',
            mayusculas: TextCapitalization.characters,
          ),
          Campo('Material', _material, pista: 'una pizca de azufre'),
        ),
        const SizedBox(height: 12),
        Campo(
          'Ataque o salvación',
          _ataque,
          pista: 'TS de Destreza, ataque a distancia…',
        ),
        const SizedBox(height: 12),
        dos(
          Campo(
            'Dado',
            _dado,
            pista: '8d6',
            mayusculas: TextCapitalization.none,
          ),
          Campo(
            'Tipo de daño',
            _dano,
            pista: 'fuego',
            mayusculas: TextCapitalization.none,
          ),
        ),
        const SizedBox(height: 12),
        Marco(
          e,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Column(
            children: [
              Interruptor(
                'Concentración',
                _concentracion,
                (v) => setState(() => _concentracion = v),
                detalle: 'Se pierde si lanza otro de concentración',
              ),
              Interruptor(
                'Ritual',
                _ritual,
                (v) => setState(() => _ritual = v),
                detalle: 'Se puede lanzar despacio sin gastar espacio',
              ),
              Interruptor(
                'Preparado',
                _preparado,
                (v) => setState(() => _preparado = v),
                detalle: 'Lo tiene listo para lanzar hoy',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Campo(
          'Descripción',
          _descripcion,
          lineas: 5,
          pista: 'Qué hace, con tus palabras.',
        ),
        const SizedBox(height: 12),
        Campo(
          'Etiquetas',
          _etiquetas,
          pista: 'daño, favorito…',
          mayusculas: TextCapitalization.none,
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
