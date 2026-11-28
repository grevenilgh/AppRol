import 'dart:math';

import 'poliedros.dart';

// La física de la bandeja, sin nada de pantalla: dados con peso que caen,
// botan, ruedan, chocan con las paredes y entre ellos, y que se mueven con
// lo que mide el acelerómetro del móvil (inclinarlo, sacudirlo). El número
// que sale NO se decide de antemano: es el de la cara que queda arriba
// cuando el dado se para. Como cada lanzamiento empieza con el dado girado
// al azar (todas las posturas igual de probables), todas las caras tienen
// las mismas posibilidades.

/// Un dado sobre la mesa.
class DadoFisico {
  DadoFisico(this.poliedro, this.etiquetas);

  final Poliedro poliedro;

  /// Lo que pone en cada cara (o, en el d4, en cada vértice).
  final List<String> etiquetas;

  /// Dónde está, en píxeles dentro de la bandeja, y su altura sobre el
  /// fondo (0 = apoyado).
  double x = 0;
  double y = 0;
  double z = 0;
  double vx = 0;
  double vy = 0;
  double vz = 0;

  /// Cómo está girado y a qué velocidad gira (radianes por segundo).
  Giro giro = Giro.identidad;
  V3 w = V3.zero;

  /// Parado del todo, con una cara bien arriba.
  bool dormido = true;

  /// El d20 que no cuenta por la ventaja: se pinta apagado.
  bool apagado = false;

  double get rapidez => sqrt(vx * vx + vy * vy);

  /// El número que mira hacia arriba ahora mismo, de 1 en adelante.
  int get valor {
    var mejor = 1;
    var altura = -2.0;
    for (var v = 1; v <= poliedro.caras; v++) {
      final h = giro.girar(poliedro.direccionDe(v)).z;
      if (h > altura) {
        altura = h;
        mejor = v;
      }
    }
    return mejor;
  }
}

class Mesa {
  Mesa({Random? azar}) : _azar = azar ?? Random();

  final Random _azar;

  /// El hueco de la bandeja, en píxeles, y el radio de los dados.
  double ancho = 300;
  double alto = 400;
  double radio = 40;

  final dados = <DadoFisico>[];

  /// Hay una tirada en marcha: al pararse todos, cuenta como resultado.
  bool enTirada = false;

  /// Lo último que dijo el acelerómetro, en m/s² y en los ejes del móvil:
  /// la mano (sin la gravedad) y la gravedad.
  V3 _mano = V3.zero;
  V3 _gravedad = const V3(0, 0, 9.8);

  /// Se llama en cada golpe que se oiría, con su fuerza de 0 a 1.
  void Function(double fuerza)? alChocar;

  bool get todosDormidos => dados.every((d) => d.dormido);

  /// Cuántos píxeles por segundo² son 1 m/s². Sale del tamaño del dado para
  /// que se muevan igual de vivos en una pantalla grande que en una pequeña.
  double get _escala => radio * 22;

  // --- Colocar ---------------------------------------------------------------

  /// Cambia el tamaño de la bandeja y recoloca lo que se salga.
  void medir(double w, double h) {
    if (w == ancho && h == alto) return;
    final fx = w / ancho;
    final fy = h / alto;
    ancho = w;
    alto = h;
    _calcularRadio();
    for (final d in dados) {
      d.x = (d.x * fx).clamp(radio, max(radio, ancho - radio));
      d.y = (d.y * fy).clamp(radio, max(radio, alto - radio));
    }
  }

  ({int columnas, int filas}) get _rejilla {
    // Tantas columnas como pida la forma de la bandeja, para que las
    // casillas salgan lo más cuadradas (y los dados lo más grandes) posible.
    final n = max(1, dados.length);
    final columnas = sqrt(n * ancho / alto).ceil().clamp(1, n);
    return (columnas: columnas, filas: (n / columnas).ceil());
  }

  void _calcularRadio() {
    final r = _rejilla;
    radio = min(
      min(ancho / r.columnas, alto / r.filas) * 0.3,
      min(ancho, alto) * 0.125,
    );
  }

  /// Deja en la bandeja estos dados, quietos y repartidos, cada uno con su
  /// número más alto arriba (es solo para verlos antes de tirar).
  void poner(List<DadoFisico> nuevos) {
    dados
      ..clear()
      ..addAll(nuevos);
    enTirada = false;
    if (dados.isEmpty) return;
    _calcularRadio();
    final r = _rejilla;
    final casillas = [for (var i = 0; i < r.columnas * r.filas; i++) i]
      ..shuffle(_azar);
    for (var i = 0; i < dados.length; i++) {
      final d = dados[i];
      final c = casillas[i] % r.columnas;
      final f = casillas[i] ~/ r.columnas;
      d
        ..x = (c + 0.5 + (_azar.nextDouble() - 0.5) * 0.25) / r.columnas * ancho
        ..y = (f + 0.5 + (_azar.nextDouble() - 0.5) * 0.25) / r.filas * alto
        ..z = 0
        ..vx = 0
        ..vy = 0
        ..vz = 0
        ..w = V3.zero
        ..dormido = true
        ..apagado = false
        ..giro = d.poliedro.giroPara(
          d.poliedro.caras,
          _azar.nextDouble() * 2 * pi,
        );
    }
  }

  // --- Tirar -----------------------------------------------------------------

  /// Un giro cualquiera, con todas las posturas igual de probables.
  Giro _giroAlAzar() {
    double normal() {
      final u = max(_azar.nextDouble(), 1e-12);
      return sqrt(-2 * log(u)) * cos(2 * pi * _azar.nextDouble());
    }

    final q = [normal(), normal(), normal(), normal()];
    final l = sqrt(q.fold<double>(0, (a, b) => a + b * b));
    return Giro(q[0] / l, q[1] / l, q[2] / l, q[3] / l);
  }

  V3 _direccionAlAzar() => V3(
    _azar.nextDouble() - 0.5,
    _azar.nextDouble() - 0.5,
    _azar.nextDouble() - 0.5,
  ).unidad;

  /// Lanza todos los dados al aire, como al volcar un cubilete: cada uno
  /// con su empujón, su salto y su giro.
  void lanzar() {
    if (dados.isEmpty) return;
    enTirada = true;
    for (final d in dados) {
      final a = _azar.nextDouble() * 2 * pi;
      final fuerza = radio * (24 + _azar.nextDouble() * 22);
      d
        ..dormido = false
        ..apagado = false
        ..giro = _giroAlAzar()
        ..vx = cos(a) * fuerza
        ..vy = sin(a) * fuerza
        // Con este salto están casi medio segundo en el aire.
        ..vz = radio * (38 + _azar.nextDouble() * 16)
        ..w = _direccionAlAzar() * (18 + _azar.nextDouble() * 16);
    }
  }

  /// Lo que mide el acelerómetro: [mano] es el movimiento de la mano y
  /// [gravedad] hacia dónde cae todo, las dos en m/s² y en los ejes del
  /// móvil (x a la derecha, y hacia arriba de la pantalla, z hacia quien
  /// mira). Una sacudida fuerte despierta los dados y cuenta como tirada.
  void sentir(V3 mano, V3 gravedad) {
    _mano = mano;
    _gravedad = gravedad;
    final fuerza = mano.largo;
    if (fuerza < 5 || dados.isEmpty) return;
    for (final d in dados) {
      if (!d.dormido) continue;
      d
        ..dormido = false
        ..apagado = false
        ..giro = _giroAlAzar()
        ..w = _direccionAlAzar() * (6 + fuerza * 0.5);
    }
    if (fuerza > 8) enTirada = true;
  }

  // --- El paso de la física --------------------------------------------------

  /// Avanza [dt] segundos. Devuelve si queda algo moviéndose.
  bool paso(double dt) {
    if (dados.isEmpty) return false;
    // En trozos pequeños, para que un dado rápido no atraviese una pared.
    final trozos = (dt / 0.006).ceil().clamp(1, 8);
    final h = dt / trozos;
    for (var i = 0; i < trozos; i++) {
      for (final d in dados) {
        if (!d.dormido) _mover(d, h);
      }
      _choques();
    }
    return !todosDormidos;
  }

  void _mover(DadoFisico d, double dt) {
    final s = _escala;
    final r = radio;
    // Dentro del móvil que se sacude, el dado «siente» lo contrario de lo
    // que hace la mano: si la mano va a la derecha, él se queda atrás. En la
    // pantalla la y va hacia abajo, al revés que en el sensor.
    var ax = -_mano.x * s;
    var ay = _mano.y * s;
    // Inclinar el móvil lo hace resbalar cuesta abajo (suavizado: con el
    // móvil en la mano siempre hay algo de cuesta).
    ax += -_gravedad.x * s * 0.3;
    ay += _gravedad.y * s * 0.3;
    // Siempre algo de peso hacia el fondo, aunque el móvil esté de pie.
    final az = -9.8 * s * (0.55 + 0.45 * (_gravedad.z / 9.8).clamp(0.0, 1.0)) -
        _mano.z * s * 0.9;

    d.vx += ax * dt;
    d.vy += ay * dt;
    d.vz += az * dt;
    d.x += d.vx * dt;
    d.y += d.vy * dt;
    d.z += d.vz * dt;

    var enElSuelo = false;
    if (d.z <= 0) {
      d.z = 0;
      enElSuelo = true;
      if (d.vz < -r * 3) {
        // Bota: pierde fuerza y el golpe le cambia el giro.
        _golpe(-d.vz / (r * 22));
        d.vz = -d.vz * 0.5;
        d.vx *= 0.9;
        d.vy *= 0.9;
        d.w = d.w * 0.88 + _direccionAlAzar() * (d.vz / r * 0.35);
        enElSuelo = false;
      } else {
        d.vz = 0;
      }
    }
    // El «cristal» de arriba: sacudiendo no se salen de la caja.
    final techo = r * 7;
    if (d.z > techo) {
      d.z = techo;
      d.vz = -d.vz.abs() * 0.4;
    }

    // Las paredes.
    void pared(bool choca, void Function() rebote, double velocidad) {
      if (!choca) return;
      rebote();
      _golpe(velocidad.abs() / (r * 26));
      d.w = d.w * 0.75 + _direccionAlAzar() * (velocidad.abs() / r * 0.6);
    }

    pared(d.x < r, () {
      d.x = r;
      d.vx = d.vx.abs() * 0.58;
    }, d.vx);
    pared(d.x > ancho - r, () {
      d.x = ancho - r;
      d.vx = -d.vx.abs() * 0.58;
    }, d.vx);
    pared(d.y < r, () {
      d.y = r;
      d.vy = d.vy.abs() * 0.58;
    }, d.vy);
    pared(d.y > alto - r, () {
      d.y = alto - r;
      d.vy = -d.vy.abs() * 0.58;
    }, d.vy);

    // Que ni la sacudida más bestia lo dispare sin control.
    final tope = r * 60;
    final v = d.rapidez;
    if (v > tope) {
      d.vx *= tope / v;
      d.vy *= tope / v;
    }

    if (enElSuelo) {
      // Roce con el cuero: frena, y más cuanto más despacio va.
      final rapidez = d.rapidez;
      if (rapidez > 0) {
        final frena = (r * 11 + rapidez * 1.5) * dt;
        final queda = max(0.0, rapidez - frena) / rapidez;
        d.vx *= queda;
        d.vy *= queda;
      }
      // Rueda sin patinar: el giro sigue a lo que avanza.
      final rodando = V3(-d.vy, d.vx, d.w.z * 0.9) * (1 / r);
      final agarre = min(1.0, dt * 4.5);
      // El giro de peonza (sobre sí mismo, de pie) lo frena el roce con el
      // cuero: sin esto se quedaba bailando varios segundos.
      d.w = d.w * (1 - agarre) + V3(rodando.x, rodando.y, d.w.z * 0.3) * agarre;
      final peonza = d.w.z.abs();
      if (peonza > 0) {
        final queda = max(0.0, peonza - 5 * dt) / peonza;
        d.w = V3(d.w.x, d.w.y, d.w.z * queda);
      }
      _asentar(d, dt);
    } else {
      d.w = d.w * (1 - 0.08 * dt);
    }

    final giro = d.w.largo;
    if (giro > 1e-6) d.giro = (Giro.eje(d.w, giro * dt) * d.giro).normal;
  }

  /// Un dado no es una bola: cuando ya casi no avanza, cae sobre la cara
  /// que tiene más cerca del suelo y se queda quieto.
  void _asentar(DadoFisico d, double dt) {
    final r = radio;
    final rapidez = d.rapidez;
    if (rapidez > r * 0.9 || d.w.largo > 7 || _mano.largo > 4) return;
    final arriba = d.giro.girar(d.poliedro.direccionDe(d.valor));
    final falta = acos(arriba.z.clamp(-1.0, 1.0));
    if (falta > 1e-4) {
      final eje = arriba.cross(V3.frente);
      final cuanto = min(falta, dt * 10 * (falta + 0.12));
      if (eje.largo > 1e-9) {
        d.giro = (Giro.eje(eje, cuanto) * d.giro).normal;
      }
    }
    d.w = d.w * max(0.0, 1 - dt * 9);
    if (falta < 0.02 && rapidez < r * 0.3 && d.w.largo < 0.6) {
      d
        ..dormido = true
        ..vx = 0
        ..vy = 0
        ..vz = 0
        ..w = V3.zero
        ..giro = d.poliedro.giroPara(d.valor, _vueltaDe(d));
    }
  }

  /// Cuánto está girado el dado sobre sí mismo, para que al dejarlo
  /// exactamente plano no dé un salto.
  double _vueltaDe(DadoFisico d) {
    final plano = d.poliedro.giroPara(d.valor, 0);
    // Una dirección cualquiera pegada al dado, distinta de la de arriba.
    final marca = d.poliedro.direccionDe(d.valor == 1 ? 2 : 1);
    final ahora = d.giro.girar(marca);
    final base = plano.girar(marca);
    return atan2(ahora.y, ahora.x) - atan2(base.y, base.x);
  }

  /// Los dados no se atraviesan: se separan y se reparten el empujón.
  void _choques() {
    final r = radio;
    final minimo = r * 1.84;
    for (var i = 0; i < dados.length; i++) {
      for (var j = i + 1; j < dados.length; j++) {
        final a = dados[i];
        final b = dados[j];
        if (a.dormido && b.dormido) continue;
        if ((a.z - b.z).abs() > r * 1.3) continue;
        var dx = b.x - a.x;
        var dy = b.y - a.y;
        var dist = sqrt(dx * dx + dy * dy);
        if (dist >= minimo) continue;
        if (dist < 1e-6) {
          dx = 1;
          dy = 0;
          dist = 1;
        }
        final nx = dx / dist;
        final ny = dy / dist;
        final sobra = (minimo - dist) / 2;
        a.x -= nx * sobra;
        a.y -= ny * sobra;
        b.x += nx * sobra;
        b.y += ny * sobra;
        // Solo si se están acercando.
        final acerca = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny;
        if (acerca >= 0) continue;
        final impulso = -acerca * 0.82;
        a.vx -= nx * impulso;
        a.vy -= ny * impulso;
        b.vx += nx * impulso;
        b.vy += ny * impulso;
        _golpe(-acerca / (r * 30));
        final empuje = -acerca / r * 0.4;
        for (final d in [a, b]) {
          // Un golpe flojo no despierta a un dado que ya había caído.
          if (d.dormido && -acerca < r * 2.5) continue;
          d
            ..dormido = false
            ..w = d.w + _direccionAlAzar() * empuje;
        }
      }
    }
    // Tras separarlos, que ninguno quede metido en una pared.
    for (final d in dados) {
      d.x = d.x.clamp(r, max(r, ancho - r));
      d.y = d.y.clamp(r, max(r, alto - r));
    }
  }

  void _golpe(double fuerza) {
    if (fuerza > 0.12) alChocar?.call(fuerza.clamp(0.0, 1.0));
  }
}
