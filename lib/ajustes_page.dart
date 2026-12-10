import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'adornos.dart';
import 'ajustes.dart';
import 'datos/copia_drive.dart';
import 'datos/importar.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'estilo.dart';
import 'fondo.dart';
import 'piezas.dart';
import 'tema_miniatura.dart';
import 'updater.dart';

/// Ajustes: el tema, la pantalla encendida y, en «Acerca de», la versión y
/// las actualizaciones.
class AjustesPage extends StatefulWidget {
  const AjustesPage({
    super.key,
    required this.ajustes,
    required this.updater,
    required this.partida,
    this.copia,
  });

  final Ajustes ajustes;
  final Updater updater;
  final Partida partida;
  final CopiaDrive? copia;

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
    listenable: Listenable.merge([
      widget.ajustes,
      widget.updater,
      ?widget.copia,
    ]),
    builder: (context, _) {
      // El tema se pide aquí para que cambie al momento de tocarlo.
      final e = Tema.of(context);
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
                  // Plegado: el tema de ahora, y al tocar sube la hoja con
                  // todos (con 14 temas, Ajustes se hacía larguísimo).
                  _temaPlegado(e, a),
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
                              Text(
                                'No apagar la pantalla',
                                style: e.titulo(15),
                              ),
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
                      ],
                    ),
                  ),
                  if (widget.copia case final copia?) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Copia en Google Drive',
                      style: e.titulo(15, c: e.suave),
                    ),
                    const SizedBox(height: 8),
                    Marco(
                      e,
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _drive(e, copia),
                      ),
                    ),
                  ],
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
                          'Iconos: Lorc, Delapouite y Carl Olsen, de '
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
    final Uint8List bytes;
    try {
      final fichero = await FilePicker.pickFile();
      if (fichero == null) return;
      bytes = await fichero.readAsBytes();
    } catch (_) {
      if (mounted) aviso(context, 'No se ha podido abrir el fichero.');
      return;
    }
    await _importarBytes(bytes);
  }

  /// Enseña lo que trae [bytes] y, si se confirma, sustituye la partida.
  Future<void> _importarBytes(Uint8List bytes) async {
    final Map<String, dynamic> nueva;
    try {
      nueva = leerPartida(bytes);
    } on FicheroNoValido catch (error) {
      if (mounted) aviso(context, error.motivo);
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

  // --- Copia en Google Drive ------------------------------------------------

  List<Widget> _drive(Estilo e, CopiaDrive copia) {
    final ultima = copia.ultima;
    final cuando = ultima == null
        ? 'aún ninguna'
        : fechaDe(ultima) == hoy()
        ? 'hoy a las ${_hora(ultima)}'
        : '${fechaBonita(fechaDe(ultima))} a las ${_hora(ultima)}';
    if (!copia.activa) {
      return [
        Text(
          'Guarda la partida sola en tu Google Drive, en la carpeta '
          '«Grimorio»: una copia cada día que juegues, y se quedan las de '
          'los últimos ${CopiaDrive.dias}. La app solo ve lo que ella guarda '
          'allí, nada más de tu Drive.',
          style: e.texto(15.5, c: e.suave),
        ),
        const SizedBox(height: 12),
        Boton(
          'Conectar con Google Drive',
          icono: Icons.add_to_drive,
          on: true,
          alTocar: copia.subiendo ? null : () => _conectar(copia),
        ),
      ];
    }
    return [
      Text(
        copia.cuenta.isEmpty
            ? 'Guardando en tu Google Drive.'
            : 'Guardando en el Drive de ${copia.cuenta}.',
        style: e.texto(15.5),
      ),
      const SizedBox(height: 3),
      Text(
        copia.subiendo ? 'Subiendo la copia…' : 'Última copia: $cuando.',
        style: e.texto(15, c: e.suave),
      ),
      if (copia.error.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(copia.error, style: e.texto(15, c: e.acento)),
      ],
      const SizedBox(height: 12),
      Boton(
        'Copiar ahora',
        icono: Icons.cloud_upload_outlined,
        alTocar: copia.subiendo ? null : () => _copiarAhora(copia),
      ),
      const SizedBox(height: 8),
      Boton(
        'Recuperar una copia',
        icono: Icons.restore,
        alTocar: () => _recuperar(copia),
      ),
      const SizedBox(height: 8),
      Boton(
        'Dejar de guardar en Drive',
        icono: Icons.cloud_off_outlined,
        alTocar: () => _desconectar(copia),
      ),
    ];
  }

  static String _hora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')}';

  Future<void> _conectar(CopiaDrive copia) async {
    try {
      await copia.conectar();
      if (mounted) aviso(context, 'Conectado. Primera copia guardada.');
    } on FalloDrive catch (e) {
      if (mounted) aviso(context, e.motivo);
    } catch (_) {
      if (mounted) aviso(context, 'No se ha podido conectar con Google Drive.');
    }
  }

  Future<void> _copiarAhora(CopiaDrive copia) async {
    try {
      await copia.copiarAhora();
      if (mounted) aviso(context, 'Copia guardada en Drive.');
    } on FalloDrive catch (e) {
      if (mounted) aviso(context, e.motivo);
    }
  }

  Future<void> _desconectar(CopiaDrive copia) async {
    final si = await confirmar(
      context,
      'La app dejará de guardar copias en tu Drive. Las que ya están allí '
      'no se borran.',
      si: 'Dejar de guardar',
    );
    if (si) await copia.desconectar();
  }

  /// Elegir una de las copias de Drive y cargarla (preguntando antes).
  Future<void> _recuperar(CopiaDrive copia) async {
    final List<CopiaRemota> lista;
    try {
      lista = await copia.copias();
    } on FalloDrive catch (e) {
      if (mounted) aviso(context, e.motivo);
      return;
    } catch (_) {
      if (mounted) {
        aviso(context, 'No se ha podido mirar Drive (¿sin conexión?).');
      }
      return;
    }
    if (!mounted) return;
    if (lista.isEmpty) {
      aviso(context, 'Aún no hay ninguna copia en Drive.');
      return;
    }
    final elegida = await hoja<CopiaRemota>(
      context,
      titulo: 'Recuperar una copia',
      builder: (context) {
        final e = Tema.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Elige el día. Antes de cambiar nada te digo lo que trae.',
              style: e.texto(15.5, c: e.suave),
            ),
            const SizedBox(height: 10),
            for (final c in lista)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Boton(
                  [
                    fechaBonita(c.nombre.substring('Grimorio-'.length)),
                    if (c.cuando != null) 'a las ${_hora(c.cuando!)}',
                    if (c.bytes > 0) '· ${(c.bytes / 1024).ceil()} KB',
                  ].join(' '),
                  alTocar: () => Navigator.of(context).pop(c),
                ),
              ),
          ],
        );
      },
    );
    if (elegida == null) return;
    final Uint8List bytes;
    try {
      bytes = await copia.bajar(elegida);
    } catch (_) {
      if (mounted) aviso(context, 'No se ha podido bajar esa copia.');
      return;
    }
    await _importarBytes(bytes);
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

  /// El tema, plegado: una fila con la miniatura del que se ve ahora y lo
  /// elegido. Al tocarla sube una hoja con todas las opciones.
  Widget _temaPlegado(Estilo e, Ajustes a) {
    final fijo = a.temaFijo;
    final elegido = temas.where((t) => t.id == fijo).firstOrNull;
    final (titulo, detalle) = switch (fijo) {
      null => ('Como el móvil', 'Ahora: ${e.nombre}'),
      segunPersonaje => ('Según el personaje', 'Ahora: ${e.nombre}'),
      _ => (elegido?.nombre ?? e.nombre, elegido?.descripcion ?? ''),
    };
    return Semantics(
      button: true,
      label: 'Cambiar el tema',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _elegirTema(a),
        child: Marco(
          e,
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: SizedBox(
                  width: 58,
                  height: 58 * 330 / 200,
                  child: MiniaturaTema(e),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: e.titulo(16)),
                    if (detalle.isNotEmpty)
                      Text(detalle, style: e.texto(14.5, c: e.suave)),
                    const SizedBox(height: 6),
                    Text(
                      'Tocar para cambiarlo',
                      style: e.texto(13.5, c: e.acento, fs: FontStyle.italic),
                    ),
                  ],
                ),
              ),
              Icon(Icons.expand_more, color: e.acento),
            ],
          ),
        ),
      ),
    );
  }

  /// La hoja para elegir tema: las dos opciones automáticas y los temas en
  /// miniatura, de dos en dos. Elegir cierra la hoja.
  Future<void> _elegirTema(Ajustes a) => hoja<void>(
    context,
    titulo: 'Tema',
    builder: (context) {
      final e = Tema.of(context);
      void cerrar() => Navigator.of(context).pop();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _eleccion(
            e,
            'Como el móvil',
            'Pergamino de día, Grimorio de noche',
            a.temaFijo == null,
            () {
              a.temaFijo = null;
              cerrar();
            },
          ),
          _eleccion(
            e,
            'Según el personaje',
            'El tema de su clase: cambia al cambiar de personaje',
            a.temaFijo == segunPersonaje,
            () {
              a.temaFijo = segunPersonaje;
              cerrar();
            },
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < temas.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _miniatura(e, temas[i], a, despues: cerrar)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < temas.length
                        ? _miniatura(e, temas[i + 1], a, despues: cerrar)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );

  /// Un tema en miniatura (cómo queda la app con él), su nombre y su
  /// descripción. El elegido lleva un marco del color de acento y una marca.
  Widget _miniatura(Estilo e, Estilo t, Ajustes a, {VoidCallback? despues}) {
    final on = a.temaFijo == t.id;
    return Semantics(
      button: true,
      selected: on,
      label: 'Tema ${t.nombre}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          a.temaFijo = t.id;
          despues?.call();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: on ? e.acento : e.borde.withValues(alpha: 0.35),
                boxShadow: [
                  BoxShadow(
                    color: e.sombra,
                    blurRadius: on ? 10 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 200 / 330,
                      child: MiniaturaTema(t),
                    ),
                    if (on)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: e.acento,
                          ),
                          child: Icon(
                            Icons.check,
                            size: 16,
                            color: e.acentoTinta,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.nombre,
              textAlign: TextAlign.center,
              style: e.titulo(14, c: on ? e.acento : e.tinta),
            ),
            Text(
              t.descripcion.isNotEmpty
                  ? t.descripcion
                  : (t.brillo == Brightness.dark
                        ? 'Tema oscuro'
                        : 'Tema claro'),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: e.texto(13, c: e.suave),
            ),
          ],
        ),
      ),
    );
  }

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
                        style: e.texto(14.5, c: on ? e.acentoTinta : e.suave),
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
    Widget linea(String texto) => Text(texto, style: e.texto(15.5, c: e.suave));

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
