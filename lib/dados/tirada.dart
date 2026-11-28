import 'dart:math';

// Las reglas de una tirada, sin nada de pantalla: qué dados van al cubilete,
// cómo se tiran y cuánto suman.

/// Los dados de D&D, en el orden en que se enseñan.
const dadosDeRol = [4, 6, 8, 10, 12, 20, 100];

/// Cuántos dados caben en la bandeja a la vez.
const maxDados = 12;

enum Modo { normal, ventaja, desventaja }

/// Lo que se va a tirar: «4d8 + 2», «1d20 con ventaja»…
class Formula {
  const Formula({
    this.dados = const {},
    this.modificador = 0,
    this.modo = Modo.normal,
  });

  /// Una fórmula guardada (ver [aJson]). Lo que no se entienda se ignora.
  factory Formula.deJson(Map<String, dynamic> j) {
    final dados = <int, int>{};
    final guardados = j['dados'];
    if (guardados is Map) {
      for (final e in guardados.entries) {
        final caras = int.tryParse('${e.key}');
        final n = e.value is int ? e.value as int : int.tryParse('${e.value}');
        if (caras != null && dadosDeRol.contains(caras) && n != null && n > 0) {
          dados[caras] = n;
        }
      }
    }
    return Formula(
      dados: dados,
      modificador: j['mod'] is int ? j['mod'] as int : 0,
      modo: Modo.values.where((m) => m.name == j['modo']).firstOrNull ??
          Modo.normal,
    );
  }

  /// Cuántos dados hay de cada número de caras.
  final Map<int, int> dados;
  final int modificador;

  /// Ventaja y desventaja solo afectan a los d20: cada uno se tira dos
  /// veces y vale el mayor (o el menor).
  final Modo modo;

  int get total => dados.values.fold(0, (a, b) => a + b);

  bool get vacia => total == 0;

  int cuantos(int caras) => dados[caras] ?? 0;

  Formula _con({Map<int, int>? dados, int? modificador, Modo? modo}) => Formula(
    dados: dados ?? this.dados,
    modificador: modificador ?? this.modificador,
    modo: modo ?? this.modo,
  );

  /// Con un dado más de [caras] (si aún cabe en la bandeja).
  Formula mas(int caras) => total >= maxDados
      ? this
      : _con(dados: {...dados, caras: cuantos(caras) + 1});

  /// Con un dado menos de [caras]. Sin d20 no hay ventaja que valga.
  Formula menos(int caras) {
    final n = cuantos(caras);
    if (n == 0) return this;
    final nuevos = {...dados};
    n == 1 ? nuevos.remove(caras) : nuevos[caras] = n - 1;
    return _con(
      dados: nuevos,
      modo: nuevos.containsKey(20) ? modo : Modo.normal,
    );
  }

  Formula conModificador(int m) => _con(modificador: m.clamp(-99, 99));

  /// Pone o quita la ventaja (o la desventaja). Si no había ningún d20, lo
  /// añade: es lo que se quiere al pulsar «Ventaja» con la bandeja vacía.
  Formula conModo(Modo nuevo) {
    if (nuevo == modo) return _con(modo: Modo.normal);
    final conD20 = cuantos(20) > 0 || total >= maxDados ? this : mas(20);
    return conD20.cuantos(20) == 0 ? this : conD20._con(modo: nuevo);
  }

  /// «4d8 + 2», «1d20 + 1d4 − 1 (ventaja)».
  String get texto {
    final partes = [
      for (final c in dadosDeRol)
        if (cuantos(c) > 0) '${cuantos(c)}d$c',
    ];
    if (partes.isEmpty) return 'Elige los dados';
    var t = partes.join(' + ');
    if (modificador > 0) t += ' + $modificador';
    if (modificador < 0) t += ' − ${-modificador}';
    return switch (modo) {
      Modo.ventaja => '$t (ventaja)',
      Modo.desventaja => '$t (desventaja)',
      Modo.normal => t,
    };
  }

  Map<String, dynamic> aJson() => {
    'dados': {for (final e in dados.entries) '${e.key}': e.value},
    'mod': modificador,
    'modo': modo.name,
  };

  /// Los dados que se echan de verdad a la bandeja, en orden. No son los
  /// mismos que los de la fórmula: un d100 son dos d10 (decenas y unidades)
  /// y un d20 con ventaja o desventaja son dos d20.
  List<DadoDeMesa> get deMesa => [
    for (final caras in dadosDeRol)
      for (var i = 0; i < cuantos(caras); i++)
        if (caras == 100) ...const [
          DadoDeMesa(10, Papel.decenas),
          DadoDeMesa(10, Papel.unidades),
        ] else if (caras == 20 && modo != Modo.normal) ...const [
          DadoDeMesa(20),
          DadoDeMesa(20),
        ] else
          DadoDeMesa(caras),
  ];

  /// El resultado, sabiendo qué número ha quedado arriba en cada dado de
  /// [deMesa] (de 1 a sus caras, en el mismo orden).
  Resultado resultadoDe(List<int> valores) {
    final mesa = deMesa;
    assert(valores.length == mesa.length);
    final caidos = <DadoTirado>[];
    final descartados = <int>{};
    for (var i = 0; i < mesa.length; i++) {
      final v = valores[i];
      if (mesa[i].papel == Papel.decenas) {
        // Las caras son 00, 10… 90 y 0, 1… 9; el doble cero vale 100.
        final n = (v - 1) * 10 + (valores[i + 1] - 1);
        caidos.add(DadoTirado(100, n == 0 ? 100 : n));
        i++;
      } else if (mesa[i].caras == 20 && modo != Modo.normal) {
        final otro = valores[i + 1];
        final vale = modo == Modo.ventaja ? max(v, otro) : min(v, otro);
        // Los dos se ven en la bandeja; el que no vale, apagado.
        final primeroVale = vale == v;
        descartados.add(primeroVale ? i + 1 : i);
        caidos
          ..add(DadoTirado(20, v, cuenta: primeroVale))
          ..add(DadoTirado(20, otro, cuenta: !primeroVale));
        i++;
      } else {
        caidos.add(DadoTirado(mesa[i].caras, v));
      }
    }
    return Resultado(this, caidos, descartados: descartados);
  }

  /// Tira los dados sin bandeja, a suertes. [azar] se fija en los tests.
  Resultado tirar([Random? azar]) {
    final r = azar ?? Random();
    return resultadoDe([for (final d in deMesa) r.nextInt(d.caras) + 1]);
  }
}

/// Lo que hace un dado de la bandeja dentro de la tirada.
enum Papel { normal, decenas, unidades }

/// Un dado de los que ruedan por la bandeja.
class DadoDeMesa {
  const DadoDeMesa(this.caras, [this.papel = Papel.normal]);

  final int caras;
  final Papel papel;

  /// Lo que lleva escrito en cada cara.
  List<String> get etiquetas => switch (papel) {
    Papel.decenas => [for (var i = 0; i < 10; i++) i == 0 ? '00' : '${i}0'],
    Papel.unidades => [for (var i = 0; i < 10; i++) '$i'],
    Papel.normal => [for (var i = 1; i <= caras; i++) '$i'],
  };
}

/// Un dado ya caído.
class DadoTirado {
  const DadoTirado(this.caras, this.valor, {this.cuenta = true});

  final int caras;

  /// De 1 a [caras].
  final int valor;

  /// Falso para el d20 descartado por la ventaja o la desventaja.
  final bool cuenta;
}

class Resultado {
  Resultado(this.formula, this.dados, {this.descartados = const {}})
    : cuando = DateTime.now();

  final Formula formula;
  final List<DadoTirado> dados;

  /// Cuáles de los dados de la bandeja no cuentan (su posición en
  /// [Formula.deMesa]): los d20 que pierden con la ventaja o la desventaja.
  final Set<int> descartados;
  final DateTime cuando;

  int get total =>
      dados.where((d) => d.cuenta).fold(0, (a, d) => a + d.valor) +
      formula.modificador;

  /// Un 20 natural en un d20 que cuenta. Solo si se tira un único d20 (con
  /// ventaja o sin ella): con varios no hay «el» crítico.
  bool get critico => _d20Unico == 20;

  /// Un 1 natural, con la misma condición.
  bool get pifia => _d20Unico == 1;

  int? get _d20Unico {
    final d20 = dados.where((d) => d.caras == 20 && d.cuenta).toList();
    return d20.length == 1 ? d20.single.valor : null;
  }

  /// «7 + 3 + 8 + 1 + 2»; el d20 descartado va entre paréntesis.
  String get desglose {
    final partes = [
      for (final d in dados) d.cuenta ? '${d.valor}' : '(${d.valor})',
    ];
    var t = partes.join(' + ');
    final m = formula.modificador;
    if (m > 0) t += '  + $m';
    if (m < 0) t += '  − ${-m}';
    return t;
  }
}
