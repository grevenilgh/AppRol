import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'ficha_adornos.dart';
import 'ficha_cabecera.dart';
import 'iconos.dart';
import 'personajes.dart';
import 'piezas.dart';

/// La cabecera de todas las secciones que van por personaje: su retrato
/// (al tocarlo se cambia la foto), la cinta con su nombre (al tocarla se
/// cambia de personaje), el emblema de su clase al fondo y los botones.
class CabeceraPersonaje extends StatelessWidget {
  const CabeceraPersonaje({
    super.key,
    required this.partida,
    required this.personaje,
    this.detalle,
    this.acciones = const [],
  });

  final Partida partida;
  final Personaje personaje;

  /// La línea de debajo del nombre. Si no se da, sale quién es.
  final String? detalle;
  final List<Widget> acciones;

  /// «Semielfo · Bardo Lvl. 7», o quién lo lleva si no hay ficha.
  static String quienEs(Partida partida, Personaje p) {
    final quien = [
      partida.dato(p.nombre, 'Raza'),
      partida.dato(p.nombre, 'Clase y nivel'),
    ].where((t) => t.isNotEmpty).join(' · ');
    return quien.isNotEmpty
        ? quien
        : p.esBaul
        ? 'El alijo del grupo'
        : p.jugador.isNotEmpty
        ? 'Lo lleva ${p.jugador}'
        : 'Personaje';
  }

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final p = personaje;
    final oscuro = e.brillo == Brightness.dark;
    final foto = partida.fotoDe(p.nombre);
    // El emblema de su clase, si la ficha la dice y se reconoce.
    final dibujo = p.esBaul
        ? null
        : dibujoDeClase(partida.dato(p.nombre, 'Clase y nivel'));
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: e.borde, width: 1.4),
        gradient: RadialGradient(
          center: const Alignment(-0.2, -0.2),
          radius: 2.2,
          colors: [
            Color.lerp(e.tarjeta, e.acento, oscuro ? 0.16 : 0.1)!,
            e.tarjeta,
            Color.lerp(e.tarjeta, Colors.black, oscuro ? 0.45 : 0.14)!,
          ],
        ),
        boxShadow: [
          BoxShadow(color: e.sombra, blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // El emblema de la clase, enorme y apagado, al fondo.
          if (dibujo != null)
            Positioned(
              right: 26,
              top: -18,
              child: Transform.rotate(
                angle: 0.3,
                child: IconoRol(
                  dibujo,
                  size: 104,
                  color: e.acento.withValues(alpha: oscuro ? 0.15 : 0.12),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(7, 5, 3, 5),
            child: Row(
              children: [
                if (p.esBaul)
                  Sello(
                    e,
                    size: 54,
                    child: Icon(Icons.inventory_2, color: Sello.tinta(e)),
                  )
                else
                  Semantics(
                    button: true,
                    label: 'Retrato',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => cambiarRetrato(context, partida, p),
                      child: Retrato(e, size: 54, foto: foto),
                    ),
                  ),
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Cambiar de personaje',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => elegirPersonaje(context, partida),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Cinta(
                            e,
                            baja: true,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    p.nombre,
                                    maxLines: 1,
                                    style: e.titulo(18, c: e.acentoTinta),
                                  ),
                                  Icon(
                                    Icons.expand_more,
                                    size: 20,
                                    color: e.acentoTinta,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (dibujo != null) ...[
                                IconoRol(dibujo, size: 16, color: e.acento),
                                const SizedBox(width: 5),
                              ],
                              Flexible(
                                child: Text(
                                  detalle ?? quienEs(partida, p),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: e.texto(
                                    15,
                                    c: e.suave,
                                    fs: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Los botones, uno encima de otro y apretados, para dejarle
                // el ancho al nombre.
                if (acciones.isNotEmpty)
                  IconButtonTheme(
                    data: IconButtonThemeData(
                      style: IconButton.styleFrom(
                        minimumSize: const Size(34, 40),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: acciones,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Poner, cambiar o quitar el retrato de [p]: una foto de la galería, que
/// se guarda reducida dentro de la partida.
Future<void> cambiarRetrato(
  BuildContext context,
  Partida partida,
  Personaje p,
) async {
  if (partida.fotoDe(p.nombre) != null) {
    final otra = await hoja<bool>(
      context,
      titulo: 'Retrato de ${p.nombre}',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Boton(
            'Elegir otra foto',
            icono: Icons.photo_library_outlined,
            on: true,
            alTocar: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          Boton(
            'Quitar el retrato',
            icono: Icons.delete_outline,
            alTocar: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    if (otra == null) return;
    if (!otra) return partida.ponerFoto(p.nombre, null);
  }
  try {
    final fichero = await FilePicker.pickFile(type: FileType.image);
    if (fichero == null) return;
    partida.ponerFoto(p.nombre, await reducirFoto(await fichero.readAsBytes()));
  } catch (_) {
    if (context.mounted) aviso(context, 'No se ha podido usar esa imagen.');
  }
}

/// Lo que sale en una sección por personaje cuando aún no hay ninguno.
class SinPersonajes extends StatelessWidget {
  const SinPersonajes({
    super.key,
    required this.titulo,
    required this.icono,
    required this.partida,
    required this.engranaje,
  });

  final String titulo;
  final IconData icono;
  final Partida partida;
  final Widget engranaje;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(titulo, style: e.titulo(25))),
            engranaje,
          ],
        ),
        const SizedBox(height: 6),
        Divisor(e),
        const SizedBox(height: 24),
        Marco(
          e,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Emblema(e, icono, size: 64)),
              const SizedBox(height: 14),
              Text(
                'Aún no hay nadie',
                textAlign: TextAlign.center,
                style: e.titulo(18),
              ),
              const SizedBox(height: 8),
              Text(
                'Crea tu primer personaje en la sección Objetos, o importa '
                'tu partida desde Ajustes.',
                textAlign: TextAlign.center,
                style: e.texto(16, c: e.suave),
              ),
              const SizedBox(height: 16),
              Boton(
                'Crear personaje',
                on: true,
                alTocar: () => editarPersonaje(context, partida, null),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Una chapita: una palabra con su borde. [fuerte] la resalta.
class Chapa extends StatelessWidget {
  const Chapa(this.texto, {super.key, this.fuerte = false});

  final String texto;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: fuerte ? e.acento.withValues(alpha: 0.13) : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fuerte ? e.acento : e.borde),
      ),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: e.texto(
          13.5,
          c: fuerte ? e.tinta : e.suave,
          w: fuerte ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

/// Una pestaña de las de arriba de una lista.
class Pestana extends StatelessWidget {
  const Pestana(
    this.texto, {
    super.key,
    required this.on,
    required this.alTocar,
  });

  final String texto;
  final bool on;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Semantics(
      button: true,
      selected: on,
      label: texto,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: Placa(
          e,
          on: on,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
          // Si no cabe se encoge un poco en vez de cortarse (con cinco
          // pestañas, en un móvil estrecho).
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                texto,
                maxLines: 1,
                style: e.titulo(11.5, c: on ? e.acentoTinta : e.suave),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El botón redondo de añadir, abajo a la derecha.
class BotonAnadir extends StatelessWidget {
  const BotonAnadir(this.rotulo, {super.key, required this.alTocar});

  final String rotulo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final visible = EscondeAlBajar.visible(context);
    return Positioned(
      right: 0,
      bottom: 14,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 1.6),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: Semantics(
              button: true,
              label: rotulo,
              child: GestureDetector(
                onTap: alTocar,
                child: Sello(
                  e,
                  size: 62,
                  child: Icon(Icons.add, size: 30, color: Sello.tinta(e)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Esconde el botón «+» ([BotonAnadir]) mientras se baja por una lista y lo
/// vuelve a sacar al subir o al llegar al final: así no tapa lo de debajo.
/// Va una vez, alrededor de todas las secciones (en Inicio).
class EscondeAlBajar extends StatefulWidget {
  const EscondeAlBajar({super.key, required this.child, this.seccion = 0});

  final Widget child;

  /// Al cambiar de sección vuelve a salir.
  final int seccion;

  static bool visible(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Visible>()?.visible ?? true;

  @override
  State<EscondeAlBajar> createState() => _EscondeAlBajarState();
}

class _EscondeAlBajarState extends State<EscondeAlBajar> {
  var _visible = true;

  @override
  void didUpdateWidget(EscondeAlBajar old) {
    super.didUpdateWidget(old);
    if (old.seccion != widget.seccion) _visible = true;
  }

  void _poner(bool v) {
    if (v != _visible) setState(() => _visible = v);
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) {
          final m = n.metrics;
          if (m.axis != Axis.vertical) return false;
          final d = n.scrollDelta ?? 0;
          if (m.pixels >= m.maxScrollExtent - 4 || m.pixels <= 0) {
            _poner(true);
          } else if (d > 2) {
            _poner(false);
          } else if (d < -2) {
            _poner(true);
          }
          return false;
        },
        child: _Visible(visible: _visible, child: widget.child),
      );
}

class _Visible extends InheritedWidget {
  const _Visible({required this.visible, required super.child});

  final bool visible;

  @override
  bool updateShouldNotify(_Visible old) => old.visible != visible;
}

/// Lo que sale cuando una sección está vacía: un emblema grande, una frase
/// y, si se da, un botón para empezar. Mejor que un hueco con una línea.
class Vacio extends StatelessWidget {
  const Vacio({
    super.key,
    required this.dibujo,
    required this.titulo,
    this.texto = '',
    this.boton,
    this.alTocar,
  });

  final String dibujo;
  final String titulo;
  final String texto;
  final String? boton;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 34, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Emblema(e, Icons.auto_stories_outlined, dibujo: dibujo, size: 104),
          const SizedBox(height: 16),
          Text(titulo, textAlign: TextAlign.center, style: e.titulo(19)),
          if (texto.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: e.texto(16, c: e.suave, fs: FontStyle.italic),
            ),
          ],
          const SizedBox(height: 10),
          Divisor(e),
          if (boton != null && alTocar != null) ...[
            const SizedBox(height: 14),
            Boton(boton!, icono: Icons.add, on: true, alTocar: alTocar),
          ],
        ],
      ),
    );
  }
}
