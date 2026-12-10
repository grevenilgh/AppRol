import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'datos/ficha_pdf.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'piezas.dart';

// Importar la ficha de un personaje desde la hoja rellenable en PDF: elegir
// el fichero, enseñar lo que trae y, solo si se confirma, guardarlo. Al
// acabar se dice lo que no ha salido redondo (conjuros que no están en la
// biblioteca, emparejados por parecido o de otro nivel).

Future<void> importarFichaPdf(
  BuildContext context,
  Partida partida,
  Personaje p,
) async {
  final Map<String, String> campos;
  final String fichero;
  try {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (f == null) return;
    fichero = f.name;
    campos = leerFormularioPdf(await f.readAsBytes());
  } catch (_) {
    if (context.mounted) aviso(context, 'No se ha podido leer ese PDF.');
    return;
  }
  if (!context.mounted) return;
  final lineas = fichaDesdePdf(campos);
  if (lineas.isEmpty) {
    await hoja<void>(
      context,
      titulo: 'Ese PDF no trae casillas',
      builder: (context) {
        final e = Tema.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'He abierto «$fichero» pero no tiene casillas de formulario '
              'dentro.\n\nTiene que ser la hoja oficial RELLENABLE (la que se '
              'escribe con el ordenador). Si la tuya está escrita a mano y '
              'escaneada, o es una foto, no hay nada que leer: los datos se '
              'meten tocando cada casilla de la ficha.',
              style: e.texto(16.5),
            ),
            const SizedBox(height: 16),
            Boton('Vale', on: true, alTocar: () => Navigator.of(context).pop()),
          ],
        );
      },
    );
    return;
  }

  final conjuros = prepararConjurosPdf(
    campos,
    partida.biblioteca,
    partida.conjurosDe(p.nombre),
  );
  final nuevos = conjuros.where((c) => c.como != Emparejado.repetido).toList();
  final ranuras = ranurasDesdePdf(campos);
  final eleccion = await hoja<(bool, bool)>(
    context,
    titulo: 'Ficha de ${p.nombre}',
    builder: (context) => _Revision(
      partida: partida,
      p: p,
      fichero: fichero,
      lineas: lineas,
      conjuros: conjuros,
      nuevos: nuevos,
      ranuras: ranuras,
      fuera: loQueNoImporta(campos),
    ),
  );
  if (eleccion == null) return;
  final (conConjuros, conRanuras) = eleccion;
  final n = partida.importarFichaPdf(p.nombre, lineas);
  if (conConjuros) partida.anadirConjuros(nuevos.map((c) => c.para(p.nombre)));
  if (conRanuras) partida.sustituirRanuras(p.nombre, ranuras);
  if (!context.mounted) return;
  final sin = conConjuros
      ? nuevos.where((c) => c.como == Emparejado.nada).toList()
      : <ConjuroPdf>[];
  final parec = conConjuros
      ? nuevos.where((c) => c.como == Emparejado.parecido).toList()
      : <ConjuroPdf>[];
  final nivel = conConjuros
      ? nuevos.where((c) => c.distintoNivel).toList()
      : <ConjuroPdf>[];
  if (sin.isEmpty && parec.isEmpty && nivel.isEmpty) {
    aviso(
      context,
      'Ficha importada: $n datos'
      '${conConjuros && nuevos.isNotEmpty ? ' y ${nuevos.length} conjuros' : ''}.',
    );
    return;
  }
  await hoja<void>(
    context,
    titulo: 'Importada',
    builder: (context) {
      final e = Tema.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$n datos de la ficha y ${nuevos.length} conjuros. '
            'Revisa estos:',
            style: e.texto(16.5),
          ),
          if (sin.isNotEmpty)
            _Nota(
              'No están en la biblioteca',
              'Han entrado solo con el nombre y el nivel, sin descripción. '
                  'Puedes completarlos en Conjuros.\n'
                  '${sin.map((c) => '• ${c.hoja.nombre}').join('\n')}',
            ),
          if (parec.isNotEmpty)
            _Nota(
              'Emparejados por parecido',
              'La traducción de la hoja no era la de la biblioteca. '
                  'Compruébalos:\n'
                  '${parec.map((c) => '• ${c.hoja.nombre} → ${c.ficha!.nombre}').join('\n')}',
            ),
          if (nivel.isNotEmpty)
            _Nota(
              'En otro nivel',
              'En la hoja estaban en un bloque de nivel distinto al del '
                  'manual. Se ha puesto el del manual:\n'
                  '${nivel.map((c) => '• ${c.ficha!.nombre}: hoja ${c.hoja.nivelHoja} → nivel ${c.nivel}').join('\n')}',
            ),
          const SizedBox(height: 16),
          Boton('Vale', on: true, alTocar: () => Navigator.of(context).pop()),
        ],
      );
    },
  );
}

class _Revision extends StatefulWidget {
  const _Revision({
    required this.partida,
    required this.p,
    required this.fichero,
    required this.lineas,
    required this.conjuros,
    required this.nuevos,
    required this.ranuras,
    required this.fuera,
  });

  final Partida partida;
  final Personaje p;
  final String fichero;
  final List<LineaPdf> lineas;
  final List<ConjuroPdf> conjuros;
  final List<ConjuroPdf> nuevos;
  final Map<int, int> ranuras;
  final List<String> fuera;

  @override
  State<_Revision> createState() => _RevisionState();
}

class _RevisionState extends State<_Revision> {
  late bool _conjuros;
  late bool _ranuras;

  @override
  void initState() {
    super.initState();
    // Si ya tiene conjuros o espacios, se pregunta pero no se marca: ahí
    // puede haber trabajo hecho.
    _conjuros = widget.partida.conjurosDe(widget.p.nombre).isEmpty;
    _ranuras = widget.partida.ranurasDe(widget.p.nombre).isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final p = widget.p;
    final suyas = widget.partida.fichaDe(p.nombre);
    final mias = suyas.where((f) => f.aMano).toList();
    final pisadas = mias
        .where(
          (m) => widget.lineas.any(
            (l) =>
                norm(l.bloque) == norm(m.bloque) &&
                norm(l.campo) == norm(m.campo),
          ),
        )
        .toList();
    final nombrePdf = widget.lineas
        .where((l) => l.bloque == 'Identidad' && l.campo == 'Nombre')
        .firstOrNull;
    final otroNombre =
        nombrePdf != null && norm(nombrePdf.valor) != norm(p.nombre);
    final bloques = <String, int>{};
    for (final l in widget.lineas) {
      bloques[l.bloque] = (bloques[l.bloque] ?? 0) + 1;
    }
    final nuevos = widget.nuevos;
    final repetidos = widget.conjuros.length - nuevos.length;
    final sinBiblio = nuevos.where((c) => c.como == Emparejado.nada).length;
    final porParecido = nuevos
        .where((c) => c.como == Emparejado.parecido)
        .length;
    final teniaConj = widget.partida.conjurosDe(p.nombre).length;
    final teniaRan = widget.partida.ranurasDe(p.nombre).isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'He leído ${widget.lineas.length} datos de «${widget.fichero}»:',
          style: e.texto(16.5),
        ),
        const SizedBox(height: 8),
        for (final b in bloques.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(b.key, style: e.texto(15.5, c: e.suave)),
                ),
                Text('${b.value}', style: e.titulo(15)),
              ],
            ),
          ),
        if (otroNombre)
          _Nota(
            'Ojo con el personaje',
            'La hoja dice que es ${nombrePdf.valor} y tienes elegido a '
                '${p.nombre}. Si te has equivocado, cancela y cámbialo arriba.',
          ),
        if (suyas.isNotEmpty)
          _Nota(
            'Sustituye su ficha',
            '${p.nombre} ya tiene ${suyas.length} datos y se cambian por '
                'estos'
                '${mias.isEmpty ? '.' : ', menos los ${mias.length} que '
                          'escribiste o corregiste tú, que se quedan'
                          '${pisadas.isEmpty ? '.' : ' y ganan a lo que trae el PDF en ${pisadas.length}: ${pisadas.take(4).map((f) => f.campo).join(', ')}${pisadas.length > 4 ? '…' : '.'}'}'}',
          ),
        if (nuevos.isNotEmpty) ...[
          const SizedBox(height: 12),
          Interruptor(
            'Traer ${nuevos.length} conjuros',
            _conjuros,
            (v) => setState(() => _conjuros = v),
            detalle: [
              if (repetidos > 0) '$repetidos ya los tiene y se saltan.',
              if (widget.partida.biblioteca.isEmpty)
                'La biblioteca está vacía: entrarán solo con el nombre '
                    '(cárgala en Ajustes → Datos).'
              else ...[
                '${nuevos.length - sinBiblio} con su ficha de la biblioteca'
                    '${porParecido > 0 ? ' ($porParecido por parecido)' : ''}.',
                if (sinBiblio > 0) '$sinBiblio solo con el nombre.',
              ],
              if (teniaConj > 0) 'No se borra ninguno de los que tiene.',
            ].join(' '),
          ),
        ],
        if (widget.ranuras.isNotEmpty) ...[
          const SizedBox(height: 8),
          Interruptor(
            'Poner los espacios de conjuro',
            _ranuras,
            (v) => setState(() => _ranuras = v),
            detalle:
                '${widget.ranuras.entries.map((r) => 'Nv${r.key}: ${r.value}').join(' · ')}. '
                'Todos libres'
                '${teniaRan ? ', y sustituyen a los que tiene' : ''}.',
          ),
        ],
        if (widget.fuera.isNotEmpty)
          _Nota(
            'No se traen',
            '${widget.fuera.map((f) => '• $f').join('\n')}\n'
                'Nada de eso se borra de donde esté.',
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Boton(
                'Cancelar',
                alTocar: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Boton(
                'Importar',
                on: true,
                alTocar: () => Navigator.of(context).pop((_conjuros, _ranuras)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Un aviso con su título, dentro de la hoja.
class _Nota extends StatelessWidget {
  const _Nota(this.titulo, this.texto);

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: e.tarjeta,
        border: Border(left: BorderSide(color: e.acento, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: e.titulo(14.5)),
          const SizedBox(height: 3),
          Text(texto, style: e.texto(15, c: e.suave)),
        ],
      ),
    );
  }
}
