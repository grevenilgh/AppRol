import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'adornos.dart';
import 'ajustes.dart';
import 'datos/importar.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'estilo.dart';
import 'fondo.dart';
import 'piezas.dart';
import 'updater.dart';

/// Ajustes: el tema, la pantalla encendida y, en «Acerca de», la versión y
/// las actualizaciones.
class AjustesPage extends StatefulWidget {
  const AjustesPage({
    super.key,
    required this.ajustes,
    required this.updater,
    required this.partida,
  });

  final Ajustes ajustes;
  final Updater updater;
  final Partida partida;

  @override
  State<AjustesPage> createState() => _AjustesPageState();
}

class _AjustesPageState extends State<AjustesPage> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) {
        setState(() => _version = '${info.version} (${info.buildNumber})');
      }
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.ajustes, widget.updater]),
    builder: (context, _) {
      // El tema se pide aquí para que cambie al momento de tocarlo.
      final e = widget.ajustes.estilo(MediaQuery.platformBrightnessOf(context));
      final a = widget.ajustes;
      return Scaffold(
        backgroundColor: e.base,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: FondoPainter(e))),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Volver',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.arrow_back, color: e.tinta),
                      ),
                      const SizedBox(width: 4),
                      Text('Ajustes', style: e.titulo(25)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Divisor(e),
                  const SizedBox(height: 18),
                  Text('Tema', style: e.titulo(15, c: e.suave)),
                  const SizedBox(height: 8),
                  _opcion(e, 'Como el móvil', 'Claro de día, oscuro de noche',
                      ModoTema.sistema),
                  _opcion(e, 'Pergamino', 'Tema claro', ModoTema.claro),
                  _opcion(e, 'Grimorio', 'Tema oscuro', ModoTema.oscuro),
                  const SizedBox(height: 18),
                  Text('Pantalla', style: e.titulo(15, c: e.suave)),
                  const SizedBox(height: 8),
                  Marco(
                    e,
                    padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('No apagar la pantalla',
                                  style: e.titulo(15)),
                              const SizedBox(height: 3),
                              Text(
                                'Mientras la app esté abierta',
                                style: e.texto(14.5, c: e.suave),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: a.pantallaEncendida,
                          onChanged: (v) => a.pantallaEncendida = v,
                          activeThumbColor: e.acentoTinta,
                          activeTrackColor: e.acento,
                          inactiveThumbColor: e.suave,
                          inactiveTrackColor: e.tarjeta,
                          trackOutlineColor: WidgetStatePropertyAll(e.borde),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Datos', style: e.titulo(15, c: e.suave)),
                  const SizedBox(height: 8),
                  Marco(
                    e,
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'La partida se guarda en este móvil. Guarda una '
                          'copia de vez en cuando por si acaso.',
                          style: e.texto(15.5, c: e.suave),
                        ),
                        const SizedBox(height: 12),
                        Boton(
                          'Guardar una copia',
                          icono: Icons.save_alt,
                          alTocar: _guardarCopia,
                        ),
                        const SizedBox(height: 8),
                        Boton(
                          'Importar una partida',
                          icono: Icons.file_open_outlined,
                          alTocar: _importar,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Vale el Excel bajado de la hoja de Google de la '
                          'app web, o una copia guardada aquí.',
                          style: e.texto(
                            14.5,
                            c: e.suave,
                            fs: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Boton(
                          'Cargar la biblioteca',
                          icono: Icons.local_library_outlined,
                          alTocar: _importarBiblioteca,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.partida.biblioteca.isEmpty
                              ? 'La biblioteca está vacía. Sale del mismo '
                                    'Excel (pestaña CATALOGO) y no toca la '
                                    'partida.'
                              : 'Hay ${widget.partida.biblioteca.length} conjuros en '
                                    'la biblioteca. Cargarla de nuevo no toca '
                                    'la partida.',
                          style: e.texto(
                            14.5,
                            c: e.suave,
                            fs: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Acerca de', style: e.titulo(15, c: e.suave)),
                  const SizedBox(height: 8),
                  Marco(
                    e,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('AppRol', style: e.titulo(20)),
                        const SizedBox(height: 3),
                        Text(
                          _version.isEmpty ? 'Versión…' : 'Versión $_version',
                          style: e.texto(15.5, c: e.suave),
                        ),
                        const SizedBox(height: 12),
                        ..._actualizacion(e),
                        const SizedBox(height: 14),
                        // La licencia de los iconos pide nombrar a sus autores.
                        Text(
                          'Iconos del menú: Lorc y Delapouite, de '
                          'game-icons.net (licencia CC BY 3.0). Letras: '
                          'Cinzel, Cinzel Decorative, EB Garamond y '
                          'Cormorant Garamond (licencia OFL).',
                          style: e.texto(13.5, c: e.suave),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  /// Elegir un fichero, enseñar lo que trae y, si se confirma, sustituir la
  /// partida. Lo que no se puede leer se dice; nunca se importa a medias.
  Future<void> _importar() async {
    final Map<String, dynamic> nueva;
    try {
      final fichero = await FilePicker.pickFile();
      if (fichero == null) return;
      nueva = leerPartida(await fichero.readAsBytes());
    } on FicheroNoValido catch (error) {
      if (mounted) aviso(context, error.motivo);
      return;
    } catch (_) {
      if (mounted) aviso(context, 'No se ha podido abrir el fichero.');
      return;
    }
    if (!mounted) return;
    final partida = widget.partida;
    final si = await confirmar(
      context,
      'El fichero trae: ${resumen(nueva)}.\n\n'
      '${partida.vacia ? 'Se cargará en la app.' : 'SUSTITUYE todo lo que hay ahora en la app. Si quieres conservarlo, guarda antes una copia.'}',
      si: 'Importar',
    );
    if (!si) return;
    partida.importar(nueva);
    await partida.guardarYa();
    if (mounted) aviso(context, 'Partida importada.');
  }

  /// Trae solo la biblioteca de conjuros del Excel: la partida no se toca.
  Future<void> _importarBiblioteca() async {
    final int cuantos;
    try {
      final fichero = await FilePicker.pickFile();
      if (fichero == null) return;
      cuantos = widget.partida.importarBiblioteca(
        leerPartida(await fichero.readAsBytes()),
      );
    } on FicheroNoValido catch (error) {
      if (mounted) aviso(context, error.motivo);
      return;
    } catch (_) {
      if (mounted) aviso(context, 'No se ha podido abrir el fichero.');
      return;
    }
    if (!mounted) return;
    setState(() {});
    aviso(
      context,
      cuantos == 0
          ? 'Ese fichero no trae la biblioteca (pestaña CATALOGO).'
          : 'Biblioteca cargada: $cuantos conjuros.',
    );
  }

  Future<void> _guardarCopia() async {
    try {
      final guardada = await FilePicker.saveFile(
        fileName: 'AppRol-partida-${hoy()}.json',
        bytes: utf8.encode(jsonEncode(widget.partida.aJson())),
        mimeType: 'application/json',
      );
      if (guardada != null && mounted) aviso(context, 'Copia guardada.');
    } catch (_) {
      if (mounted) aviso(context, 'No se ha podido guardar la copia.');
    }
  }

  Widget _opcion(Estilo e, String titulo, String detalle, ModoTema modo) =>
      _eleccion(
        e,
        titulo,
        detalle,
        widget.ajustes.tema == modo,
        () => widget.ajustes.tema = modo,
      );

  /// Una opción de una lista en la que se elige una sola.
  Widget _eleccion(
    Estilo e,
    String titulo,
    String detalle,
    bool on,
    VoidCallback alElegir,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: alElegir,
          child: Placa(
            e,
            on: on,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: e.titulo(15, c: on ? e.acentoTinta : e.tinta),
                      ),
                      Text(
                        detalle,
                        style: e.texto(
                          14.5,
                          c: on ? e.acentoTinta : e.suave,
                        ),
                      ),
                    ],
                  ),
                ),
                if (on) Icon(Icons.check, color: e.acentoTinta, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// El estado de las actualizaciones y el botón que toque.
  List<Widget> _actualizacion(Estilo e) {
    final u = widget.updater;
    Widget boton(String texto, VoidCallback alTocar, {bool on = false}) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: Placa(
            e,
            on: on,
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              texto,
              style: e.titulo(14, c: on ? e.acentoTinta : e.tinta),
            ),
          ),
        );
    Widget linea(String texto) =>
        Text(texto, style: e.texto(15.5, c: e.suave));

    if (!Updater.supported) {
      return [linea('Las actualizaciones automáticas solo están en Android.')];
    }
    final nueva = u.available;
    if (nueva != null) {
      return [
        linea('Hay una versión nueva: ${nueva.label}'),
        const SizedBox(height: 10),
        switch (u.step) {
          UpdateStep.downloading => linea(
            u.progress == null
                ? 'Descargando…'
                : 'Descargando… ${(u.progress! * 100).floor()} %',
          ),
          UpdateStep.installing => linea('Abriendo el instalador…'),
          UpdateStep.failed => boton(
            'No se pudo. Reintentar',
            u.install,
            on: true,
          ),
          UpdateStep.idle => boton('Actualizar', u.install, on: true),
        },
      ];
    }
    return [
      linea(
        u.checking
            ? 'Buscando versiones nuevas…'
            : u.checkFailed
            ? 'No se pudo comprobar. ¿Hay conexión?'
            : 'Tienes la última versión.',
      ),
      const SizedBox(height: 10),
      boton('Buscar actualizaciones', u.check),
    ];
  }
}
