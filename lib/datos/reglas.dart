import 'modelo.dart';
import 'partida.dart';

// Las cuentas de la hoja de personaje de D&D 5e (SRD 5.1), como las hace la
// hoja oficial rellenable:
//  - modificador = (puntuación − 10) / 2, redondeando hacia abajo;
//  - bonificador por competencia según el nivel: +2 (1-4), +3 (5-8)…;
//  - salvación y habilidad = modificador + competencia si es competente
//    (el doble con pericia);
//  - iniciativa = modificador de Destreza;
//  - percepción pasiva = 10 + Percepción;
//  - CD de conjuros = 8 + competencia + modificador de la aptitud mágica;
//  - ataque de conjuros = competencia + ese modificador.
//
// Lo apuntado a mano se respeta: los extras («+1 capa») se suman aparte y
// una tirada se puede FIJAR a mano. La app web no calculaba nada; aquí se
// calcula porque el usuario lo pidió (2026-12-10), pero los datos se
// siguen guardando como texto con las mismas columnas de la hoja.

/// Las seis características, con su abreviatura de la hoja.
const caracteristicas = [
  ('Fuerza', 'Fue'),
  ('Destreza', 'Des'),
  ('Constitución', 'Con'),
  ('Inteligencia', 'Int'),
  ('Sabiduría', 'Sab'),
  ('Carisma', 'Car'),
];

/// Las 18 habilidades, en el orden de la hoja en español, con el nombre
/// que usan la ficha y el importador y su característica.
const habilidadesDeLaHoja = [
  ('Acrobacias (Des)', 'Destreza'),
  ('Atletismo (Fue)', 'Fuerza'),
  ('C. Arcano (Int)', 'Inteligencia'),
  ('Engaño (Car)', 'Carisma'),
  ('Historia (Int)', 'Inteligencia'),
  ('Interpretación (Car)', 'Carisma'),
  ('Intimidación (Car)', 'Carisma'),
  ('Investigación (Int)', 'Inteligencia'),
  ('Juego de manos (Des)', 'Destreza'),
  ('Medicina (Sab)', 'Sabiduría'),
  ('Naturaleza (Int)', 'Inteligencia'),
  ('Percepción (Sab)', 'Sabiduría'),
  ('Perspicacia (Sab)', 'Sabiduría'),
  ('Persuasión (Car)', 'Carisma'),
  ('Religión (Int)', 'Inteligencia'),
  ('Sigilo (Des)', 'Destreza'),
  ('Supervivencia (Sab)', 'Sabiduría'),
  ('T. con animales (Sab)', 'Sabiduría'),
];

/// Otros nombres con los que puede venir apuntada una habilidad.
const _otrosNombres = {
  'conocimientoarcano': 'c.arcano',
  'arcano': 'c.arcano',
  'tratoconanimales': 't.conanimales',
  'juegodemanos': 'juegodemanos',
};

/// La clave para comparar nombres de habilidad: sin la característica
/// entre paréntesis, sin acentos ni espacios.
String claveHabilidad(String nombre) {
  final n = norm(sinAtributo(nombre));
  return _otrosNombres[n] ?? n;
}

/// Modificador de una puntuación: (p − 10) / 2 hacia abajo.
int modificador(int puntuacion) => ((puntuacion - 10) / 2).floor();

/// El nivel total que dice «Clase y nivel»: «Bardo Lvl. 7» → 7,
/// «Guerrero 3 / Mago 2» → 5. Null si no trae ningún número.
int? nivelDe(String claseYNivel) {
  final ns = RegExp(r'\d+')
      .allMatches(claseYNivel)
      .map((m) => int.parse(m[0]!))
      .where((n) => n >= 1 && n <= 20)
      .toList();
  if (ns.isEmpty) return null;
  final total = ns.fold<int>(0, (a, b) => a + b);
  return total.clamp(1, 20);
}

/// Bonificador por competencia de un nivel: +2 a +6.
int competenciaPorNivel(int nivel) => 2 + (nivel.clamp(1, 20) - 1) ~/ 4;

String conSigno(int n) => n >= 0 ? '+$n' : '$n';

/// Una salvación o habilidad, con su cuenta.
class Tirada {
  Tirada({
    required this.nombre,
    required this.caracteristica,
    required this.competente,
    required this.pericia,
    required this.fija,
    required this.extra,
    required this.escrito,
    required this.calculado,
    required this.linea,
  });

  final String nombre;

  /// La característica de la que sale («Destreza»).
  final String caracteristica;
  final bool competente;

  /// Pericia: suma la competencia dos veces.
  final bool pericia;

  /// Puesta a mano: manda lo escrito, no la cuenta.
  final bool fija;

  /// Lo anotado aparte («+1 capa»): se suma al tirar, no a la cuenta.
  final String extra;

  /// El modificador que está escrito en la ficha («+6»), si hay.
  final String escrito;

  /// La cuenta; null si falta la puntuación.
  final int? calculado;

  /// La línea de la ficha de la que sale, si existe.
  final DatoFicha? linea;

  /// Lo que vale: lo escrito si está fijada; si no, la cuenta (y si no se
  /// puede hacer la cuenta, lo escrito).
  int? get valor => fija || calculado == null
      ? (escrito.isEmpty ? null : Partida.numeroDe(escrito))
      : calculado;

  /// Lo escrito no coincide con la cuenta (y no está fijada a mano).
  bool get noCuadra =>
      !fija &&
      calculado != null &&
      escrito.isNotEmpty &&
      Partida.numeroDe(escrito) != calculado;

  /// Cómo se guarda en la ficha: «+6 · competente;+1 capa», como la hoja
  /// de la web, más «pericia» o «fijo» si hace falta.
  String texto({int? valor}) {
    final v = valor ?? this.valor;
    return [
      [
        v == null ? '' : conSigno(v),
        if (pericia) 'pericia' else if (competente) 'competente',
      ].where((x) => x.isNotEmpty).join(' · '),
      if (extra.isNotEmpty) extra,
      if (fija) 'fijo',
    ].where((x) => x.isNotEmpty).join(';');
  }
}

/// Lee lo que hay escrito en una línea de tirada: el modificador, si es
/// competente, pericia, fija y los extras.
({String mod, bool competente, bool pericia, bool fija, String extra})
leerTirada(String valor) {
  var pericia = false;
  var fija = false;
  // «pericia» y «fijo» son palabras sueltas entre separadores.
  final limpio = valor
      .split(RegExp(r'\s*[;·|]\s*'))
      .where((t) {
        final x = paraBuscar(t.trim());
        if (x == 'pericia' || x == 'experto' || x == 'experta') {
          pericia = true;
          return false;
        }
        if (x == 'fijo' || x == 'fija' || x == 'a mano') {
          fija = true;
          return false;
        }
        return true;
      })
      .join(';');
  final t = partirTirada(limpio);
  return (
    mod: t.mod,
    competente: t.competente || pericia,
    pericia: pericia,
    fija: fija,
    extra: t.extra,
  );
}

/// Las cuentas de la ficha de un personaje.
class Reglas {
  Reglas(this.partida, this.nombre);

  final Partida partida;
  final String nombre;

  String _dato(String campo, {String? bloque}) =>
      partida.lineaFicha(nombre, campo, bloque: bloque)?.valor ?? '';

  /// La puntuación de una característica: el primer número de lo escrito
  /// («16 (+3)» → 16).
  int? puntuacion(String caracteristica) {
    final m = RegExp(r'^\s*(\d+)')
        .firstMatch(_dato(caracteristica, bloque: 'Atributos'));
    return m == null ? null : int.parse(m[1]!);
  }

  /// El modificador de una característica, por la cuenta.
  int? mod(String caracteristica) {
    final p = puntuacion(caracteristica);
    return p == null ? null : modificador(p);
  }

  /// El modificador escrito entre paréntesis («16 (+3)» → +3), si hay.
  int? modEscrito(String caracteristica) {
    final m = RegExp(r'\(\s*([+\-−]?\d+)\s*\)')
        .firstMatch(_dato(caracteristica, bloque: 'Atributos'));
    return m == null ? null : Partida.numeroDe(m[1]!);
  }

  int? get nivel => nivelDe(_dato('Clase y nivel', bloque: 'Identidad'));

  /// Por la cuenta del nivel.
  int? get competenciaCalculada {
    final n = nivel;
    return n == null ? null : competenciaPorNivel(n);
  }

  /// La que vale: la del nivel; si no se sabe el nivel, la escrita.
  int? get competencia {
    final c = competenciaCalculada;
    if (c != null) return c;
    final e = _dato('Bonificador por competencia');
    return e.isEmpty ? null : Partida.numeroDe(e);
  }

  Tirada _tirada(String bloque, String campo, String caracteristica) {
    final linea = bloque == 'Habilidades'
        ? partida
              .fichaDe(nombre)
              .where(
                (f) =>
                    norm(f.bloque) == norm(bloque) &&
                    claveHabilidad(f.campo) == claveHabilidad(campo),
              )
              .firstOrNull
        : partida.lineaFicha(nombre, campo, bloque: bloque);
    final t = leerTirada(linea?.valor ?? '');
    final m = mod(caracteristica);
    final c = competencia ?? 0;
    final calculado = m == null
        ? null
        : m + (t.pericia ? 2 * c : (t.competente ? c : 0));
    return Tirada(
      nombre: campo,
      caracteristica: caracteristica,
      competente: t.competente,
      pericia: t.pericia,
      fija: t.fija,
      extra: t.extra,
      escrito: t.mod,
      calculado: calculado,
      linea: linea,
    );
  }

  /// La salvación de una característica.
  Tirada salvacion(String caracteristica) =>
      _tirada('Tiradas de salvación', caracteristica, caracteristica);

  /// Una de las 18 habilidades de la hoja.
  Tirada habilidad(String nombreHoja) {
    final car = habilidadesDeLaHoja
        .firstWhere(
          (h) => claveHabilidad(h.$1) == claveHabilidad(nombreHoja),
          orElse: () => (nombreHoja, ''),
        )
        .$2;
    return _tirada('Habilidades', nombreHoja, car);
  }

  int? get iniciativa => mod('Destreza');

  int? get percepcionPasiva {
    final p = habilidad('Percepción (Sab)').valor;
    return p == null ? null : 10 + p;
  }

  /// La característica de la aptitud mágica («CAR», «Carisma»…).
  String? get aptitudMagica {
    final a = paraBuscar(_dato('Aptitud mágica', bloque: 'Conjuros'));
    if (a.isEmpty) return null;
    for (final (largo, corto) in caracteristicas) {
      if (a.startsWith(paraBuscar(corto))) return largo;
    }
    return null;
  }

  int? get cdConjuros {
    final a = aptitudMagica;
    final m = a == null ? null : mod(a);
    final c = competencia;
    return m == null || c == null ? null : 8 + c + m;
  }

  int? get ataqueConjuros {
    final a = aptitudMagica;
    final m = a == null ? null : mod(a);
    final c = competencia;
    return m == null || c == null ? null : c + m;
  }

  /// Lo que dice la cuenta de una casilla de la ficha, o null si no tiene
  /// cuenta (o le faltan datos).
  int? cuentaDe(String campo) => switch (campo) {
    'Iniciativa' => iniciativa,
    'Percepción pasiva' => percepcionPasiva,
    'Bonificador por competencia' => competenciaCalculada,
    'CD de salvación de conjuros' => cdConjuros,
    'Bonificador de ataque de conjuro' => ataqueConjuros,
    _ => null,
  };
}
