import 'dart:convert';

import 'ficha_pdf.dart' show Emparejado, emparejarConjuro, parecido;
import 'modelo.dart';
import 'partida.dart';
import 'reglas.dart';

// El compendio: armas, armaduras, conjuros y criaturas del SRD 5.1 oficial
// en español (reglas de 2014, licencia CC-BY-4.0), que va dentro de la app
// (`assets/compendio/srd51.json`, hecho con `tool/compendio/`). Encima se
// podrán sumar las filas de la hoja de Google del usuario (otra «Fuente»).
//
// Aquí están también las RESTRICCIONES para añadir cosas a un personaje:
// conjuros de su clase y de un nivel que pueda lanzar, armas y armaduras
// según sus competencias, y criaturas solo si tiene el conjuro que las trae.
// Son avisos, no muros: siempre se puede añadir igualmente (la ficha manda).

String _t(Object? v) => v == null ? '' : '$v'.trim();

class Arma {
  Arma(this.f);

  final Map<String, dynamic> f;

  String get nombre => _t(f['Nombre']);
  String get categoria => _t(f['Categoría']); // Sencilla / Marcial
  String get tipo => _t(f['Tipo']); // Cuerpo a cuerpo / A distancia
  String get dano => _t(f['Daño']);
  String get tipoDano => _t(f['TipoDaño']);
  String get versatil => _t(f['Versátil']);
  String get alcance => _t(f['Alcance']);
  String get propiedades => _t(f['Propiedades']);
  String get peso => _t(f['Peso']);
  String get precio => _t(f['Precio']);
  String get fuente => _t(f['Fuente']);

  bool get sutil => paraBuscar(propiedades).contains('sutil');
  bool get aDistancia => tipo == 'A distancia';
}

class Armadura {
  Armadura(this.f);

  final Map<String, dynamic> f;

  String get nombre => _t(f['Nombre']);
  String get categoria =>
      _t(f['Categoría']); // Ligera / Media / Pesada / Escudo
  String get ca => _t(f['CA']);
  String get sumaDes => _t(f['SumaDes']);
  String get fuerzaMinima => _t(f['FuerzaMínima']);
  bool get desventajaSigilo => _t(f['Sigilo']).isNotEmpty;
  String get peso => _t(f['Peso']);
  String get precio => _t(f['Precio']);
  String get fuente => _t(f['Fuente']);

  /// «12 + Des», «14 + Des (máx. 2)», «18», «+2».
  String get caEnTexto => switch (sumaDes) {
    'sí' => '$ca + Des',
    'máx. 2' => '$ca + Des (máx. 2)',
    _ => ca,
  };
}

class AccionCriatura {
  AccionCriatura(this.f);

  final Map<String, dynamic> f;

  String get seccion => _t(f['Sección']);
  String get nombre => _t(f['Nombre']);
  String get ataque => _t(f['Ataque']);
  String get bonificador => _t(f['Bonificador']);
  String get alcance => _t(f['Alcance']);
  String get dano => _t(f['Daño']);
  String get danoMedio => _t(f['DañoMedio']);
  String get tipoDano => _t(f['TipoDaño']);
  String get danoExtra => _t(f['DañoExtra']);
  String get salvacion => _t(f['Salvación']);
  String get cd => _t(f['CD']);
  String get recarga => _t(f['Recarga']);
  String get texto => _t(f['Texto']);
}

class Criatura {
  Criatura(this.f, this.acciones);

  final Map<String, dynamic> f;
  final List<AccionCriatura> acciones;

  String get nombre => _t(f['Nombre']);
  String get nombreEN => _t(f['NombreEN']);
  String get tipo => _t(f['Tipo']);
  String get tamano => _t(f['Tamaño']);
  String get alineamiento => _t(f['Alineamiento']);
  String get desafio => _t(f['Desafío']);
  String get px => _t(f['PX']);
  String get ca => _t(f['CA']);
  String get caNota => _t(f['CANota']);
  String get pg => _t(f['PG']);
  String get dadosPG => _t(f['DadosPG']);
  String get velocidad => _t(f['Velocidad']);
  int puntos(String abrev) => int.tryParse(_t(f[abrev])) ?? 10;
  String get salvaciones => _t(f['Salvaciones']);
  String get habilidades => _t(f['Habilidades']);
  String get vulnerabilidades => _t(f['Vulnerabilidades']);
  String get resistencias => _t(f['Resistencias']);
  String get inmunidades => _t(f['Inmunidades']);
  String get inmuneEstados => _t(f['InmuneEstados']);
  String get sentidos => _t(f['Sentidos']);
  String get idiomas => _t(f['Idiomas']);
  String get rasgos => _t(f['Rasgos']);
  String get fuente => _t(f['Fuente']);

  /// Los conjuros que la traen («Conjurar animales», «Encontrar familiar»…).
  List<String> get invocableCon =>
      _t(f['InvocableCon'])
          .split(';')
          .map((x) => x.replaceAll(RegExp(r'\s*\(ND [^)]*\)'), '').trim())
          .where((x) => x.isNotEmpty)
          .toList();

  /// El nivel de desafío como número (1/4 → 0.25).
  double get nd {
    final p = desafio.split('/');
    if (p.length == 2) {
      return (double.tryParse(p[0]) ?? 0) / (double.tryParse(p[1]) ?? 1);
    }
    return double.tryParse(desafio) ?? 0;
  }
}

/// Todo el compendio, ya leído.
class Compendio {
  Compendio({
    required this.armas,
    required this.armaduras,
    required this.conjuros,
    required this.criaturas,
    this.objetosMagicos = const [],
  });

  factory Compendio.deJson(String texto) {
    final d = jsonDecode(texto) as Map<String, dynamic>;
    List<Map<String, dynamic>> filas(String k) =>
        ((d[k] as List?) ?? const []).cast<Map<String, dynamic>>();
    final acciones = <String, List<AccionCriatura>>{};
    for (final a in filas('ACCIONES')) {
      (acciones[norm(_t(a['Criatura']))] ??= []).add(AccionCriatura(a));
    }
    return Compendio(
      armas: filas('ARMAS').map(Arma.new).toList(),
      armaduras: filas('ARMADURAS').map(Armadura.new).toList(),
      conjuros: filas('CONJUROS').map(Conjuro.deFila).toList(),
      criaturas: [
        for (final c in filas('CRIATURAS'))
          Criatura(c, acciones[norm(_t(c['Nombre']))] ?? const []),
      ],
      objetosMagicos: filas('OBJETOS_MAGICOS').map(ObjetoMagico.new).toList(),
    );
  }

  static final vacio = Compendio(
    armas: [],
    armaduras: [],
    conjuros: [],
    criaturas: [],
  );

  final List<Arma> armas;
  final List<Armadura> armaduras;
  final List<Conjuro> conjuros;
  final List<Criatura> criaturas;
  final List<ObjetoMagico> objetosMagicos;

  Criatura? criatura(String nombre) =>
      criaturas.where((c) => norm(c.nombre) == norm(nombre)).firstOrNull;
}

// ---- Restricciones --------------------------------------------------------------

const clasesDeLaHoja = [
  'Bárbaro',
  'Bardo',
  'Brujo',
  'Clérigo',
  'Druida',
  'Explorador',
  'Guerrero',
  'Hechicero',
  'Mago',
  'Monje',
  'Paladín',
  'Pícaro',
];

/// Una restricción que no se cumple, dicha en cristiano.
class Aviso {
  const Aviso(this.texto);

  final String texto;
}

/// Lo que se sabe del personaje para las restricciones.
class Perfil {
  Perfil(this.partida, this.nombre);

  final Partida partida;
  final String nombre;

  late final Reglas reglas = Reglas(partida, nombre);

  String _dato(String campo, {String? bloque}) =>
      partida.lineaFicha(nombre, campo, bloque: bloque)?.valor ?? '';

  /// Sus clases, sacadas de «Clase y nivel».
  List<String> get clases {
    final t = paraBuscar(_dato('Clase y nivel', bloque: 'Identidad'));
    return clasesDeLaHoja.where((c) => t.contains(paraBuscar(c))).toList();
  }

  int? get nivel => reglas.nivel;

  /// El nivel de conjuro más alto que puede lanzar: el de sus espacios de
  /// conjuro si los tiene apuntados; si no, el de la tabla de su clase.
  int? get nivelMaximoDeConjuro {
    final ranuras = partida.ranurasDe(nombre);
    if (ranuras.isNotEmpty) {
      return ranuras.map((r) => r.nivel).reduce((a, b) => a > b ? a : b);
    }
    final n = nivel;
    if (n == null) return null;
    var max = 0;
    for (final c in clases) {
      final m = switch (c) {
        'Bardo' ||
        'Clérigo' ||
        'Druida' ||
        'Hechicero' ||
        'Mago' => ((n + 1) ~/ 2).clamp(1, 9),
        'Brujo' => ((n + 1) ~/ 2).clamp(1, 5),
        'Paladín' || 'Explorador' => n < 2 ? 0 : ((n - 1) ~/ 4 + 1).clamp(1, 5),
        _ => 0,
      };
      if (m > max) max = m;
    }
    return max;
  }

  /// Lo que pone su ficha en «Competencias e idiomas», todo junto.
  String get _competencias => partida
      .fichaDe(nombre)
      .where((f) => norm(f.bloque) == norm('Competencias e idiomas'))
      .map((f) => '${f.campo} ${f.valor}')
      .join(' ');

  bool competenteCon(Arma a) {
    final t = paraBuscar(_competencias);
    if (t.isEmpty) return false;
    if (a.categoria == 'Sencilla' &&
        (t.contains('sencilla') || t.contains('simple'))) {
      return true;
    }
    if (a.categoria == 'Marcial' && t.contains('marcial')) return true;
    // Por su nombre: «estoques» vale para «Estoque».
    final n = paraBuscar(a.nombre);
    final raiz = n.length > 4 ? n.substring(0, n.length - 1) : n;
    return t.contains(raiz);
  }

  bool competenteConArmadura(Armadura a) {
    final t = paraBuscar(_competencias);
    final clave = switch (a.categoria) {
      'Ligera' => 'ligera',
      'Media' => 'media',
      'Pesada' => 'pesada',
      _ => 'escudo',
    };
    return t.contains(clave) || t.contains('todas las armaduras');
  }

  /// Lo que no cuadra si le da este conjuro.
  List<Aviso> avisosDeConjuro(Conjuro c) {
    final r = <Aviso>[];
    final clases = this.clases;
    final suyas = c.clases
        .split(',')
        .map((x) => x.trim())
        .where((x) => x.isNotEmpty);
    if (clases.isEmpty) {
      r.add(const Aviso('Su ficha no dice su clase: no se puede comprobar.'));
    } else if (suyas.isNotEmpty &&
        !suyas.any((s) => clases.any((k) => paraBuscar(k) == paraBuscar(s)))) {
      r.add(Aviso('No es de su clase: es de ${suyas.join(', ')}.'));
    }
    final max = nivelMaximoDeConjuro;
    if (c.nivel > 0 && max != null && c.nivel > max) {
      r.add(
        Aviso(
          'Es de nivel ${c.nivel} y aún solo lanza hasta nivel '
          '$max.',
        ),
      );
    }
    if (partida.tieneConjuro(nombre, c.nombre)) {
      r.add(const Aviso('Ya lo tiene.'));
    }
    return r;
  }

  List<Aviso> avisosDeArma(Arma a) => [
    if (!competenteCon(a))
      Aviso(
        'No es competente con ${a.categoria == 'Marcial' ? 'armas marciales' : 'esta arma'}: '
        'no sumará la competencia al ataque.',
      ),
  ];

  List<Aviso> avisosDeArmadura(Armadura a) {
    final r = <Aviso>[];
    if (!competenteConArmadura(a)) {
      r.add(
        Aviso(
          'No es competente con armaduras ${a.categoria.toLowerCase()}s: '
          'desventaja en Fuerza y Destreza y no puede lanzar conjuros.',
        ),
      );
    }
    final fue = reglas.puntuacion('Fuerza');
    final min = int.tryParse(a.fuerzaMinima);
    if (min != null && fue != null && fue < min) {
      r.add(Aviso('Pide Fuerza $min y tiene $fue: pierde 3 m de velocidad.'));
    }
    if (a.desventajaSigilo) {
      r.add(const Aviso('Da desventaja en Sigilo.'));
    }
    return r;
  }

  /// Qué conjuro suyo la trae, o los avisos si no puede.
  ({String? conjuro, List<Aviso> avisos}) puedeInvocar(Criatura c) {
    final suyos = partida.conjurosDe(nombre);
    final con = c.invocableCon;
    if (con.isEmpty) {
      return (
        conjuro: null,
        avisos: const [Aviso('No sale con ningún conjuro de invocar.')],
      );
    }
    for (final n in con) {
      if (suyos.any((s) => norm(s.nombre) == norm(n))) {
        return (conjuro: n, avisos: const []);
      }
    }
    return (
      conjuro: null,
      avisos: [Aviso('Hace falta ${con.join(' o ')}, y no lo tiene.')],
    );
  }

  /// Lo que no cuadra si lleva este objeto mágico: que su sintonización
  /// pida una clase que no tiene («por un bardo», «por un clérigo o
  /// paladín»). Cuántos lleva vinculados no se mira: no hay tope.
  List<Aviso> avisosDeObjeto(ObjetoMagico o) {
    final r = <Aviso>[];
    final cond = paraBuscar(o.condicionSintonia);
    final pide = clasesDeLaHoja.where((k) {
      // La clase como palabra entera («bardo», «paladin»), no «mag» en
      // «magia».
      final raiz = paraBuscar(k).replaceAll(RegExp(r'[oa]$'), '');
      return RegExp('\\b$raiz[oa]?s?\\b').hasMatch(cond);
    }).toList();
    final suyas = clases;
    if (pide.isNotEmpty && suyas.isNotEmpty && !pide.any(suyas.contains)) {
      r.add(Aviso('Solo se sintoniza ${o.condicionSintonia}.'));
    }
    if (cond.contains('lanzador de conjuros') &&
        suyas.isNotEmpty &&
        (nivelMaximoDeConjuro ?? 0) == 0) {
      r.add(const Aviso('Solo se sintoniza con quien lanza conjuros.'));
    }
    if (partida
        .objetosDe(nombre)
        .any((x) => norm(x.nombre) == norm(o.nombre))) {
      r.add(const Aviso('Ya lo lleva.'));
    }
    return r;
  }

  /// El arma lista para la mochila, con su ataque y su daño como en la
  /// hoja («+6 1d4+3»): así salen los botones de Atacar y Daño.
  String bonusDeArma(Arma a, {required bool competente}) {
    final fue = reglas.mod('Fuerza') ?? 0;
    final des = reglas.mod('Destreza') ?? 0;
    final mod = a.aDistancia && !paraBuscar(a.propiedades).contains('arrojadiz')
        ? des
        : (a.sutil ? (fue > des ? fue : des) : fue);
    final ataque = mod + (competente ? (reglas.competencia ?? 0) : 0);
    if (a.dano.isEmpty) return '';
    if (!a.dano.contains('d')) return '${conSigno(ataque)} ${a.dano}';
    return '${conSigno(ataque)} ${a.dano}'
        '${mod == 0 ? '' : (mod > 0 ? '+$mod' : '$mod')}';
  }
}

// ---- Enlazar los conjuros de un personaje con los oficiales ---------------------

/// Un conjuro del personaje y el oficial que le corresponde (o null).
class Enlace {
  Enlace(this.suyo, this.oficial, {this.exacto = true});

  final Conjuro suyo;
  final Conjuro? oficial;

  /// Si el nombre es el mismo; si no, se encontró por parecido.
  final bool exacto;

  /// Ya es el oficial (mismo nombre y mismo texto): no hay nada que hacer.
  bool get yaEsta =>
      oficial != null &&
      suyo.nombre == oficial!.nombre &&
      suyo.descripcion == oficial!.descripcion;
}

/// Busca cada conjuro de [nombre] en el compendio: por nombre en español o
/// en inglés y, si no, por parecido, pero entonces tiene que ser del MISMO
/// nivel y parecerse de verdad (si no, «Tronada» acababa en «Ola
/// atronadora»). Lo que no se encuentra se queda como está.
List<Enlace> enlacesDeConjuros(Partida partida, String nombre, Compendio c) {
  final r = <Enlace>[];
  for (final suyo in partida.conjurosDe(nombre)) {
    Conjuro? oficial;
    var exacto = false;
    for (final n in [suyo.nombre, suyo.nombreEN]) {
      if (n.trim().isEmpty) continue;
      final (x, como) = emparejarConjuro(n, c.conjuros);
      if (x == null) continue;
      if (como == Emparejado.exacto) {
        oficial = x;
        exacto = true;
        break;
      }
      final puntos = [
        parecido(n, x.nombre),
        if (x.nombreEN.isNotEmpty) parecido(n, x.nombreEN),
      ].reduce((a, b) => a > b ? a : b);
      if (x.nivel == suyo.nivel && puntos >= 0.6) oficial ??= x;
    }
    r.add(Enlace(suyo, oficial, exacto: exacto));
  }
  return r;
}

// ---- Objetos mágicos -------------------------------------------------------------

class ObjetoMagico {
  ObjetoMagico(this.f);

  final Map<String, dynamic> f;

  String get nombre => _t(f['Nombre']);

  /// Objeto maravilloso, Anillo, Arma, Armadura, Varita, Vara, Bastón,
  /// Poción o Pergamino.
  String get tipo => _t(f['Tipo']);

  /// Lo de entre paréntesis: «cualquier espada», «media o pesada»…
  String get subtipo => _t(f['Subtipo']);

  /// Común, Infrecuente, Raro, Muy raro, Legendario, Artefacto o Variable.
  String get rareza => _t(f['Rareza']);
  bool get sintonizacion => _t(f['Sintonizacion']).isNotEmpty;

  /// «por un bardo», «por un lanzador de conjuros»… o vacío.
  String get condicionSintonia => _t(f['CondicionSintonia']);
  String get descripcion => _t(f['Descripcion']);
  String get fuente => _t(f['Fuente']);

  /// El tipo de objeto de la mochila que le toca.
  String get tipoDeMochila => switch (tipo) {
    'Arma' => 'arma',
    'Armadura' => 'armadura',
    'Poción' || 'Pergamino' => 'consumible',
    _ => 'magico',
  };

  /// «Objeto maravilloso, infrecuente (requiere sintonización)», como en
  /// el libro.
  String get linea => [
    tipo + (subtipo.isEmpty ? '' : ' ($subtipo)'),
    rareza.toLowerCase(),
  ].join(', ');
}

extension ObjetosDelCompendio on Compendio {
  ObjetoMagico? objetoMagico(String nombre) =>
      objetosMagicos.where((o) => norm(o.nombre) == norm(nombre)).firstOrNull;
}

/// Un objeto del personaje y el objeto mágico oficial que le corresponde.
class EnlaceObjeto {
  EnlaceObjeto(this.suyo, this.oficial);

  final Objeto suyo;
  final ObjetoMagico oficial;

  bool get yaEsta =>
      suyo.nombre == oficial.nombre &&
      suyo.descripcion.startsWith(oficial.descripcion);
}

/// Los objetos de [nombre] que son objetos mágicos del compendio: por
/// nombre igual o, si no, MUY parecido (de 0,8 para arriba y sin empate),
/// porque «Armadura cuero tachonado» se parece a «Cuero tachonado ilusorio»
/// y no es el mismo. Los que no se encuentran no salen.
List<EnlaceObjeto> enlacesDeObjetos(
  Partida partida,
  String nombre,
  Compendio c,
) {
  final r = <EnlaceObjeto>[];
  for (final suyo in partida.objetosDe(nombre)) {
    var oficial = c.objetoMagico(suyo.nombre);
    if (oficial == null) {
      final puntos = [
        for (final o in c.objetosMagicos) (o, parecido(suyo.nombre, o.nombre)),
      ]..sort((a, b) => b.$2.compareTo(a.$2));
      if (puntos.isNotEmpty &&
          puntos[0].$2 >= 0.8 &&
          (puntos.length < 2 || puntos[0].$2 - puntos[1].$2 >= 0.2)) {
        oficial = puntos[0].$1;
      }
    }
    if (oficial != null) r.add(EnlaceObjeto(suyo, oficial));
  }
  return r;
}
