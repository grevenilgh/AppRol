import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'datos/ficha_ilustrada.dart';
import 'datos/hoja_oficial.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'datos/pdf_cifrado.dart';
import 'ficha_pdf_hoja.dart';
import 'piezas.dart';

// El botón del PDF de la Ficha: importar de la hoja rellenable o sacar la
// ficha en PDF, de dos maneras:
//  - la ficha ilustrada, con el aire de la app (no se puede reimportar);
//  - la hoja oficial rellena: la misma hoja en blanco que el usuario elige
//    una vez (no va dentro de la app: no es nuestra), con sus casillas
//    escritas. Esa sí se puede volver a importar.

/// El menú del PDF.
Future<void> menuPdf(BuildContext context, Partida partida, Personaje p) =>
    hoja<void>(
      context,
      titulo: 'Ficha en PDF',
      builder: (context) {
        final e = Tema.of(context);
        Widget opcion(
          String titulo,
          String detalle,
          IconData icono,
          VoidCallback hacer,
        ) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Boton(
                titulo,
                icono: icono,
                alTocar: () {
                  Navigator.of(context).pop();
                  hacer();
                },
              ),
              const SizedBox(height: 3),
              Text(
                detalle,
                style: e.texto(14.5, c: e.suave, fs: FontStyle.italic),
              ),
            ],
          ),
        );
        final raiz = Navigator.of(context).context;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            opcion(
              'Ficha ilustrada',
              'Un PDF con el estilo de la app, con la ficha, los conjuros y el '
                  'equipo. Para imprimir o mandar.',
              Icons.auto_stories_outlined,
              () => _ilustrada(raiz, partida, p),
            ),
            opcion(
              'Rellenar la hoja oficial',
              'La hoja rellenable de siempre, con las casillas escritas. Se '
                  'puede volver a importar.',
              Icons.description_outlined,
              () => _oficial(raiz, partida, p),
            ),
            opcion(
              'Importar de la hoja',
              'Traer la ficha desde la hoja rellenable en PDF.',
              Icons.file_open_outlined,
              () => importarFichaPdf(raiz, partida, p),
            ),
          ],
        );
      },
    );

Future<void> _ilustrada(
  BuildContext context,
  Partida partida,
  Personaje p,
) async {
  aviso(context, 'Preparando la ficha…');
  try {
    final letras = await LetrasPdf.cargar(
      (f) => rootBundle.load('assets/fonts/$f'),
    );
    final pdf = await fichaIlustrada(partida, p, letras);
    if (!context.mounted) return;
    await _compartir(context, pdf, 'Ficha de ${p.nombre}.pdf');
  } catch (_) {
    if (context.mounted) aviso(context, 'No se ha podido preparar la ficha.');
  }
}

/// Dónde se guarda la hoja en blanco que eligió el usuario.
Future<File> _plantilla() async => File(
  '${(await getApplicationDocumentsDirectory()).path}/hoja-en-blanco.pdf',
);

Future<void> _oficial(
  BuildContext context,
  Partida partida,
  Personaje p,
) async {
  if (kIsWeb) {
    aviso(context, 'Solo en el móvil.');
    return;
  }
  final fichero = await _plantilla();
  Uint8List? hojaPdf = await fichero.exists()
      ? await fichero.readAsBytes()
      : null;
  if (!context.mounted) return;
  if (hojaPdf == null) {
    hojaPdf = await _elegirPlantilla(context, fichero);
    if (hojaPdf == null || !context.mounted) return;
  }
  try {
    final (:valores, :marcadas) = valoresParaHoja(partida, p);
    final r = rellenarHoja(hojaPdf, valores, marcadas);
    if (!context.mounted) return;
    if (r.noCaben.isNotEmpty) {
      aviso(context, 'No ha cabido todo en la hoja: ${r.noCaben.join(', ')}.');
    }
    await _compartir(context, r.pdf, 'Hoja de ${p.nombre}.pdf');
  } on PdfConContrasena {
    if (context.mounted) {
      aviso(context, 'Esa hoja pide contraseña: elige otra.');
    }
    await fichero.delete();
  } catch (_) {
    if (context.mounted) aviso(context, 'No se ha podido rellenar la hoja.');
  }
}

/// La primera vez: elegir la hoja en blanco (se guarda para las demás).
Future<Uint8List?> _elegirPlantilla(BuildContext context, File destino) async {
  final seguir = await hoja<bool>(
    context,
    titulo: 'La hoja en blanco',
    builder: (context) {
      final e = Tema.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Elige la hoja de personaje rellenable en PDF (la de siempre, '
            'vacía o rellena: da igual). Se guarda en el móvil y ya no te la '
            'vuelvo a pedir.',
            style: e.texto(16.5),
          ),
          const SizedBox(height: 16),
          Boton(
            'Elegir el PDF',
            on: true,
            alTocar: () => Navigator.of(context).pop(true),
          ),
        ],
      );
    },
  );
  if (seguir != true) return null;
  try {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (f == null) return null;
    final bytes = await f.readAsBytes();
    final objetos = objetosDelPdf(
      bytes,
      cifra: CifradoPdf.de(String.fromCharCodes(bytes)),
    );
    final casillas = casillasDe(objetos);
    if (casillas.length < 30) {
      if (context.mounted) {
        aviso(
          context,
          'Ese PDF no es una hoja rellenable (no tiene casillas).',
        );
      }
      return null;
    }
    await destino.writeAsBytes(bytes, flush: true);
    return bytes;
  } on PdfConContrasena {
    if (context.mounted) aviso(context, 'Ese PDF pide contraseña.');
  } catch (_) {
    if (context.mounted) aviso(context, 'No se ha podido abrir ese PDF.');
  }
  return null;
}

/// Ofrece el PDF para mandarlo o guardarlo (WhatsApp, correo, Drive…).
Future<void> _compartir(
  BuildContext context,
  Uint8List pdf,
  String nombre,
) async {
  if (kIsWeb) {
    await FilePicker.saveFile(fileName: nombre, bytes: pdf);
    return;
  }
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$nombre');
  await f.writeAsBytes(pdf, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(f.path, mimeType: 'application/pdf')],
      title: nombre,
    ),
  );
}
