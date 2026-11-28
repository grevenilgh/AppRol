import 'package:flutter/material.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'piezas.dart';

/// Añadir, comprar o editar un objeto.
class ObjetoForm extends StatefulWidget {
  const ObjetoForm({
    super.key,
    required this.partida,
    this.objeto,
    this.personaje = '',
    this.comprar = false,
    this.equipado = false,
  });

  final Partida partida;

  /// El que se edita; null si es nuevo.
  final Objeto? objeto;

  /// Para quién es el nuevo.
  final String personaje;

  /// Pide además el precio y lo descuenta de la bolsa.
  final bool comprar;

  /// Si el nuevo nace ya equipado.
  final bool equipado;

  @override
  State<ObjetoForm> createState() => _ObjetoFormState();
}

class _ObjetoFormState extends State<ObjetoForm> {
  late final Objeto? o = widget.objeto;
  late final _nombre = TextEditingController(text: o?.nombre ?? '');
  late final _cantidad = TextEditingController(text: '${o?.cantidad ?? 1}');
  late final _bonus = TextEditingController(text: o?.bonus ?? '');
  late final _descripcion = TextEditingController(text: o?.descripcion ?? '');
  late final _etiquetas = TextEditingController(text: o?.etiquetas ?? '');
  final _oro = TextEditingController();
  final _plata = TextEditingController();
  final _cobre = TextEditingController();
  late String _tipo = o?.tipo ?? '';
  late String _estado = o?.estado ?? 'activo';
  late bool _equipado = o?.equipado ?? widget.equipado;
  late bool _requiere = o?.requiereVinculo ?? false;
  String _error = '';

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _cantidad,
      _bonus,
      _descripcion,
      _etiquetas,
      _oro,
      _plata,
      _cobre,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _guardar() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return setState(() => _error = 'Ponle un nombre.');
    final cantidad = (int.tryParse(_cantidad.text) ?? 1).clamp(1, 999999);
    final viejo = o;
    if (viejo == null) {
      final nuevo = Objeto(
        personaje: widget.personaje,
        nombre: nombre,
        cantidad: cantidad,
        tipo: _tipo,
        equipado: _equipado,
        bonus: _bonus.text.trim(),
        descripcion: _descripcion.text.trim(),
        etiquetas: _etiquetas.text.trim(),
        requiereVinculo: _requiere,
      );
      if (widget.comprar) {
        widget.partida.comprar(
          nuevo,
          CampoMonedas.leer(_oro, _plata, _cobre),
        );
      } else {
        widget.partida.anadirObjeto(nuevo);
      }
    } else {
      viejo
        ..nombre = nombre
        ..cantidad = cantidad
        ..tipo = _tipo
        ..estado = _estado
        ..equipado = _equipado
        ..bonus = _bonus.text.trim()
        ..descripcion = _descripcion.text.trim()
        ..etiquetas = _etiquetas.text.trim()
        ..requiereVinculo = _requiere;
      // Desequipar suelta el vínculo.
      if (!_equipado) viejo.vinculado = false;
      widget.partida.objetoCambiado(viejo);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Pagina(
      titulo: o != null
          ? 'Editar objeto'
          : widget.comprar
          ? 'Comprar'
          : 'Objeto nuevo',
      children: [
        Campo('Nombre', _nombre, foco: o == null),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_error, style: e.texto(15, c: e.acento)),
          ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: Campo('Cantidad', _cantidad, numero: true),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Campo(
                'Bonus',
                _bonus,
                pista: '+5 1d8+3',
                mayusculas: TextCapitalization.none,
              ),
            ),
          ],
        ),
        if (widget.comprar && o == null) ...[
          const SizedBox(height: 12),
          Text(
            'Precio pagado en total (se descuenta de su bolsa)',
            style: e.texto(15, c: e.suave, fs: FontStyle.italic),
          ),
          const SizedBox(height: 4),
          CampoMonedas(_oro, _plata, _cobre),
        ],
        const SizedBox(height: 12),
        const Rotulo('Tipo'),
        Opciones<String>(
          valores: {...tipos, '': 'Sin clasificar'},
          elegido: tipos.containsKey(_tipo) ? _tipo : '',
          alElegir: (t) => setState(() => _tipo = t),
        ),
        const SizedBox(height: 12),
        Campo(
          'Descripción',
          _descripcion,
          lineas: 4,
          pista: 'De dónde salió, qué hace, cuántos usos le quedan…',
        ),
        const SizedBox(height: 12),
        Campo(
          'Etiquetas',
          _etiquetas,
          pista: 'vender, sin identificar…',
          mayusculas: TextCapitalization.none,
        ),
        const SizedBox(height: 12),
        Marco(
          e,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Column(
            children: [
              Interruptor(
                'Equipado',
                _equipado,
                (v) => setState(() => _equipado = v),
                detalle: 'Lo lleva puesto',
              ),
              Interruptor(
                'Requiere vínculo',
                _requiere,
                (v) => setState(() => _requiere = v),
                detalle: 'Pide sintonización',
              ),
            ],
          ),
        ),
        if (o != null) ...[
          const SizedBox(height: 12),
          const Rotulo('Estado'),
          Opciones<String>(
            valores: estados,
            elegido: estados.containsKey(_estado) ? _estado : 'activo',
            alElegir: (s) => setState(() => _estado = s),
          ),
        ],
        const SizedBox(height: 20),
        Boton(
          widget.comprar && o == null ? 'Comprar' : 'Guardar',
          on: true,
          alTocar: _guardar,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ],
    );
  }
}
