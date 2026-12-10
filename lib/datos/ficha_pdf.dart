import 'dart:typed_data';

import 'hoja_oficial.dart' show casillasDe, nombresCanonicos;
import 'modelo.dart';
import 'pdf_cifrado.dart';

// Leer la ficha de un personaje desde la hoja rellenable en PDF.
//
// Es el mismo lector que la app web (`leerFormularioPdf` y compañía en su
// Index.html), pasado a Dart. La hoja es un PDF con FORMULARIO: cada casilla
// es un campo con nombre (CharacterName, DEXscore, Spells12…), así que se lee
// sin adivinar nada. Lo que es texto libre (rasgos, competencias) se parte con
// las mismas reglas que la web, sacadas de la ficha real del usuario.
//
// Del PDF solo se traen las características, los conjuros apuntados y los
// TOTALES de espacios de conjuro. El equipo, el tesoro y las monedas no: van
// en Objetos y en la bolsa.

// ---- Sacar los campos del formulario ---------------------------------------

/// Los campos rellenos del formulario del PDF: nombre → lo que pone, con
/// los nombres de la hoja de la web (la 4.5 del usuario se traduce: ver
/// `hoja_oficial.dart`). Vacío si el PDF no tiene formulario (escaneado,
/// imagen…). Vale con los PDF protegidos sin contraseña de apertura y con
/// los que guardan las casillas comprimidas.
Map<String, String> leerFormularioPdf(Uint8List bytes) {
  final texto = String.fromCharCodes(bytes); // latin-1: un byte, un carácter
  final objetos = objetosDelPdf(bytes, cifra: CifradoPdf.de(texto));
  final unido = StringBuffer();
  for (final o in objetos.values) {
    unido
      ..write('${o.num} ${o.gen} obj\n')
      ..write(o.texto)
      ..write('\nendobj\n');
  }
  final campos = camposDelPdf(unido.toString());
  final canon = nombresCanonicos(casillasDe(objetos));
  return {
    for (final e in campos.entries)
      canon[e.key.replaceAll(RegExp(r'\s+'), ' ')] ?? e.key: e.value,
  };
}

/// Deshace los escapes de una cadena de PDF y resuelve su codificación.
String textoPdf(String bruto) {
  final t = bruto
      .replaceAllMapped(
        RegExp(r'\\(\d{1,3})'),
        (m) => String.fromCharCode(int.parse(m[1]!, radix: 8) & 0xFF),
      )
      .replaceAllMapped(RegExp(r'\\([()\\])'), (m) => m[1]!)
      .replaceAll(RegExp(r'\\r\n?|\\n'), '\n')
      .replaceAll(r'\t', ' ');
  return _decodificar(t);
}

/// Una cadena en hexadecimal (`<FEFF00480061>`), que algunos programas usan.
String _textoHex(String hex) {
  var h = hex.replaceAll(RegExp(r'\s'), '');
  if (h.length.isOdd) h += '0';
  final b = StringBuffer();
  for (var i = 0; i + 1 < h.length; i += 2) {
    b.writeCharCode(int.parse(h.substring(i, i + 2), radix: 16));
  }
  return _decodificar(b.toString());
}

/// UTF-16 con su marca delante, o latin-1 tal cual.
String _decodificar(String t) {
  if (t.length >= 2 && t.codeUnitAt(0) == 0xFE && t.codeUnitAt(1) == 0xFF) {
    final b = StringBuffer();
    for (var i = 2; i + 1 < t.length; i += 2) {
      b.writeCharCode((t.codeUnitAt(i) << 8) | t.codeUnitAt(i + 1));
    }
    return b.toString();
  }
  return t;
}

final _reT = RegExp(r'/T\s*\(((?:[^()\\]|\\.)*)\)', dotAll: true);
final _reTHex = RegExp(r'/T\s*<([0-9A-Fa-f\s]*)>');
final _reV = RegExp(r'/V\s*\(((?:[^()\\]|\\.)*)\)', dotAll: true);
final _reVHex = RegExp(r'/V\s*<([0-9A-Fa-f\s]*)>');
final _reVN = RegExp(r'/V\s*/([A-Za-z0-9]+)');
final _rePar = RegExp(
  r'\[\s*\(((?:[^()\\]|\\.)*)\)\s*\(((?:[^()\\]|\\.)*)\)\s*\]',
  dotAll: true,
);

/// Lee el /Opt de un desplegable: pares [valor guardado, texto que se ve].
List<List<String>>? _opciones(String obj) {
  final i = obj.indexOf('/Opt');
  if (i < 0) return null;
  final j = obj.indexOf('[', i);
  if (j < 0) return null;
  var nivel = 0;
  var fin = -1;
  for (var k = j; k < obj.length; k++) {
    if (obj[k] == '[') {
      nivel++;
    } else if (obj[k] == ']') {
      nivel--;
      if (nivel == 0) {
        fin = k;
        break;
      }
    }
  }
  if (fin < 0) return null;
  final pares = [
    for (final m in _rePar.allMatches(obj.substring(j + 1, fin)))
      [textoPdf(m[1]!), textoPdf(m[2]!)],
  ];
  return pares.isEmpty ? null : pares;
}

/// Los campos con valor que hay en el texto de un PDF.
Map<String, String> camposDelPdf(String texto) {
  final campos = <String, String>{};
  for (final o in texto.split(RegExp(r'\bendobj\b'))) {
    if (!o.contains('/FT') && !o.contains('/Widget')) continue;
    final t = _reT.firstMatch(o);
    final th = t == null ? _reTHex.firstMatch(o) : null;
    if (t == null && th == null) continue;
    final nombre = (t != null ? textoPdf(t[1]!) : _textoHex(th![1]!)).trim();
    if (campos.containsKey(nombre)) continue; // el primero manda (el padre)
    final v = _reV.firstMatch(o);
    final vh = v == null ? _reVHex.firstMatch(o) : null;
    final vn = _reVN.firstMatch(o);
    var valor = '';
    if (v != null || vh != null) {
      valor = v != null ? textoPdf(v[1]!) : _textoHex(vh![1]!);
      // un desplegable guarda un código («halfelf», «3»): se traduce a lo
      // que se ve
      final opt = _opciones(o);
      final par = opt?.where((x) => x[0] == valor).firstOrNull;
      if (par != null) valor = par[1];
    } else if (vn != null) {
      valor = vn[1] == 'Off' ? '' : 'sí';
    }
    valor = valor
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    if (valor.isNotEmpty) campos[nombre] = valor;
  }
  return campos;
}

// ---- Traducir los campos a líneas de la ficha --------------------------------

/// Una línea de la ficha tal como sale del PDF.
class LineaPdf {
  LineaPdf(this.bloque, this.campo, this.valor);

  final String bloque;
  final String campo;
  String valor;
  int orden = 0;
}

// [campo del PDF, bloque, etiqueta]. El ORDEN de esta lista es el de la
// ficha. Dos entradas con la misma etiqueta y bloque se juntan (la hoja parte
// la historia en varias cajas). Etiqueta vacía = caja larga que puede traer
// varios rasgos, cada uno con su nombre.
const _mapa = [
  ['CharacterName', 'Identidad', 'Nombre'],
  ['ClassLevel', 'Identidad', 'Clase y nivel'],
  ['Race', 'Identidad', 'Raza'],
  ['Background', 'Identidad', 'Trasfondo'],
  ['Alignment', 'Identidad', 'Alineamiento'],
  ['PlayerName', 'Identidad', 'Jugador'],
  ['ExperiencePoints', 'Identidad', 'Puntos de experiencia'],
  ['FactionName', 'Identidad', 'Facción'],
  ['AC', 'Combate', 'Clase de armadura'],
  ['ArmorWorn', 'Combate', 'Armadura puesta'],
  ['ACworn', 'Combate', 'CA de la armadura'],
  ['shieldyes', 'Combate', 'Escudo'],
  ['Init', 'Combate', 'Iniciativa'],
  ['Speed', 'Combate', 'Velocidad'],
  ['HPMax', 'Combate', 'Puntos de golpe máximos'],
  ['CurrentHP', 'Combate', 'Puntos de golpe actuales'],
  ['TempHP', 'Combate', 'Puntos de golpe temporales'],
  ['HitDiceTotal', 'Combate', 'Dados de golpe'],
  ['Text1', 'Combate', 'Dados de golpe'],
  ['ProfBonus', 'Combate', 'Bonificador por competencia'],
  ['PWP', 'Combate', 'Percepción pasiva'],
  ['InspYes', 'Combate', 'Inspiración'],
  ['SpellClass', 'Conjuros', 'Clase lanzadora'],
  ['SpellAbility', 'Conjuros', 'Aptitud mágica'],
  ['SpellSaveDC', 'Conjuros', 'CD de salvación de conjuros'],
  ['SAB', 'Conjuros', 'Bonificador de ataque de conjuro'],
  // ProfsLangs NO está aquí: se parte aparte, en partirCompetencias()
  ['FeaturesTraits', 'Rasgos y atributos', ''],
  ['Feat+Traits', 'Rasgos y atributos', ''],
  ['Feat+Traits 2', 'Rasgos y atributos', ''],
  ['AttacksSpellsMisc', 'Rasgos y atributos', ''],
  ['PersonalityTraits', 'Personalidad', 'Rasgos de personalidad'],
  ['Ideals', 'Personalidad', 'Ideales'],
  ['Bonds', 'Personalidad', 'Vínculos'],
  ['Flaws', 'Personalidad', 'Defectos'],
  ['Age', 'Aspecto', 'Edad'],
  ['Height', 'Aspecto', 'Altura'],
  ['Weight', 'Aspecto', 'Peso'],
  ['Eyes', 'Aspecto', 'Ojos'],
  ['Skin', 'Aspecto', 'Piel'],
  ['Hair', 'Aspecto', 'Pelo'],
  ['Backstory', 'Historia', 'Historia'],
  ['Backstory 1', 'Historia', 'Historia'],
  ['Backstory 2', 'Historia', 'Historia'],
  ['Backstory 3', 'Historia', 'Historia'],
  ['Allies', 'Historia', 'Aliados y organizaciones'],
  // El TESORO no entra: son objetos y monedas.
];

// El bonificador de ataque se escribe con signo si viene pelado. La CD NO: es
// un número al que se tira («CD 14», nunca «+14»).
const _conSigno = ['SAB'];

const _atributos = [
  ['STRscore', 'STRbonus', 'Fuerza'],
  ['DEXscore', 'DEXbonus', 'Destreza'],
  ['CONscore', 'CONbonus', 'Constitución'],
  ['INTscore', 'INTbonus', 'Inteligencia'],
  ['WISscore', 'WISbonus', 'Sabiduría'],
  ['CHAscore', 'CHAbonus', 'Carisma'],
];

const _salvaciones = [
  ['STRsave', 'STRsavePROF', 'Fuerza'],
  ['DEXsave', 'DEXsavePROF', 'Destreza'],
  ['CONsave', 'CONsavePROF', 'Constitución'],
  ['INTsave', 'INTsavePROF', 'Inteligencia'],
  ['WISsave', 'WISsavePROF', 'Sabiduría'],
  ['CHAsave', 'CHAsavePROF', 'Carisma'],
];

const _habilidades = [
  ['Acrobatics', 'acroPROF', 'Acrobacias (Des)'],
  ['AnHan', 'anhanPROF', 'T. con animales (Sab)'],
  ['Arcana', 'arcanaPROF', 'C. Arcano (Int)'],
  ['Athletics', 'athPROF', 'Atletismo (Fue)'],
  ['Deception', 'decepPROF', 'Engaño (Car)'],
  ['History', 'histPROF', 'Historia (Int)'],
  ['Insight', 'insightPROF', 'Perspicacia (Sab)'],
  ['Intimidation', 'intimPROF', 'Intimidación (Car)'],
  ['Investigation', 'investPROF', 'Investigación (Int)'],
  ['Medicine', 'medPROF', 'Medicina (Sab)'],
  ['Nature', 'naturePROF', 'Naturaleza (Int)'],
  ['Perception', 'perPROF', 'Percepción (Sab)'],
  ['Performance', 'perfPROF', 'Interpretación (Car)'],
  ['Persuasion', 'persPROF', 'Persuasión (Car)'],
  ['Religion', 'religPROF', 'Religión (Int)'],
  ['SleightofHand', 'sohPROF', 'Juego de manos (Des)'],
  ['Stealth', 'stealthPROF', 'Sigilo (Des)'],
  ['Survival', 'survPROF', 'Supervivencia (Sab)'],
];

// La caja «otras competencias e idiomas» es texto libre, pero se escribe con
// encabezados (==IDIOMAS==, IDIOMAS:, o la palabra sola en mayúsculas). Se
// parte para que los IDIOMAS queden en su propia línea. Una competencia es lo
// que el personaje SABE usar, no lo que lleva: no se cruza con el equipo.
final _etiquetaComp = [
  (RegExp('IDIOMA|LENGUA|LANGUAGE', caseSensitive: false), 'Idiomas'),
  (RegExp('ARMADURA|ARMOR', caseSensitive: false), 'Armaduras'),
  (
    RegExp('HERRAMIENTA|INSTRUMENTO|TOOL', caseSensitive: false),
    'Herramientas',
  ),
  (RegExp('ARMA|WEAPON', caseSensitive: false), 'Armas'),
];
const _ordenComp = ['Idiomas', 'Armaduras', 'Armas', 'Herramientas'];

/// ¿Es un encabezado? Si va marcado (==X==, X:) o está todo en mayúsculas.
String _tituloComp(String linea) {
  final limpio = linea
      .replaceFirst(RegExp(r'^[=\-_*\s]+'), '')
      .replaceFirst(RegExp(r'[=\-_*\s:]+$'), '')
      .trim();
  if (limpio.isEmpty || limpio.length > 28) return '';
  final marcado =
      RegExp(r'^\s*[=\-_*]').hasMatch(linea) ||
      RegExp(r':\s*$').hasMatch(linea);
  if (!marcado && limpio != limpio.toUpperCase()) return '';
  return limpio;
}

/// [[etiqueta, contenido], …]. Sin encabezados, la caja de una pieza.
List<List<String>> partirCompetencias(String? texto) {
  final t = texto ?? '';
  final grupos = <(String, List<String>)>[];
  var conTitulos = false;
  for (final linea in t.split('\n')) {
    final titulo = _tituloComp(linea);
    if (titulo.isNotEmpty) {
      conTitulos = true;
      final par = _etiquetaComp.where((x) => x.$1.hasMatch(titulo)).firstOrNull;
      grupos.add((
        par?.$2 ?? titulo[0] + titulo.substring(1).toLowerCase(),
        <String>[],
      ));
    } else if (grupos.isNotEmpty) {
      grupos.last.$2.add(linea);
    } else if (linea.trim().isNotEmpty) {
      grupos.add(('Competencias', [linea]));
    }
  }
  if (!conTitulos) {
    final todo = t.trim();
    return todo.isEmpty
        ? []
        : [
            ['Competencias e idiomas', todo],
          ];
  }
  final limpios = [
    for (final g in grupos)
      if (g.$2.join('\n').trim().isNotEmpty) [g.$1, g.$2.join('\n').trim()],
  ];
  int peso(String e) {
    final i = _ordenComp.indexOf(e);
    return i < 0 ? _ordenComp.length : i;
  }

  // sort estable: a igual peso, como venían
  final sitio = {for (var i = 0; i < limpios.length; i++) limpios[i]: i};
  limpios.sort((a, b) {
    final p = peso(a[0]).compareTo(peso(b[0]));
    return p != 0 ? p : sitio[a]!.compareTo(sitio[b]!);
  });
  return limpios;
}

/// Parte una caja de texto largo en los rasgos que lleva dentro.
///
/// Sacado de la ficha real del usuario, donde los rasgos aparecen de cuatro
/// formas distintas («Nombre:», «Nombre: (algo)», sin dos puntos tras una
/// línea en blanco, y con el texto pegado debajo). Lo que marca un nombre es
/// estar SOLO en su línea empezando un bloque: corto (≤ 60), sin punto ni
/// coma al final, tras una línea en blanco y con texto debajo. Y un rasgo sin
/// texto no es un rasgo: si el anterior sigue vacío, la línea es cuerpo.
/// Sin ningún nombre, la caja entera, sin tocar.
List<List<String>> partirRasgos(String? texto) {
  final lineas = (texto ?? '').split('\n');
  bool pareceNombre(String linea, int i) {
    final t = linea.trim();
    if (t.isEmpty || t.length > 60 || RegExp(r'[.,;]$').hasMatch(t)) {
      return false;
    }
    final empiezaBloque =
        lineas.take(i).every((l) => l.trim().isEmpty) ||
        lineas[i - 1].trim().isEmpty;
    return empiezaBloque && lineas.skip(i + 1).any((l) => l.trim().isNotEmpty);
  }

  final grupos = <(String, List<String>)>[];
  bool anteriorVacio() =>
      grupos.isNotEmpty && !grupos.last.$2.any((l) => l.trim().isNotEmpty);
  for (var i = 0; i < lineas.length; i++) {
    final linea = lineas[i];
    if (pareceNombre(linea, i) && !anteriorVacio()) {
      grupos.add((linea.trim().replaceFirst(RegExp(r'[:.]\s*$'), ''), []));
    } else if (grupos.isNotEmpty) {
      grupos.last.$2.add(linea);
    }
  }
  final limpios = [
    for (final g in grupos)
      if (g.$2.join('\n').trim().isNotEmpty) [g.$1, g.$2.join('\n').trim()],
  ];
  return limpios.isNotEmpty
      ? limpios
      : [
          ['', (texto ?? '').trim()],
        ];
}

String _signo(String? v) {
  final s = (v ?? '').trim();
  return s.isEmpty || !RegExp(r'^\d').hasMatch(s) ? s : '+$s';
}

/// Los campos del PDF convertidos en líneas de la ficha, ya ordenadas.
List<LineaPdf> fichaDesdePdf(Map<String, String> campos) {
  final filas = <LineaPdf>[];
  void pon(String bloque, String campo, String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty || campo.isEmpty) return;
    final ya = filas
        .where((f) => f.bloque == bloque && f.campo == campo)
        .firstOrNull;
    if (ya != null) {
      ya.valor += '\n\n$v';
    } else {
      filas.add(LineaPdf(bloque, campo, v));
    }
  }

  for (final [pdf, bloque, etiqueta] in _mapa) {
    var v = campos[pdf];
    if (v == null || v.isEmpty) continue;
    if (_conSigno.contains(pdf)) v = _signo(v);
    if (etiqueta.isNotEmpty) {
      pon(bloque, etiqueta, v);
      continue;
    }
    for (final [nombre, texto] in partirRasgos(v)) {
      pon(bloque, nombre.isEmpty ? bloque : nombre, texto);
    }
  }
  for (final [et, txt] in partirCompetencias(campos['ProfsLangs'])) {
    pon('Competencias e idiomas', et, txt);
  }
  for (final [sc, bo, et] in _atributos) {
    final p = campos[sc] ?? '';
    final m = campos[bo] ?? '';
    if (p.isEmpty && m.isEmpty) continue;
    pon(
      'Atributos',
      et,
      p.isNotEmpty ? p + (m.isNotEmpty ? ' (${_signo(m)})' : '') : _signo(m),
    );
  }
  for (final (lista, bloque) in [
    (_salvaciones, 'Tiradas de salvación'),
    (_habilidades, 'Habilidades'),
  ]) {
    for (final [va, pr, et] in lista) {
      final v = campos[va] ?? '';
      final comp = (campos[pr] ?? '').isNotEmpty;
      if (v.isEmpty && !comp) continue;
      pon(bloque, et, _signo(v) + (comp ? ' · competente' : ''));
    }
  }
  for (var i = 1; i <= 3; i++) {
    final trozos = [
      campos['Attack$i'],
      campos['AtkBonus$i'],
      campos['Damage$i'],
    ].whereType<String>().where((x) => x.isNotEmpty);
    if (trozos.isNotEmpty) pon('Ataques', 'Ataque $i', trozos.join(' · '));
  }
  for (var i = 0; i < filas.length; i++) {
    filas[i].orden = i + 1;
  }
  return filas;
}

// ---- Conjuros y espacios de conjuro ------------------------------------------

/// A qué nivel pertenece cada casilla `SpellsN` de la hoja. Sale de MEDIR el
/// PDF (la posición de cada casilla bajo su caja de nivel), no de adivinar.
const nivelCasilla = [
  [1, 8, 0],
  [9, 20, 1],
  [21, 33, 2],
  [34, 46, 3],
  [47, 59, 4],
  [60, 68, 5],
  [69, 77, 6],
  [78, 86, 7],
  [87, 93, 8],
  [94, 100, 9],
];

const _vacias = ['de', 'del', 'la', 'el', 'los', 'las', 'y', 'of', 'the'];

List<String> _palabras(String s) =>
    paraBuscar(s)
        .replaceAll('ñ', 'n')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'\(.*?\)'), ' ')
        .split(RegExp('[^a-z0-9]+'))
        .where((p) => p.length >= 3 && !_vacias.contains(p))
        .toList();

String _aplanar(String s) => _palabras(s).join();

/// Parecido de 0 a 1: cuántas palabras de un nombre encuentran pareja en el
/// otro (igual, o con las cuatro primeras letras iguales).
double parecido(String a, String b) {
  final pa = _palabras(a);
  final pb = _palabras(b);
  if (pa.isEmpty || pb.isEmpty) return 0;
  final usadas = <int>{};
  var n = 0;
  for (final x in pa) {
    for (var j = 0; j < pb.length; j++) {
      final y = pb[j];
      if (usadas.contains(j)) continue;
      if (x == y ||
          (x.length >= 4 &&
              y.length >= 4 &&
              x.substring(0, 4) == y.substring(0, 4))) {
        usadas.add(j);
        n++;
        break;
      }
    }
  }
  return n / (pa.length > pb.length ? pa.length : pb.length);
}

/// Cómo se ha encontrado un conjuro de la hoja en la biblioteca.
enum Emparejado { exacto, parecido, nada, repetido }

/// Busca el conjuro en la biblioteca: por nombre exacto (español o inglés)
/// y, si no, por parecido, porque la misma magia se traduce de varias formas
/// («Palabra Curativa» / «Palabra de Curación»). El parecido tiene que ganar
/// al segundo candidato con claridad, y se avisa de cuáles entran así.
(Conjuro?, Emparejado) emparejarConjuro(String nombre, List<Conjuro> biblio) {
  final q = _aplanar(nombre);
  final exacto = biblio
      .where((c) => _aplanar(c.nombre) == q || _aplanar(c.nombreEN) == q)
      .firstOrNull;
  if (exacto != null) return (exacto, Emparejado.exacto);
  final puntos = [
    for (final c in biblio)
      (
        c,
        parecido(nombre, c.nombre) > parecido(nombre, c.nombreEN)
            ? parecido(nombre, c.nombre)
            : parecido(nombre, c.nombreEN),
      ),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  if (puntos.isEmpty) return (null, Emparejado.nada);
  final mejor = puntos[0];
  final segundo = puntos.length > 1 ? puntos[1].$2 : 0.0;
  if (mejor.$2 >= 0.5 && mejor.$2 - segundo >= 0.2) {
    return (mejor.$1, Emparejado.parecido);
  }
  return (null, Emparejado.nada);
}

/// Un conjuro apuntado en la hoja.
class ConjuroHoja {
  ConjuroHoja(this.casilla, this.nombre, this.nivelHoja);

  final int casilla;
  final String nombre;
  final int nivelHoja;
}

/// Los conjuros escritos en la hoja, con el nivel del bloque donde están.
List<ConjuroHoja> conjurosDesdePdf(Map<String, String> campos) {
  final lista = <ConjuroHoja>[];
  for (final e in campos.entries) {
    final m = RegExp(r'^Spells(\d+)$').firstMatch(e.key);
    if (m == null) continue;
    final txt = e.value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (txt.isEmpty) continue;
    final n = int.parse(m[1]!);
    final bloque = nivelCasilla
        .where((r) => n >= r[0] && n <= r[1])
        .firstOrNull;
    lista.add(ConjuroHoja(n, txt, bloque?[2] ?? 0));
  }
  return lista..sort((a, b) => a.casilla.compareTo(b.casilla));
}

/// Los espacios de conjuro: solo los TOTALES, por nivel. La casilla de al
/// lado se llama «restantes» en el formulario pero la hoja española la
/// rotula «gastados»: no se sabe qué es, así que entran todos libres.
Map<int, int> ranurasDesdePdf(Map<String, String> campos) => {
  for (var n = 1; n <= 9; n++)
    if ((int.tryParse(
              (campos['SlotsTot$n'] ?? '').replaceAll(RegExp(r'[^\d]'), ''),
            ) ??
            0) >
        0)
      n: int.parse((campos['SlotsTot$n']!).replaceAll(RegExp(r'[^\d]'), '')),
};

/// Un conjuro de la hoja ya cruzado con la biblioteca y con lo que tiene el
/// personaje.
class ConjuroPdf {
  ConjuroPdf(this.hoja, this.ficha, this.como);

  final ConjuroHoja hoja;

  /// Su ficha en la biblioteca, si se ha encontrado.
  final Conjuro? ficha;
  final Emparejado como;

  int get nivel => ficha?.nivel ?? hoja.nivelHoja;
  bool get distintoNivel => ficha != null && nivel != hoja.nivelHoja;

  /// El conjuro listo para dárselo a [personaje]. Si no está en la
  /// biblioteca, solo con lo que dice la hoja: sin inventarse nada.
  Conjuro para(String personaje) =>
      ficha?.copiaPara(personaje) ??
      Conjuro(
        personaje: personaje,
        nombre: hoja.nombre,
        nivel: hoja.nivelHoja,
        etiquetas: 'de la hoja, sin datos',
      );
}

/// Cruza lo apuntado en la hoja con la biblioteca y con los que ya tiene.
List<ConjuroPdf> prepararConjurosPdf(
  Map<String, String> campos,
  List<Conjuro> biblioteca,
  List<Conjuro> suyos,
) => [
  for (final x in conjurosDesdePdf(campos))
    () {
      final (c, como) = emparejarConjuro(x.nombre, biblioteca);
      final ya = suyos.any(
        (s) =>
            _aplanar(s.nombre) == _aplanar(x.nombre) ||
            (c != null && _aplanar(s.nombre) == _aplanar(c.nombre)),
      );
      return ConjuroPdf(x, c, ya ? Emparejado.repetido : como);
    }(),
];

/// Lo que el importador NO se lleva, para decirlo en vez de callarlo.
List<String> loQueNoImporta(Map<String, String> campos) => [
  if (campos.containsKey('Equipment') ||
      campos.containsKey('Treasure') ||
      campos.containsKey('Treasure 2'))
    'el equipo y el tesoro (ya los llevas en Objetos)',
  if ([
    'Copper',
    'Silver',
    'Electrum',
    'Gold',
    'Platinum',
  ].any(campos.containsKey))
    'las monedas (las lleva la bolsa; en esta hoja las etiquetas y los '
        'nombres internos no van en el mismo orden y no se adivina)',
  if (campos.keys.any((k) => RegExp(r'^SlotsRemaining\d$').hasMatch(k)))
    'los espacios ya gastados (entran todos libres y los gastas jugando)',
];
