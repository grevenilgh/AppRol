import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'fondo.dart';

// Las piezas con las que se montan las pantallas: página con cabecera,
// botones, campos de texto, interruptores, hojas que suben desde abajo y
// preguntas de confirmación. Todas visten el tema que haya puesto.
// No se usan los diálogos de Material tal cual: desentonan con el tema.

/// El tema elegido, al alcance de cualquier pantalla: `Tema.of(context)`.
class Tema extends InheritedWidget {
  const Tema({super.key, required this.estilo, required super.child});

  final Estilo estilo;

  static Estilo of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Tema>()?.estilo ?? pergamino;

  @override
  bool updateShouldNotify(Tema old) => old.estilo != estilo;
}

/// Una pantalla entera con el fondo del tema, la flecha de volver y título.
class Pagina extends StatelessWidget {
  const Pagina({
    super.key,
    required this.titulo,
    required this.children,
    this.acciones = const [],
  });

  final String titulo;
  final List<Widget> children;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Scaffold(
      backgroundColor: e.base,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: FondoPainter(e))),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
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
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: e.titulo(22),
                      ),
                    ),
                    ...acciones,
                  ],
                ),
                const SizedBox(height: 6),
                Divisor(e),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Un botón con forma de placa. [on] lo pinta como el principal.
class Boton extends StatelessWidget {
  const Boton(
    this.texto, {
    super.key,
    required this.alTocar,
    this.on = false,
    this.icono,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  });

  final String texto;
  final VoidCallback? alTocar;
  final bool on;
  final IconData? icono;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final color = on ? e.acentoTinta : e.tinta;
    return Semantics(
      button: true,
      label: texto,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: Opacity(
          opacity: alTocar == null ? 0.45 : 1,
          child: Placa(
            e,
            on: on,
            padding: padding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icono != null) ...[
                  Icon(icono, size: 17, color: color),
                  if (texto.isNotEmpty) const SizedBox(width: 6),
                ],
                if (texto.isNotEmpty)
                  ExcludeSemantics(
                    child: Text(texto, style: e.titulo(13, c: color)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El rótulo pequeño de encima de un campo o de una sección.
class Rotulo extends StatelessWidget {
  const Rotulo(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Text(texto, style: e.titulo(13, c: e.suave)),
    );
  }
}

/// Un campo para escribir, con su rótulo encima.
class Campo extends StatelessWidget {
  const Campo(
    this.rotulo,
    this.control, {
    super.key,
    this.lineas = 1,
    this.numero = false,
    this.pista = '',
    this.alCambiar,
    this.foco = false,
    this.mayusculas = TextCapitalization.sentences,
  });

  final String rotulo;
  final TextEditingController control;
  final int lineas;
  final bool numero;
  final String pista;
  final ValueChanged<String>? alCambiar;
  final bool foco;
  final TextCapitalization mayusculas;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: BorderSide(color: e.borde),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rotulo.isNotEmpty) Rotulo(rotulo),
        TextField(
          controller: control,
          autofocus: foco,
          onChanged: alCambiar,
          minLines: lineas,
          maxLines: lineas == 1 ? 1 : 12,
          textCapitalization: numero ? TextCapitalization.none : mayusculas,
          keyboardType: numero
              ? TextInputType.number
              : lineas > 1
              ? TextInputType.multiline
              : TextInputType.text,
          inputFormatters: numero
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          style: e.texto(17),
          cursorColor: e.acento,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: e.tarjeta,
            hintText: pista.isEmpty ? null : pista,
            hintStyle: e.texto(17, c: e.suave.withValues(alpha: 0.7)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            enabledBorder: borde,
            focusedBorder: borde.copyWith(
              borderSide: BorderSide(color: e.acento, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}

/// Oro, plata y cobre, para escribir un importe.
class CampoMonedas extends StatelessWidget {
  const CampoMonedas(this.oro, this.plata, this.cobre, {super.key});

  final TextEditingController oro;
  final TextEditingController plata;
  final TextEditingController cobre;

  /// Lo escrito en tres campos, en cobre.
  static int leer(
    TextEditingController oro,
    TextEditingController plata,
    TextEditingController cobre,
  ) => aCobre(
    int.tryParse(oro.text) ?? 0,
    int.tryParse(plata.text) ?? 0,
    int.tryParse(cobre.text) ?? 0,
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Campo('Oro', oro, numero: true, pista: '0')),
      const SizedBox(width: 8),
      Expanded(child: Campo('Plata', plata, numero: true, pista: '0')),
      const SizedBox(width: 8),
      Expanded(child: Campo('Cobre', cobre, numero: true, pista: '0')),
    ],
  );
}

/// Una línea con un interruptor a la derecha.
class Interruptor extends StatelessWidget {
  const Interruptor(
    this.titulo,
    this.valor,
    this.alCambiar, {
    super.key,
    this.detalle = '',
  });

  final String titulo;
  final String detalle;
  final bool valor;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: e.titulo(14.5)),
              if (detalle.isNotEmpty)
                Text(detalle, style: e.texto(14.5, c: e.suave)),
            ],
          ),
        ),
        Switch(
          value: valor,
          onChanged: alCambiar,
          activeThumbColor: e.acentoTinta,
          activeTrackColor: e.acento,
          inactiveThumbColor: e.suave,
          inactiveTrackColor: e.tarjeta,
          trackOutlineColor: WidgetStatePropertyAll(e.borde),
        ),
      ],
    );
  }
}

/// Elegir uno entre varios, como placas en fila que saltan de línea.
class Opciones<T> extends StatelessWidget {
  const Opciones({
    super.key,
    required this.valores,
    required this.elegido,
    required this.alElegir,
  });

  /// Cada valor con el texto que se enseña.
  final Map<T, String> valores;
  final T elegido;
  final ValueChanged<T> alElegir;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final v in valores.entries)
        Boton(
          v.value,
          on: v.key == elegido,
          alTocar: () => alElegir(v.key),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        ),
    ],
  );
}

/// Un contador con − y +, entre [min] y [max].
class Contador extends StatelessWidget {
  const Contador(
    this.valor,
    this.alCambiar, {
    super.key,
    this.min = 1,
    this.max = 999999,
  });

  final int valor;
  final ValueChanged<int> alCambiar;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final e = Tema.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Boton(
          '−',
          alTocar: valor > min ? () => alCambiar(valor - 1) : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        SizedBox(
          width: 64,
          child: Text(
            '$valor',
            textAlign: TextAlign.center,
            style: e.titulo(20),
          ),
        ),
        Boton(
          '+',
          alTocar: valor < max ? () => alCambiar(valor + 1) : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ],
    );
  }
}

/// Una hoja que sube desde abajo con el fondo del tema. Devuelve lo que la
/// hoja pase a `Navigator.pop`.
Future<T?> hoja<T>(
  BuildContext context, {
  required String titulo,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) {
    final e = Tema.of(context);
    return Padding(
      // Que el teclado no tape lo que se escribe.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: e.base,
            border: Border(top: BorderSide(color: e.borde, width: 2)),
            boxShadow: const [
              BoxShadow(color: Color(0x99000000), blurRadius: 18),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // La cabecera no se mueve con la lista: tirando de ella
                // hacia abajo se cierra la hoja, y lleva la X de cerrar.
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 7, 8, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            color: e.suave.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(child: Text(titulo, style: e.titulo(19))),
                          IconButton(
                            tooltip: 'Cerrar',
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: Icon(Icons.close, color: e.suave),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Divisor(e),
                      ),
                    ],
                  ),
                ),
                Flexible(child: _CuerpoDeHoja(builder)),
              ],
            ),
          ),
        ),
      ),
    );
  },
);

/// Lo de dentro de una hoja. Si es largo se desliza; y si, estando arriba
/// del todo, se sigue tirando hacia abajo, la hoja se cierra.
class _CuerpoDeHoja extends StatefulWidget {
  const _CuerpoDeHoja(this.builder);

  final WidgetBuilder builder;

  @override
  State<_CuerpoDeHoja> createState() => _CuerpoDeHojaState();
}

class _CuerpoDeHojaState extends State<_CuerpoDeHoja> {
  /// Lo que se lleva tirado hacia abajo de más en este gesto.
  double _tirado = 0;
  bool _cerrando = false;

  bool _alDeslizar(ScrollNotification n) {
    if (n is ScrollStartNotification || n is ScrollEndNotification) {
      _tirado = 0;
    } else if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0) {
      _tirado -= n.overscroll;
      if (_tirado > 60 && !_cerrando) {
        _cerrando = true;
        Navigator.of(context).maybePop();
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
    onNotification: _alDeslizar,
    child: SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: Builder(builder: widget.builder),
    ),
  );
}

/// Pregunta de sí o no. Devuelve true si se dijo que sí.
Future<bool> confirmar(
  BuildContext context,
  String pregunta, {
  String si = 'Sí',
  String no = 'Cancelar',
}) async =>
    await hoja<bool>(
      context,
      titulo: '¿Seguro?',
      builder: (context) {
        final e = Tema.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(pregunta, style: e.texto(17)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Boton(
                    no,
                    alTocar: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Boton(
                    si,
                    on: true,
                    alTocar: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ) ??
    false;

/// Un aviso breve abajo, que se va solo.
void aviso(BuildContext context, String texto) {
  final e = Tema.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto, style: e.texto(16, c: e.acentoTinta)),
        backgroundColor: e.acento,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 2400),
      ),
    );
}
