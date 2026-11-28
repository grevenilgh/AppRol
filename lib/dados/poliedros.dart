import 'dart:math';

// La geometría de los dados: sus vértices, sus caras y cómo girarlos para
// que caigan con un número arriba. Las coordenadas son las de la pantalla:
// x a la derecha, y hacia ABAJO y z hacia quien mira.

class V3 {
  const V3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  static const zero = V3(0, 0, 0);

  /// Hacia quien mira la pantalla.
  static const frente = V3(0, 0, 1);

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  V3 operator -() => V3(-x, -y, -z);

  double dot(V3 o) => x * o.x + y * o.y + z * o.z;

  V3 cross(V3 o) =>
      V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get largo => sqrt(dot(this));

  V3 get unidad {
    final l = largo;
    return l < 1e-12 ? const V3(1, 0, 0) : this * (1 / l);
  }
}

/// Un giro en el espacio (cuaternión unitario).
class Giro {
  const Giro(this.w, this.x, this.y, this.z);

  /// [angulo] radianes alrededor de [eje].
  factory Giro.eje(V3 eje, double angulo) {
    final e = eje.unidad;
    final s = sin(angulo / 2);
    return Giro(cos(angulo / 2), e.x * s, e.y * s, e.z * s);
  }

  /// El giro más corto que lleva la dirección [a] a la dirección [b].
  factory Giro.de(V3 a, V3 b) {
    final u = a.unidad;
    final v = b.unidad;
    final c = u.dot(v);
    if (c > 1 - 1e-9) return identidad;
    if (c < -1 + 1e-9) {
      // Opuestas: media vuelta alrededor de cualquier eje perpendicular.
      final eje = u.cross(u.x.abs() < 0.9 ? const V3(1, 0, 0) : const V3(0, 1, 0));
      return Giro.eje(eje, pi);
    }
    return Giro.eje(u.cross(v), acos(c));
  }

  final double w;
  final double x;
  final double y;
  final double z;

  static const identidad = Giro(1, 0, 0, 0);

  /// El mismo giro, limpio de los errores que se acumulan al encadenar
  /// muchos (la física encadena cientos por segundo).
  Giro get normal {
    final l = sqrt(w * w + x * x + y * y + z * z);
    return l < 1e-12 ? identidad : Giro(w / l, x / l, y / l, z / l);
  }

  /// Primero [o], luego este.
  Giro operator *(Giro o) => Giro(
    w * o.w - x * o.x - y * o.y - z * o.z,
    w * o.x + x * o.w + y * o.z - z * o.y,
    w * o.y - x * o.z + y * o.w + z * o.x,
    w * o.z + x * o.y - y * o.x + z * o.w,
  );

  V3 girar(V3 v) {
    final q = V3(x, y, z);
    final t = q.cross(v) * 2;
    return v + t * w + q.cross(t);
  }
}

/// Una cara: sus vértices en orden, su centro y hacia dónde mira.
class Cara {
  const Cara(this.vertices, this.centro, this.normal);

  final List<int> vertices;
  final V3 centro;
  final V3 normal;
}

/// Un dado: un poliedro convexo con el radio de sus vértices igual a 1.
class Poliedro {
  Poliedro._(this.caras, this.vertices, this.lados);

  /// Cuántas caras tiene el dado (4, 6, 8, 10, 12 o 20).
  final int caras;
  final List<V3> vertices;
  final List<Cara> lados;

  static final _hechos = <int, Poliedro>{};

  /// El poliedro del dado de [caras] caras. El d100 se tira con dos d10.
  static Poliedro de(int caras) =>
      _hechos.putIfAbsent(caras, () => _construir(caras));

  /// En el d4 el número que sale es el del VÉRTICE que queda arriba; en los
  /// demás, el de la cara.
  bool get porVertice => caras == 4;

  /// Hacia dónde mira, con el dado sin girar, lo que lleva el [valor]
  /// (de 1 a [caras]).
  V3 direccionDe(int valor) => porVertice
      ? vertices[valor - 1].unidad
      : lados[valor - 1].normal;

  /// El giro que deja el [valor] mirando a quien mira la pantalla, con el
  /// dado además girado [vuelta] radianes sobre sí mismo.
  Giro giroPara(int valor, double vuelta) =>
      Giro.eje(V3.frente, vuelta) * Giro.de(direccionDe(valor), V3.frente);

  static Poliedro _construir(int caras) {
    const fi = 1.618033988749895;
    final List<V3> v;
    switch (caras) {
      case 4:
        v = const [V3(1, 1, 1), V3(1, -1, -1), V3(-1, 1, -1), V3(-1, -1, 1)];
      case 6:
        v = [
          for (final x in const [-1.0, 1.0])
            for (final y in const [-1.0, 1.0])
              for (final z in const [-1.0, 1.0]) V3(x, y, z),
        ];
      case 8:
        v = const [
          V3(1, 0, 0), V3(-1, 0, 0), V3(0, 1, 0), //
          V3(0, -1, 0), V3(0, 0, 1), V3(0, 0, -1),
        ];
      case 10:
        // Trapezoedro pentagonal: dos puntas y un anillo en zigzag. La
        // altura del zigzag sale de exigir que las diez caras sean planas.
        const punta = 1.05;
        final c = punta * (1 - cos(pi / 5)) / (1 + cos(pi / 5));
        v = [
          const V3(0, 0, punta),
          const V3(0, 0, -punta),
          for (var k = 0; k < 10; k++)
            V3(cos(k * pi / 5), sin(k * pi / 5), k.isEven ? -c : c),
        ];
      case 12:
        v = [
          for (final x in const [-1.0, 1.0])
            for (final y in const [-1.0, 1.0])
              for (final z in const [-1.0, 1.0]) V3(x, y, z),
          for (final a in const [-1 / fi, 1 / fi])
            for (final b in const [-fi, fi]) ...[
              V3(0, a, b),
              V3(a, b, 0),
              V3(b, 0, a),
            ],
        ];
      case 20:
        v = [
          for (final a in const [-1.0, 1.0])
            for (final b in const [-fi, fi]) ...[
              V3(0, a, b),
              V3(a, b, 0),
              V3(b, 0, a),
            ],
        ];
      default:
        throw ArgumentError('No hay dado de $caras caras');
    }
    final radio = v.map((p) => p.largo).reduce(max);
    final vertices = [for (final p in v) p * (1 / radio)];
    final lados = _caras(vertices);
    assert(lados.length == caras, 'd$caras: salen ${lados.length} caras');
    return Poliedro._(caras, vertices, lados);
  }

  /// Las caras de un poliedro convexo, sacadas de sus vértices: un plano por
  /// tres vértices es una cara si todos los demás quedan del mismo lado.
  static List<Cara> _caras(List<V3> v) {
    const eps = 1e-6;
    final vistas = <String>{};
    final caras = <Cara>[];
    for (var a = 0; a < v.length; a++) {
      for (var b = a + 1; b < v.length; b++) {
        for (var c = b + 1; c < v.length; c++) {
          var n = (v[b] - v[a]).cross(v[c] - v[a]);
          if (n.largo < eps) continue;
          n = n.unidad;
          final d = n.dot(v[a]);
          final lado = [for (final p in v) n.dot(p) - d];
          if (lado.any((s) => s > eps) && lado.any((s) => s < -eps)) continue;
          final suyos = [
            for (var i = 0; i < v.length; i++)
              if (lado[i].abs() <= eps) i,
          ];
          if (!vistas.add(suyos.join(','))) continue;
          // La normal, hacia fuera (el centro del dado es el origen).
          if (d < 0) n = -n;
          final centro =
              suyos.map((i) => v[i]).reduce((p, q) => p + q) *
              (1 / suyos.length);
          // Los vértices, en orden alrededor del centro.
          final u = (v[suyos.first] - centro).unidad;
          final w = n.cross(u);
          suyos.sort((i, j) {
            double angulo(int k) {
              final r = v[k] - centro;
              return atan2(r.dot(w), r.dot(u));
            }

            return angulo(i).compareTo(angulo(j));
          });
          caras.add(Cara(suyos, centro, n));
        }
      }
    }
    return caras;
  }
}
