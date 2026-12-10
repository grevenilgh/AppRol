import 'dart:convert';
import 'dart:typed_data';

import 'ficha_pdf.dart' show nivelCasilla;
import 'modelo.dart';
import 'partida.dart';
import 'pdf_cifrado.dart';

// La hoja oficial rellenable: reconocer sus casillas y escribir en ellas.
//
// Hay dos familias de la misma hoja con nombres de casilla distintos:
//  - la de la app web (CharacterName, Init, Spells1…Spells100, SlotsTot1…),
//    con la que se hizo el importador;
//  - la «4.5» en español del usuario (`hojapersonaje_edit 4.5.pdf`), que
//    usa los nombres de la hoja oficial inglesa de 2014 (XP, Initiative,
//    «Spells 1014», «SlotsTotal 19»…).
// Aquí se traduce todo a los nombres de la web («canónicos»), así el resto
// del código solo conoce unos. Los conjuros de la 4.5 no se pueden traducir
// por el nombre (la numeración es caótica): se colocan por su POSICIÓN en la
// página, bajo la caja de nivel que tienen encima, como hizo la web al medir
// su hoja. Los bloques salen del mismo tamaño que en la web (8 trucos, 12 de
// nivel 1, 13…), que es la prueba de que es la misma hoja.

/// Nombres de la 4.5 (y la oficial de 2014) → nombres de la web.
const _alias = {
  'XP': 'ExperiencePoints',
  'Initiative': 'Init',
  'HPCurrent': 'CurrentHP',
  'HPTemp': 'TempHP',
  'HDTotal': 'HitDiceTotal',
  'HD': 'Text1',
  'Inspiration': 'InspYes',
  'Features and Traits': 'FeaturesTraits',
  'ProficienciesLang': 'ProfsLangs',
  'AttacksSpellcasting': 'AttacksSpellsMisc',
  'Wpn Name': 'Attack1',
  'Wpn Name 2': 'Attack2',
  'Wpn Name 3': 'Attack3',
  'Wpn1 AtkBonus': 'AtkBonus1',
  'Wpn2 AtkBonus': 'AtkBonus2',
  'Wpn3 AtkBonus': 'AtkBonus3',
  'Wpn1 Damage': 'Damage1',
  'Wpn2 Damage': 'Damage2',
  'Wpn3 Damage': 'Damage3',
  'Name group': 'FactionName',
  'Spellcasting Class 2': 'SpellClass',
  'SpellcastingAbility 2': 'SpellAbility',
  'SpellSaveDC 2': 'SpellSaveDC',
  'SpellAtkBonus 2': 'SAB',
  'CharacterName 2': 'CharacterName2',
  'CP': 'Copper',
  'SP': 'Silver',
  'EP': 'Electrum',
  'GP': 'Gold',
  'PP': 'Platinum',
  // Salvaciones contra la muerte de la hoja de 2014.
  'Check Box 12': 'MuerteExito1',
  'Check Box 13': 'MuerteExito2',
  'Check Box 14': 'MuerteExito3',
  'Check Box 15': 'MuerteFallo1',
  'Check Box 16': 'MuerteFallo2',
  'Check Box 17': 'MuerteFallo3',
};

/// Una casilla del formulario.
class CasillaPdf {
  CasillaPdf({
    required this.nombre,
    required this.num,
    required this.gen,
    required this.texto,
    required this.rect,
    required this.marcable,
    required this.encendida,
    required this.multilinea,
    required this.letra,
    required this.alineado,
  });

  /// El nombre tal cual (sin espacios de sobra).
  final String nombre;
  final int num;
  final int gen;

  /// El diccionario del objeto, legible.
  final String texto;
  final List<double> rect;

  /// Una casilla de marcar (botón), no de texto.
  final bool marcable;

  /// El nombre del estado «marcada» (`Yes`, `On`…).
  final String encendida;
  final bool multilinea;

  /// El tamaño de letra de la casilla (0 = automático).
  final double letra;

  /// 0 izquierda, 1 centro, 2 derecha.
  final int alineado;

  double get x1 => rect[0];
  double get y1 => rect[1];
  double get x2 => rect[2];
  double get y2 => rect[3];
  double get ancho => (x2 - x1).abs();
  double get alto => (y2 - y1).abs();
}

String _limpio(String n) => n.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Las casillas de un PDF (las que tienen nombre y tipo).
List<CasillaPdf> casillasDe(Map<int, ObjetoPdf> objetos) {
  final r = <CasillaPdf>[];
  for (final o in objetos.values) {
    final t = o.texto;
    if (!t.contains('/FT') || t.contains('/Kids')) continue;
    final nombre = _cadenaDe(t, 'T');
    if (nombre == null) continue;
    final rect = RegExp(r'/Rect\s*\[([^\]]*)\]').firstMatch(t);
    final nums = rect == null
        ? <double>[0, 0, 0, 0]
        : RegExp(r'-?[\d.]+')
              .allMatches(rect[1]!)
              .map((m) => double.tryParse(m[0]!) ?? 0)
              .toList();
    if (nums.length < 4) continue;
    final ft = RegExp(r'/FT\s*/(\w+)').firstMatch(t)?[1] ?? '';
    final ff =
        int.tryParse(RegExp(r'/Ff\s+(\d+)').firstMatch(t)?[1] ?? '') ?? 0;
    // El estado «marcada» es el nombre del aspecto que no es Off.
    var si = 'Yes';
    final n = RegExp(r'/N\s*<<([^>]*)>>').firstMatch(t);
    if (n != null) {
      final otros = RegExp(r'/([A-Za-z0-9#_]+)\s')
          .allMatches('${n[1]!} ')
          .map((m) => m[1]!)
          .where((x) => x != 'Off');
      if (otros.isNotEmpty) si = otros.first;
    }
    final da = _cadenaDe(t, 'DA') ?? '';
    final letra =
        double.tryParse(RegExp(r'([\d.]+)\s+Tf').firstMatch(da)?[1] ?? '') ?? 0;
    r.add(
      CasillaPdf(
        nombre: _limpio(nombre),
        num: o.num,
        gen: o.gen,
        texto: t,
        rect: [
          nums[0] < nums[2] ? nums[0] : nums[2],
          nums[1] < nums[3] ? nums[1] : nums[3],
          nums[0] < nums[2] ? nums[2] : nums[0],
          nums[1] < nums[3] ? nums[3] : nums[1],
        ],
        marcable: ft == 'Btn' && (ff & 0x10000) == 0, // no los pulsadores
        encendida: si,
        multilinea: (ff & 4096) != 0,
        letra: letra,
        alineado:
            int.tryParse(RegExp(r'/Q\s+(\d)').firstMatch(t)?[1] ?? '') ?? 0,
      ),
    );
  }
  return r;
}

/// Una cadena de un diccionario (`/T (…)` o `/T <…>`), ya en texto.
String? _cadenaDe(String t, String clave) {
  final m = RegExp('/$clave\\s*([(<])(?!<)').firstMatch(t);
  if (m == null) return null;
  final Uint8List b;
  if (m[1] == '(') {
    b = leerLiteral(t, m.end - 1).$1;
  } else {
    final fin = t.indexOf('>', m.end);
    final h = t
        .substring(m.end, fin < 0 ? t.length : fin)
        .replaceAll(RegExp(r'\s'), '');
    b = Uint8List.fromList([
      for (var i = 0; i + 1 < h.length; i += 2)
        int.parse(h.substring(i, i + 2), radix: 16),
    ]);
  }
  if (b.length >= 2 && b[0] == 0xFE && b[1] == 0xFF) {
    final s = StringBuffer();
    for (var i = 2; i + 1 < b.length; i += 2) {
      s.writeCharCode((b[i] << 8) | b[i + 1]);
    }
    return s.toString();
  }
  return latin1.decode(b);
}

/// Nombre real (limpio) → nombre canónico, para las casillas que lo tienen.
/// Los conjuros y sus casillas de «preparado» de la hoja 4.5 se colocan por
/// posición: `SpellsN` y `SpellsN#prep`.
Map<String, String> nombresCanonicos(List<CasillaPdf> casillas) {
  final r = <String, String>{};
  for (final c in casillas) {
    final n = c.nombre;
    final total = RegExp(r'^SlotsTotal (\d+)$').firstMatch(n);
    final quedan = RegExp(r'^SlotsRemaining (\d+)$').firstMatch(n);
    if (_alias.containsKey(n)) {
      r[n] = _alias[n]!;
    } else if (total != null) {
      r[n] = 'SlotsTot${int.parse(total[1]!) - 18}';
    } else if (quedan != null) {
      r[n] = 'SlotsRemaining${int.parse(quedan[1]!) - 18}';
    } else if (!RegExp(r'^Spells \d+$').hasMatch(n)) {
      r[n] = n;
    }
  }
  r.addAll(_conjurosPorPosicion(casillas));
  return r;
}

/// Los conjuros de la hoja 4.5, colocados por posición.
Map<String, String> _conjurosPorPosicion(List<CasillaPdf> casillas) {
  final conjuros = casillas
      .where((c) => RegExp(r'^Spells \d+$').hasMatch(c.nombre))
      .toList();
  if (conjuros.isEmpty) return {};
  final cajas = {
    for (final c in casillas)
      if (RegExp(r'^SlotsTotal (\d+)$').firstMatch(c.nombre) case final m?)
        c: int.parse(m[1]!) - 18,
  };
  // Las columnas: grupos de conjuros con el borde izquierdo parecido.
  final xs = conjuros.map((c) => c.x1).toList()..sort();
  final cortes = <double>[];
  for (var i = 1; i < xs.length; i++) {
    if (xs[i] - xs[i - 1] > 60) cortes.add((xs[i] + xs[i - 1]) / 2);
  }
  int columna(double x) => cortes.where((c) => x > c).length;
  final porNivel = <int, List<CasillaPdf>>{};
  for (final s in conjuros) {
    final col = columna(s.x1 + 5);
    // La caja de nivel más cercana por ENCIMA, en su misma columna.
    int? nivel;
    var mejor = double.infinity;
    for (final e in cajas.entries) {
      if (columna(e.key.x1) != col) continue;
      final d = e.key.y1 - s.y2;
      if (d > -2 && d < mejor) {
        mejor = d;
        nivel = e.value;
      }
    }
    (porNivel[nivel ?? 0] ??= []).add(s);
  }
  final r = <String, String>{};
  for (final e in porNivel.entries) {
    final rango = nivelCasilla.firstWhere((b) => b[2] == e.key);
    final lista = e.value
      ..sort((a, b) {
        final y = b.y1.compareTo(a.y1);
        return y.abs() > 0 && (a.y1 - b.y1).abs() > 2
            ? y
            : a.x1.compareTo(b.x1);
      });
    for (var i = 0; i < lista.length && rango[0] + i <= rango[1]; i++) {
      final canon = 'Spells${rango[0] + i}';
      r[lista[i].nombre] = canon;
      // Su casilla de «preparado», justo a la izquierda en la misma línea.
      final s = lista[i];
      final marca = casillas
          .where(
            (c) =>
                c.marcable &&
                c.nombre.startsWith('Check Box') &&
                ((c.y1 + c.y2) / 2 - (s.y1 + s.y2) / 2).abs() < 5 &&
                c.x2 <= s.x1 + 4 &&
                s.x1 - c.x2 < 22,
          )
          .firstOrNull;
      if (marca != null) r[marca.nombre] = '$canon#prep';
    }
  }
  return r;
}

// ---- Lo que va en cada casilla -------------------------------------------------

/// Los valores de la ficha de [p] para la hoja, con los nombres canónicos.
/// Las casillas de marcar que van marcadas, aparte.
({Map<String, String> valores, Set<String> marcadas}) valoresParaHoja(
  Partida partida,
  Personaje p,
) {
  final v = <String, String>{};
  final m = <String>{};
  String dato(String campo, {String? b}) =>
      partida.lineaFicha(p.nombre, campo, bloque: b)?.valor ?? '';
  List<DatoFicha> bloque(String b) => partida
      .fichaDe(p.nombre)
      .where((f) => norm(f.bloque) == norm(b))
      .toList();
  void pon(String k, String valor) {
    if (valor.trim().isNotEmpty) v[k] = valor.trim();
  }

  final nombre = dato('Nombre', b: 'Identidad');
  pon('CharacterName', nombre.isEmpty ? p.nombre : nombre);
  pon('CharacterName2', nombre.isEmpty ? p.nombre : nombre);
  for (final (k, campo) in [
    ('ClassLevel', 'Clase y nivel'),
    ('Race', 'Raza'),
    ('Background', 'Trasfondo'),
    ('Alignment', 'Alineamiento'),
    ('PlayerName', 'Jugador'),
    ('ExperiencePoints', 'Puntos de experiencia'),
    ('FactionName', 'Facción'),
  ]) {
    pon(k, dato(campo, b: 'Identidad'));
  }
  for (final (k, campo) in [
    ('AC', 'Clase de armadura'),
    ('ArmorWorn', 'Armadura puesta'),
    ('ACworn', 'CA de la armadura'),
    ('Init', 'Iniciativa'),
    ('Speed', 'Velocidad'),
    ('HPMax', pgMaximos),
    ('CurrentHP', pgActuales),
    ('TempHP', pgTemporales),
    ('HitDiceTotal', 'Dados de golpe'),
    ('ProfBonus', 'Bonificador por competencia'),
    ('PWP', 'Percepción pasiva'),
    ('InspYes', inspiracion),
  ]) {
    pon(k, dato(campo));
  }
  final exitos = Partida.numeroDe(dato(exitosMuerte));
  final fallos = Partida.numeroDe(dato(fallosMuerte));
  for (var i = 1; i <= 3; i++) {
    if (exitos >= i) m.add('MuerteExito$i');
    if (fallos >= i) m.add('MuerteFallo$i');
  }

  // Atributos: «16 (+3)» → la puntuación y el modificador.
  for (final (k, campo) in [
    ('STR', 'Fuerza'),
    ('DEX', 'Destreza'),
    ('CON', 'Constitución'),
    ('INT', 'Inteligencia'),
    ('WIS', 'Sabiduría'),
    ('CHA', 'Carisma'),
  ]) {
    final a = dato(campo, b: 'Atributos');
    final x = RegExp(r'^\s*(\d+)\s*\(\s*([+\-−]?\d+)\s*\)\s*$').firstMatch(a);
    if (x != null) {
      pon('${k}score', x[1]!);
      pon('${k}bonus', x[2]!);
    } else {
      pon('${k}score', a);
    }
    final s = partirTirada(dato(campo, b: 'Tiradas de salvación'));
    pon('${k}save', _corto(s.mod, s.extra));
    if (s.competente) m.add('${k}savePROF');
  }
  const habilidades = {
    'Acrobacias (Des)': ('Acrobatics', 'acroPROF'),
    'T. con animales (Sab)': ('AnHan', 'anhanPROF'),
    'C. Arcano (Int)': ('Arcana', 'arcanaPROF'),
    'Atletismo (Fue)': ('Athletics', 'athPROF'),
    'Engaño (Car)': ('Deception', 'decepPROF'),
    'Historia (Int)': ('History', 'histPROF'),
    'Perspicacia (Sab)': ('Insight', 'insightPROF'),
    'Intimidación (Car)': ('Intimidation', 'intimPROF'),
    'Investigación (Int)': ('Investigation', 'investPROF'),
    'Medicina (Sab)': ('Medicine', 'medPROF'),
    'Naturaleza (Int)': ('Nature', 'naturePROF'),
    'Percepción (Sab)': ('Perception', 'perPROF'),
    'Interpretación (Car)': ('Performance', 'perfPROF'),
    'Persuasión (Car)': ('Persuasion', 'persPROF'),
    'Religión (Int)': ('Religion', 'religPROF'),
    'Juego de manos (Des)': ('SleightofHand', 'sohPROF'),
    'Sigilo (Des)': ('Stealth', 'stealthPROF'),
    'Supervivencia (Sab)': ('Survival', 'survPROF'),
  };
  for (final f in bloque('Habilidades')) {
    final h = habilidades[f.campo];
    if (h == null) continue;
    final s = partirTirada(f.valor);
    pon(h.$1, _corto(s.mod, s.extra));
    if (s.competente) m.add(h.$2);
  }

  // Ataques: primero las líneas de «Ataques» de la ficha y luego las armas
  // equipadas cuyo bonus está escrito como en la hoja (+6 1d4+3).
  final ataques = <(String, String, String)>[
    for (final a in bloque('Ataques'))
      () {
        final t = a.valor.split(RegExp(r'\s*·\s*'));
        return (
          t[0],
          t.length > 1 ? t[1] : '',
          t.length > 2 ? t.sublist(2).join(' ') : '',
        );
      }(),
    for (final o in partida.objetosDe(p.nombre))
      if (o.zona == Zona.equipado)
        if (RegExp(
              r'^\s*([+\-−]\s*\d+)\s+(\d*\s*d\s*\d+.*)$',
              caseSensitive: false,
            ).firstMatch(o.bonus)
            case final x?)
          (o.nombre, x[1]!.replaceAll(' ', ''), x[2]!.trim()),
  ];
  for (var i = 0; i < ataques.length && i < 3; i++) {
    pon('Attack${i + 1}', ataques[i].$1);
    pon('AtkBonus${i + 1}', ataques[i].$2);
    pon('Damage${i + 1}', ataques[i].$3);
  }
  if (ataques.length > 3) {
    pon(
      'AttacksSpellsMisc',
      ataques.skip(3).map((a) => '${a.$1}  ${a.$2}  ${a.$3}'.trim()).join('\n'),
    );
  }

  // Magia.
  for (final (k, campo) in [
    ('SpellClass', 'Clase lanzadora'),
    ('SpellAbility', 'Aptitud mágica'),
    ('SpellSaveDC', 'CD de salvación de conjuros'),
    ('SAB', 'Bonificador de ataque de conjuro'),
  ]) {
    pon(k, dato(campo, b: 'Conjuros'));
  }
  for (final r in partida.ranurasDe(p.nombre)) {
    if (r.nivel < 1 || r.nivel > 9) continue;
    pon('SlotsTot${r.nivel}', '${r.total}');
    // La hoja en español rotula esa casilla «gastados».
    if (r.usadas > 0) pon('SlotsRemaining${r.nivel}', '${r.usadas}');
  }
  final conjuros = partida.conjurosDe(p.nombre)
    ..sort((a, b) => paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre)));
  for (final b in nivelCasilla) {
    final deEste = conjuros.where((c) => c.nivel == b[2]).toList();
    for (var i = 0; i < deEste.length && b[0] + i <= b[1]; i++) {
      pon('Spells${b[0] + i}', deEste[i].nombre);
      if (deEste[i].preparado) m.add('Spells${b[0] + i}#prep');
    }
  }

  // Textos largos.
  pon(
    'ProfsLangs',
    bloque('Competencias e idiomas')
        .map((f) => '${f.campo.toUpperCase()}: ${f.valor}')
        .join('\n'),
  );
  pon(
    'FeaturesTraits',
    bloque('Rasgos y atributos')
        .map((f) => '${f.campo.toUpperCase()}\n${f.valor}')
        .join('\n\n'),
  );
  for (final (k, campo) in [
    ('PersonalityTraits', 'Rasgos de personalidad'),
    ('Ideals', 'Ideales'),
    ('Bonds', 'Vínculos'),
    ('Flaws', 'Defectos'),
  ]) {
    pon(k, dato(campo, b: 'Personalidad'));
  }
  for (final (k, campo) in [
    ('Age', 'Edad'),
    ('Height', 'Altura'),
    ('Weight', 'Peso'),
    ('Eyes', 'Ojos'),
    ('Skin', 'Piel'),
    ('Hair', 'Pelo'),
  ]) {
    final a = dato(campo, b: 'Aspecto');
    if (a != '-') pon(k, a);
  }
  pon('Backstory', dato('Historia', b: 'Historia'));
  pon('Allies', dato('Aliados y organizaciones', b: 'Historia'));

  // Equipo y monedas.
  final objetos = partida.objetosDe(p.nombre);
  pon(
    'Equipment',
    [
      for (final o in objetos.where((o) => o.zona == Zona.equipado))
        o.cantidad == 1 ? o.nombre : '${o.nombre} ×${o.cantidad}',
      for (final o in objetos.where((o) => o.zona == Zona.sinEquipar))
        o.cantidad == 1 ? o.nombre : '${o.nombre} ×${o.cantidad}',
    ].join('\n'),
  );
  final saldo = partida.saldoDe(p.nombre);
  if (saldo != 0) {
    final c = deCobre(saldo);
    pon('Gold', '${c.oro}');
    pon('Silver', '${c.plata}');
    pon('Copper', '${c.cobre}');
  }
  return (valores: v, marcadas: m);
}

/// «+6» y «+1 capa» → «+6 (+1)»: en la casilla no cabe más. Solo se añade
/// el extra si empieza por un número con signo.
String _corto(String mod, String extra) {
  final e = RegExp(r'^[+\-−]\s*\d+').firstMatch(extra.trim());
  if (mod.isEmpty) return extra;
  return e == null ? mod : '$mod (${e[0]!.replaceAll(' ', '')})';
}

// ---- Escribir en el PDF -----------------------------------------------------------

/// El resultado de rellenar la hoja.
class HojaRellena {
  HojaRellena(this.pdf, this.escritas, this.noCaben);

  final Uint8List pdf;

  /// Cuántas casillas se han escrito.
  final int escritas;

  /// Lo que no ha cabido (o no tiene casilla en esta hoja).
  final List<String> noCaben;
}

/// Las cajas largas que, llenas, siguen en otra.
const _continua = {
  'FeaturesTraits': 'Feat+Traits',
  'Feat+Traits': 'Feat+Traits 2',
  'Backstory': 'Backstory 1',
  'Equipment': 'Treasure',
  'Treasure': 'Treasure 2',
};

/// Rellena la [plantilla] (la hoja en blanco, o una ya rellena) con
/// [valores] y [marcadas] (nombres canónicos). No toca el original: añade
/// los cambios al final del fichero, como hace Acrobat al guardar.
HojaRellena rellenarHoja(
  Uint8List plantilla,
  Map<String, String> valores,
  Set<String> marcadas,
) {
  final crudo = String.fromCharCodes(plantilla);
  final cifra = CifradoPdf.de(crudo);
  final objetos = objetosDelPdf(plantilla, cifra: cifra);
  final casillas = casillasDe(objetos);
  final canon = nombresCanonicos(casillas);
  final porCanon = <String, CasillaPdf>{
    for (final c in casillas)
      if (canon[c.nombre] != null) canon[c.nombre]!: c,
  };

  // La letra de las casillas (la Helv de la hoja).
  final raiz = RegExp(r'/Root\s+(\d+)\s+(\d+)\s+R')
      .allMatches(crudo)
      .lastOrNull;
  final catalogo = raiz == null ? null : objetos[int.parse(raiz[1]!)];
  final refForm = catalogo == null
      ? null
      : RegExp(r'/AcroForm\s+(\d+)\s+\d+\s+R').firstMatch(catalogo.texto);
  final form = refForm == null ? null : objetos[int.parse(refForm[1]!)];
  var dr = form == null ? '' : _subDiccionario(form.texto, '/DR');
  if (RegExp(r'^\s*\d+\s+\d+\s+R').hasMatch(dr)) {
    dr = objetos[int.parse(dr.trim().split(RegExp(r'\s+')).first)]?.texto ?? '';
  }
  final helv =
      RegExp(r'/Helv\s+(\d+\s+\d+\s+R)').firstMatch(dr)?[1] ??
      RegExp(r'/(\w+)\s+(\d+\s+\d+\s+R)')
          .firstMatch(_subDiccionario(dr, '/Font'))?[2];

  var siguiente = objetos.keys.fold<int>(0, (a, b) => a > b ? a : b) + 1;
  final tamanoDeclarado = int.tryParse(
    RegExp(r'/Size\s+(\d+)').allMatches(crudo).lastOrNull?[1] ?? '',
  );
  if (tamanoDeclarado != null && tamanoDeclarado > siguiente) {
    siguiente = tamanoDeclarado;
  }

  final nuevos = <(int, int, List<int>)>[]; // número, generación, bytes
  final noCaben = <String>[];
  var escritas = 0;

  // Las cajas largas que se pasan siguen en la siguiente, si la hay.
  final pendientes = Map.of(valores);
  for (final e in valores.entries) {
    // Lo que esta hoja no tiene (la 4.5 no tiene «armadura puesta») se
    // deja sin decir nada: no es que no quepa.
    if (!porCanon.containsKey(e.key)) pendientes.remove(e.key);
  }

  // La letra con la que empezó un texto que sigue en otra caja: la
  // continuación no debe salir más grande.
  final letraDe = <String, double>{};
  void escribirTexto(CasillaPdf c, String clave, String valor) {
    final (lineas, letra, resto) = _encajar(c, valor, maxima: letraDe[clave]);
    if (resto.isNotEmpty) {
      final sigue = _continua[clave];
      if (sigue != null && porCanon.containsKey(sigue)) {
        letraDe[sigue] = letra;
        pendientes[sigue] = [
          resto,
          if (pendientes[sigue] != null) pendientes[sigue]!,
        ].join('\n\n');
      } else {
        noCaben.add(clave);
      }
    }
    // El aspecto: el texto pintado con la Helv de la hoja.
    final ap = siguiente++;
    final contenido = _aspecto(c, lineas, letra);
    final dict =
        '<</Type/XObject/Subtype/Form/BBox[0 0 ${_n(c.ancho)} ${_n(c.alto)}]'
        '${helv == null ? '' : '/Resources<</Font<</Helv $helv>>>>'}'
        '/Length ${_largoCifrado(cifra, contenido.length)}>>';
    nuevos.add((
      ap,
      0,
      [
        ...latin1.encode('$ap 0 obj\n$dict\nstream\n'),
        ...(cifra == null
            ? contenido
            : cifra.cifrar(ap, 0, Uint8List.fromList(contenido))),
        ...latin1.encode('\nendstream\nendobj\n'),
      ],
    ));
    var d = _sinClaves(c.texto, ['/V', '/AP', '/AS']);
    d = _anadir(d, '/V${_utf16(valor)}/AP<</N $ap 0 R>>');
    nuevos.add((c.num, c.gen, _objeto(c.num, c.gen, d, cifra)));
    escritas++;
  }

  // Se recorren en un orden fijo para que las continuaciones lleguen a
  // tiempo (la caja de la página 1 antes que la de la 2).
  final orden = [
    ...pendientes.keys.where((k) => !_continua.values.contains(k)),
    ..._continua.values,
  ];
  for (final clave in orden) {
    final valor = pendientes[clave];
    final c = porCanon[clave];
    if (valor == null || c == null || c.marcable) continue;
    escribirTexto(c, clave, _paraLaLetra(valor));
  }
  for (final clave in marcadas) {
    final c = porCanon[clave];
    if (c == null || !c.marcable) continue;
    var d = _sinClaves(c.texto, ['/V', '/AS']);
    d = _anadir(d, '/V/${c.encendida}/AS/${c.encendida}');
    nuevos.add((c.num, c.gen, _objeto(c.num, c.gen, d, cifra)));
    escritas++;
  }

  return HojaRellena(
    _anadirAlFinal(plantilla, crudo, objetos, nuevos, siguiente),
    escritas,
    noCaben,
  );
}

int _largoCifrado(CifradoPdf? c, int largo) =>
    c == null ? largo : c.largoCifrado(largo);

List<int> _objeto(int num, int gen, String dict, CifradoPdf? cifra) =>
    latin1.encode(
      '$num $gen obj\n'
      '${cifra == null ? dict : cadenasCifradas(dict, num, gen, cifra)}'
      '\nendobj\n',
    );

/// Los cambios, añadidos al final con su tabla de referencias (en flujo si
/// el original la tiene en flujo; si no, la clásica).
Uint8List _anadirAlFinal(
  Uint8List original,
  String crudo,
  Map<int, ObjetoPdf> objetos,
  List<(int, int, List<int>)> nuevos,
  int siguiente,
) {
  final prev = int.parse(
    RegExp(r'startxref\s+(\d+)').allMatches(crudo).last[1]!,
  );
  final enFlujo = !crudo.startsWith('xref', prev);
  // Lo que se copia del final anterior: raíz, información, ID y cifrado.
  final String cola;
  if (enFlujo) {
    final m = RegExp(r'\d+\s+\d+\s+obj\s*').matchAsPrefix(crudo, prev);
    final fin = crudo.indexOf('stream', prev);
    cola = crudo.substring(m?.end ?? prev, fin < 0 ? prev : fin);
  } else {
    final t = crudo.indexOf('trailer', prev);
    cola = crudo.substring(t, crudo.indexOf('startxref', t));
  }
  String copia(String clave) {
    final m = RegExp('$clave\\s*(\\d+\\s+\\d+\\s+R|\\[[^\\]]*\\])')
        .firstMatch(cola);
    return m == null ? '' : '$clave ${m[1]}';
  }

  final b = BytesBuilder()..add(original);
  if (original.isNotEmpty && original.last != 0x0A) b.addByte(0x0A);
  final sitios = <int, (int, int)>{}; // número → (posición, generación)
  for (final (num, gen, bytes) in nuevos) {
    sitios[num] = (b.length, gen);
    b.add(bytes);
  }
  final copiado = [
    copia('/Root'),
    copia('/Info'),
    copia('/ID'),
    copia('/Encrypt'),
  ].where((x) => x.isNotEmpty).join('');
  if (enFlujo) {
    final xref = siguiente;
    final inicio = b.length;
    sitios[xref] = (inicio, 0);
    final nums = sitios.keys.toList()..sort();
    final datos = BytesBuilder();
    for (final n in nums) {
      final (pos, gen) = sitios[n]!;
      datos
        ..addByte(1)
        ..add([
          (pos >> 24) & 0xFF,
          (pos >> 16) & 0xFF,
          (pos >> 8) & 0xFF,
          pos & 0xFF,
        ])
        ..add([(gen >> 8) & 0xFF, gen & 0xFF]);
    }
    final d = datos.toBytes();
    b
      ..add(
        latin1.encode(
          '$xref 0 obj\n<</Type/XRef/Size ${xref + 1}'
          '/Index[${nums.map((n) => '$n 1').join(' ')}]/W[1 4 2]'
          '/Prev $prev$copiado/Length ${d.length}>>\nstream\n',
        ),
      )
      ..add(d)
      ..add(latin1.encode('\nendstream\nendobj\nstartxref\n$inicio\n%%EOF\n'));
  } else {
    final inicio = b.length;
    final nums = sitios.keys.toList()..sort();
    final t = StringBuffer('xref\n');
    for (final n in nums) {
      final (pos, gen) = sitios[n]!;
      t.write(
        '$n 1\n${pos.toString().padLeft(10, '0')} ${gen.toString().padLeft(5, '0')} n \n',
      );
    }
    t.write(
      'trailer\n<</Size $siguiente/Prev $prev$copiado>>\n'
      'startxref\n$inicio\n%%EOF\n',
    );
    b.add(latin1.encode(t.toString()));
  }
  return b.toBytes();
}

/// El valor de [clave] en un diccionario: un diccionario `<<…>>`, una
/// referencia o lo que sea hasta la siguiente clave.
String _subDiccionario(String t, String clave) {
  final i = t.indexOf(clave);
  if (i < 0) return '';
  var j = i + clave.length;
  while (j < t.length && t[j].trim().isEmpty) {
    j++;
  }
  if (t.startsWith('<<', j)) {
    var nivel = 0;
    for (var k = j; k < t.length - 1; k++) {
      if (t.startsWith('<<', k)) {
        nivel++;
        k++;
      } else if (t.startsWith('>>', k)) {
        nivel--;
        k++;
        if (nivel == 0) return t.substring(j, k + 1);
      }
    }
    return t.substring(j);
  }
  final m = RegExp(r'\d+\s+\d+\s+R').matchAsPrefix(t, j);
  return m?[0] ?? '';
}

/// [t] sin las [claves] (y sus valores) del primer nivel del diccionario.
String _sinClaves(String t, List<String> claves) {
  var s = t;
  for (final k in claves) {
    while (true) {
      final m = RegExp('${RegExp.escape(k)}(?![A-Za-z0-9])').firstMatch(s);
      if (m == null) break;
      var j = m.end;
      while (j < s.length && s[j].trim().isEmpty) {
        j++;
      }
      int fin;
      if (s.startsWith('<<', j)) {
        var nivel = 0;
        fin = j;
        for (var k2 = j; k2 < s.length - 1; k2++) {
          if (s.startsWith('<<', k2)) {
            nivel++;
            k2++;
          } else if (s.startsWith('>>', k2)) {
            nivel--;
            k2++;
            if (nivel == 0) {
              fin = k2 + 1;
              break;
            }
          }
        }
      } else if (j < s.length && s[j] == '(') {
        fin = leerLiteral(s, j).$2;
      } else if (j < s.length && s[j] == '<') {
        fin = s.indexOf('>', j) + 1;
      } else if (j < s.length && s[j] == '/') {
        fin = RegExp(r'/[^\s/<>\[\]()]*').matchAsPrefix(s, j)!.end;
      } else {
        final r = RegExp(r'\d+\s+\d+\s+R|[-\d.]+|true|false|null')
            .matchAsPrefix(s, j);
        fin = r?.end ?? j;
      }
      s = s.substring(0, m.start) + s.substring(fin);
    }
  }
  return s;
}

/// Mete [extra] justo detrás del primer `<<`.
String _anadir(String t, String extra) {
  final i = t.indexOf('<<');
  return i < 0
      ? '<<$extra>>'
      : '${t.substring(0, i + 2)}$extra${t.substring(i + 2)}';
}

/// Un texto en UTF-16 con su marca, en hexadecimal: vale para cualquier letra.
String _utf16(String s) {
  final b = BytesBuilder()..add([0xFE, 0xFF]);
  for (final c in s.codeUnits) {
    b.add([(c >> 8) & 0xFF, c & 0xFF]);
  }
  return aHex(b.toBytes());
}

/// Lo que la Helv (latin-1) no sabe pintar, cambiado por algo parecido.
String _paraLaLetra(String s) => s
    .replaceAll(RegExp('[‘’´]'), "'")
    .replaceAll(RegExp('[“”«»]'), '"')
    .replaceAll(RegExp('[–—−]'), '-')
    .replaceAll('…', '...')
    .replaceAll('•', '·')
    .replaceAll('×', 'x')
    .replaceAll('\r\n', '\n')
    .replaceAll('\r', '\n')
    .replaceAll(RegExp(r'[^\x09\x0A\x20-\x7E\xA0-\xFF]'), '?');

// Anchos aproximados de la Helvetica, en milésimas de la letra.
double _anchoLetra(int c) {
  if (c == 0x20) return 278;
  const estrechas = 'iljI.,;:\'!|ft()[]';
  const anchas = 'mwMW@';
  final ch = String.fromCharCode(c);
  if (estrechas.contains(ch)) return 260;
  if (anchas.contains(ch)) return 860;
  if (ch.toUpperCase() == ch && ch.toLowerCase() != ch) return 700;
  if (RegExp(r'\d').hasMatch(ch)) return 556;
  return 540;
}

double _anchoTexto(String s, double letra) =>
    s.codeUnits.fold<double>(0, (a, c) => a + _anchoLetra(c)) * letra / 1000;

/// Parte el texto en líneas y elige la letra para que quepa en la casilla.
/// Devuelve las líneas, la letra y lo que no ha cabido.
(List<String>, double, String) _encajar(
  CasillaPdf c,
  String texto, {
  double? maxima,
}) {
  const margen = 2.0;
  final ancho = c.ancho - 2 * margen;
  if (!c.multilinea) {
    var letra = c.letra > 0 ? c.letra : (c.alto * 0.62).clamp(6.0, 11.0);
    final una = texto.replaceAll('\n', ' ');
    while (letra > 5 && _anchoTexto(una, letra) > ancho) {
      letra -= 0.5;
    }
    return ([una], letra, '');
  }
  List<String> partir(double letra) {
    final r = <String>[];
    for (final parrafo in texto.split('\n')) {
      var linea = '';
      for (final palabra in parrafo.split(' ')) {
        final prueba = linea.isEmpty ? palabra : '$linea $palabra';
        if (_anchoTexto(prueba, letra) <= ancho || linea.isEmpty) {
          linea = prueba;
        } else {
          r.add(linea);
          linea = palabra;
        }
      }
      r.add(linea);
    }
    return r;
  }

  var letra = c.letra > 0 ? c.letra : 9.0;
  if (maxima != null && maxima < letra) letra = maxima;
  var lineas = partir(letra);
  int caben(double l) => ((c.alto - 2 * margen) / (l * 1.15)).floor();
  while (letra > 6 && lineas.length > caben(letra)) {
    letra -= 0.5;
    lineas = partir(letra);
  }
  final n = caben(letra);
  if (lineas.length <= n) return (lineas, letra, '');
  // No cabe: lo que sobra sigue en otra caja (por párrafos, si se puede).
  return (
    lineas.sublist(0, n),
    letra,
    _restoDesde(texto, lineas.sublist(0, n)),
  );
}

/// El texto que queda después de las [usadas] líneas.
String _restoDesde(String texto, List<String> usadas) {
  var i = 0;
  for (final l in usadas) {
    final j = texto.indexOf(l, i);
    if (j >= 0) i = j + l.length;
  }
  return texto.substring(i).trim();
}

/// El dibujo de la casilla: el texto en líneas, alineado como diga.
List<int> _aspecto(CasillaPdf c, List<String> lineas, double letra) {
  final b = StringBuffer(
    '/Tx BMC\nq\n1 1 ${_n(c.ancho - 2)} ${_n(c.alto - 2)} re W n\nBT\n/Helv ${_n(letra)} Tf\n0 g\n',
  );
  final alto = letra * 1.15;
  var y = c.multilinea ? c.alto - 2 - letra : (c.alto - letra * 0.72) / 2;
  for (final l in lineas) {
    final w = _anchoTexto(l, letra);
    final x = switch (c.alineado) {
      1 => (c.ancho - w) / 2,
      2 => c.ancho - 2 - w,
      _ => 2.0,
    };
    b.write('1 0 0 1 ${_n(x)} ${_n(y)} Tm\n(${_escapar(l)}) Tj\n');
    y -= alto;
  }
  b.write('ET\nQ\nEMC\n');
  return latin1.encode(b.toString());
}

String _escapar(String s) =>
    s.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');

String _n(double x) => x.toStringAsFixed(2);
