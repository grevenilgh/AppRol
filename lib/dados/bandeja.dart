import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'bandeja_fondo.dart';
import 'mesa.dart';
import 'modelos.dart';
import 'poliedros.dart';
import 'tirada.dart';

/// La bandeja con sus dados. Los dados tienen física de verdad (ver
/// [Mesa]): se tiran con [lanzamiento] o sacudiendo el móvil, se mueven con
/// lo que mide el acelerómetro y, al pararse, se lee qué número ha quedado
/// arriba en cada uno.
class Bandeja extends StatefulWidget {
  const Bandeja({
    super.key,
    required this.tapete,
    required this.modelo,
    required this.dados,
    required this.lanzamiento,
    this.apagados = const {},
    this.activa = true,
    this.reservaAbajo = 0,
    this.alEmpezar,
    this.alAcabar,
  });

  final Tapete tapete;

  /// El juego de dados elegido.
  final ModeloDado modelo;

  /// Los dados que hay en la bandeja. Al cambiar la lista se recolocan.
  final List<DadoDeMesa> dados;

  /// Un número que sube con cada tirada del botón: al cambiar, se lanzan.
  final int lanzamiento;

  /// Cuáles se pintan apagados (los d20 que no cuentan).
  final Set<int> apagados;

  /// Si se está viendo: solo entonces se escucha el sensor.
  final bool activa;

  /// Los píxeles de abajo que tapa el marcador del resultado.
  final double reservaAbajo;

  /// Una sacudida ha puesto los dados en marcha.
  final VoidCallback? alEmpezar;

  /// Se han parado todos: lo que ha quedado arriba en cada uno.
  final ValueChanged<List<int>>? alAcabar;

  @override
  State<Bandeja> createState() => _BandejaState();
}

class _BandejaState extends State<Bandeja> with SingleTickerProviderStateMixin {
  final _mesa = Mesa();

  /// Sube con cada fotograma de la física, para repintar solo los dados.
  final _cuadro = ValueNotifier<int>(0);

  late final Ticker _reloj = createTicker(_tic);
  Duration _antes = Duration.zero;

  StreamSubscription<AccelerometerEvent>? _sensor;
  List<double>? _gravedad;
  DateTime? _ultimaLectura;
  DateTime _ultimoToque = DateTime(0);

  @override
  void initState() {
    super.initState();
    _mesa.alChocar = _vibrar;
    _poner();
    if (widget.activa) _escuchar();
  }

  @override
  void didUpdateWidget(Bandeja old) {
    super.didUpdateWidget(old);
    if (!identical(widget.dados, old.dados)) _poner();
    if (widget.lanzamiento != old.lanzamiento) {
      _mesa.lanzar();
      _arrancar();
    }
    if (!setEquals(widget.apagados, old.apagados)) {
      for (var i = 0; i < _mesa.dados.length; i++) {
        _mesa.dados[i].apagado = widget.apagados.contains(i);
      }
      _cuadro.value++;
    }
    if (widget.activa != old.activa) {
      widget.activa ? _escuchar() : _callar();
    }
  }

  void _poner() {
    _mesa.poner([
      for (final d in widget.dados)
        DadoFisico(Poliedro.de(d.caras), d.etiquetas),
    ]);
    _cuadro.value++;
  }

  // --- El sensor -------------------------------------------------------------

  void _escuchar() {
    if (_sensor != null) return;
    // Solo en el móvil: en un ordenador no hay nada que agitar.
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      _sensor = accelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen(_leer, onError: (Object _) {}, cancelOnError: true);
    } catch (_) {
      // Sin sensor: quedan el botón y tocar la bandeja.
    }
  }

  void _callar() {
    _sensor?.cancel();
    _sensor = null;
    _gravedad = null;
    _ultimaLectura = null;
    _mesa.sentir(V3.zero, const V3(0, 0, 9.8));
  }

  /// El acelerómetro mide la gravedad más lo que se mueve la mano. La
  /// gravedad cambia despacio, así que un filtro la separa y lo que queda
  /// es la mano.
  void _leer(AccelerometerEvent e) {
    final ahora = DateTime.now();
    final medido = [e.x, e.y, e.z];
    final g = _gravedad;
    final antes = _ultimaLectura;
    _ultimaLectura = ahora;
    if (g == null || antes == null) {
      _gravedad = medido;
      return;
    }
    final dt = ahora.difference(antes).inMicroseconds / 1e6;
    final k = dt / (0.25 + dt);
    for (var i = 0; i < 3; i++) {
      g[i] += k * (medido[i] - g[i]);
    }
    final yaEstaba = _mesa.enTirada;
    _mesa.sentir(
      V3(medido[0] - g[0], medido[1] - g[1], medido[2] - g[2]),
      V3(g[0], g[1], g[2]),
    );
    if (!_mesa.todosDormidos) _arrancar();
    if (!yaEstaba && _mesa.enTirada) widget.alEmpezar?.call();
  }

  /// Un toquecito de vibración en los golpes, sin pasarse de seguidos.
  void _vibrar(double fuerza) {
    final ahora = DateTime.now();
    if (ahora.difference(_ultimoToque).inMilliseconds < 70) return;
    _ultimoToque = ahora;
    fuerza > 0.55
        ? HapticFeedback.lightImpact()
        : HapticFeedback.selectionClick();
  }

  // --- El reloj de la física -------------------------------------------------

  /// Corre solo mientras algo se mueve: con los dados quietos no se pinta.
  void _arrancar() {
    if (_reloj.isActive) return;
    _antes = Duration.zero;
    _reloj.start();
  }

  void _tic(Duration pasado) {
    final dt = ((pasado - _antes).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _antes = pasado;
    final sigue = _mesa.paso(dt);
    _cuadro.value++;
    if (sigue) return;
    _reloj.stop();
    if (_mesa.enTirada) {
      _mesa.enTirada = false;
      widget.alAcabar?.call([for (final d in _mesa.dados) d.valor]);
    }
  }

  @override
  void dispose() {
    _sensor?.cancel();
    _reloj.dispose();
    _cuadro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) {
      const margen = FondoBandejaPainter.marco + 2;
      // Abajo se deja libre la franja del marcador: los dados no ruedan
      // por debajo del resultado.
      _mesa.medir(
        max(40, caja.maxWidth - margen * 2),
        max(40, caja.maxHeight - margen * 2 - widget.reservaAbajo),
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          // La caja no cambia: se pinta una vez y no con cada fotograma.
          RepaintBoundary(
            child: CustomPaint(painter: FondoBandejaPainter(widget.tapete)),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: _DadosPainter(_mesa, widget.modelo, _cuadro, margen),
            ),
          ),
        ],
      );
    },
  );
}

class _DadosPainter extends CustomPainter {
  _DadosPainter(this.mesa, this.modelo, Listenable cuadro, this.margen)
    : super(repaint: cuadro);

  final Mesa mesa;
  final ModeloDado modelo;
  final double margen;

  @override
  void paint(Canvas c, Size s) {
    if (mesa.dados.isEmpty) return;
    c.save();
    c.clipRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(margen - 2),
        const Radius.circular(4),
      ),
    );
    c.translate(margen, margen);
    // Primero los de abajo: el que salta pasa por encima.
    final orden = [...mesa.dados]..sort((a, b) => a.z.compareTo(b.z));
    for (final d in orden) {
      _sombra(c, d);
    }
    for (final d in orden) {
      _dado(c, d);
    }
    c.restore();
  }

  void _sombra(Canvas c, DadoFisico d) {
    final r = mesa.radio;
    final o = Offset(d.x, d.y);
    // Una mancha suave y ancha, y otra oscura y pegada donde apoya. Al
    // subir el dado, las dos se alejan y se desdibujan.
    c.drawCircle(
      o + Offset(r * 0.22 + d.z * 0.5, r * 0.3 + d.z * 0.7),
      r * 0.98,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.3 + d.z * 0.4),
    );
    c.drawCircle(
      o + Offset(r * 0.07 + d.z * 0.5, r * 0.1 + d.z * 0.7),
      r * 0.84,
      Paint()
        ..color = Colors.black.withValues(
          alpha: (0.55 - d.z / r * 0.25).clamp(0.1, 0.55),
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.09 + d.z * 0.35),
    );
  }

  void _dado(Canvas c, DadoFisico d) => pintarDado3D(
    c,
    p: d.poliedro,
    giro: d.giro,
    etiquetas: d.etiquetas,
    o: Offset(d.x, d.y),
    // Lo que sube se acerca a quien mira: se ve un poco más grande.
    r: mesa.radio * (1 + d.z / (mesa.radio * 9)),
    modelo: modelo,
    apagado: d.apagado,
  );

  @override
  bool shouldRepaint(_DadosPainter old) =>
      old.mesa != mesa || old.modelo != modelo;
}
