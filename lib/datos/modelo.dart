import 'dart:math';

// El modelo de datos. Es el mismo que el de la app web (las pestañas de la
// hoja de Google), con los mismos nombres de columna al guardar, para que
// importar la hoja, exportar y la copia de seguridad sean el mismo formato.
//
// Reglas heredadas de la web (ver CLAUDE.md de AppInventarioRol):
//  - Las filas se enlazan con su dueño por NOMBRE, comparado con [norm].
//  - El dinero se calcula siempre en cobre (1 oro = 10 plata = 100 cobre).
//  - Las fechas son texto `yyyy-MM-dd`.
//  - Estado vacío = activo; cantidad vacía = 1.

// --- Texto y fechas ---------------------------------------------------------

const _acentos = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
};

/// Minúsculas y sin acentos, para buscar: «Mágico» encuentra «magico».
String paraBuscar(String s) => s
    .toLowerCase()
    .split('')
    .map((c) => _acentos[c] ?? c)
    .join()
    .trim();

/// Para comparar nombres de personaje: además, sin espacios.
/// «mamacíta » encuentra a «Mamacita».
String norm(String s) => paraBuscar(s).replaceAll(RegExp(r'\s+'), '');

String hoy() => fechaDe(DateTime.now());

String fechaDe(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// `2023-07-23` → `23/07/2023`, para enseñarla.
String fechaBonita(String f) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(f);
  return m == null ? f : '${m[3]}/${m[2]}/${m[1]}';
}

final _azar = Random();

/// Un identificador de 8 cifras hexadecimales con al menos una a, b, c, d o
/// f. La `e` NO vale: una hoja de cálculo leería `330e0058` como un número
/// en notación científica y lo estropearía (le pasó a la app web).
String uid() {
  const hex = '0123456789abcdef';
  const letras = 'abcdf';
  final c = List.generate(8, (_) => hex[_azar.nextInt(16)]);
  if (!c.any(letras.contains)) {
    c[_azar.nextInt(8)] = letras[_azar.nextInt(letras.length)];
  }
  return c.join();
}

// --- Leer valores que vienen de la hoja -------------------------------------

String _texto(Object? v) => v == null ? '' : '$v'.replaceAll('​', '').trim();

/// Los números de la hoja llegan como `2.0`.
int _entero(Object? v, {int siVacio = 0}) {
  final t = _texto(v).replaceAll(',', '.');
  if (t.isEmpty) return siVacio;
  return (double.tryParse(t) ?? siVacio.toDouble()).round();
}

bool _si(Object? v) {
  if (v is bool) return v;
  final t = paraBuscar(_texto(v));
  return t == '1' || t == '1.0' || t == 'true' || t == 'verdadero' ||
      t == 'si' || t == 'x';
}

/// Una fecha de la hoja: ya como texto, o el número de serie de Excel
/// (días desde el 30 de diciembre de 1899).
String _fecha(Object? v) {
  final t = _texto(v);
  if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(t)) return t.substring(0, 10);
  final serie = double.tryParse(t);
  if (serie != null && serie > 20000 && serie < 80000) {
    return fechaDe(DateTime.utc(1899, 12, 30).add(Duration(days: serie.round())));
  }
  return t;
}

/// El ID de la hoja, siempre como texto (`8.0105E26` se queda tal cual: lo
/// único que importa es que sea el mismo en todas partes).
String _id(Object? v) {
  final t = _texto(v);
  return t.isEmpty ? uid() : t;
}

// --- Monedas ----------------------------------------------------------------

int aCobre(int oro, int plata, int cobre) => oro * 100 + plata * 10 + cobre;

/// Reparte [n] monedas de cobre en oro, plata y cobre, con el signo en las
/// tres: −35 → (0, −3, −5).
({int oro, int plata, int cobre}) deCobre(int n) {
  final signo = n < 0 ? -1 : 1;
  var r = n.abs();
  final oro = r ~/ 100;
  r -= oro * 100;
  final plata = r ~/ 10;
  r -= plata * 10;
  return (oro: signo * oro, plata: signo * plata, cobre: signo * r);
}

/// 1035 → «10 po · 3 pp · 5 pc» (se omiten las monedas a cero).
String fmtMonedas(int cobre) {
  if (cobre == 0) return '0 po';
  final m = deCobre(cobre.abs());
  return [
    if (m.oro != 0) '${m.oro} po',
    if (m.plata != 0) '${m.plata} pp',
    if (m.cobre != 0) '${m.cobre} pc',
  ].join(' · ');
}

/// Con el signo UNA vez delante: «−3 po · 5 pp», no «−3 po · −5 pp».
String fmtMovimiento(int cobre) =>
    (cobre > 0 ? '+' : cobre < 0 ? '−' : '') + fmtMonedas(cobre.abs());

// --- Tipos de objeto --------------------------------------------------------

/// Los tipos, tal como se guardan (ASCII y minúsculas), con su nombre para
/// enseñar. Vacío = sin clasificar, que va al final.
const tipos = {
  'arma': 'Armas',
  'armadura': 'Armaduras',
  'escudo': 'Escudos',
  'municion': 'Munición',
  'consumible': 'Consumibles',
  'magico': 'Mágicos',
  'tesoro': 'Tesoro',
  'herramienta': 'Herramientas',
  'ropa': 'Ropa',
  'montura': 'Monturas',
  'otro': 'Otros',
};

String nombreTipo(String tipo) => tipos[tipo] ?? 'Sin clasificar';

const estados = {
  'activo': 'En uso',
  'usado': 'Usado / gastado',
  'perdido': 'Perdido',
  'vendido': 'Vendido',
};

/// Las tres pestañas de Objetos: la misma lista mirada de tres maneras.
enum Zona { equipado, sinEquipar, historico }

// --- Las filas --------------------------------------------------------------

class Personaje {
  Personaje({
    String? id,
    required this.nombre,
    this.tipo = 'personaje',
    this.jugador = '',
    this.activo = true,
    this.notas = '',
  }) : id = id ?? uid();

  factory Personaje.deFila(Map<String, dynamic> f) => Personaje(
    id: _id(f['ID']),
    nombre: _texto(f['Nombre']),
    tipo: _texto(f['Tipo']).isEmpty ? 'personaje' : _texto(f['Tipo']),
    jugador: _texto(f['Jugador']),
    // Una fila escrita a mano no lo trae: vacío = activo.
    activo: _texto(f['Activo']).isEmpty || _si(f['Activo']),
    notas: _texto(f['Notas']),
  );

  final String id;
  String nombre;

  /// `personaje`, `baul` (el alijo común) o `grupo` (fila técnica para las
  /// notas de campaña: no sale en el selector).
  String tipo;
  String jugador;
  bool activo;
  String notas;

  bool get esBaul => tipo == 'baul';

  Map<String, dynamic> aFila() => {
    'ID': id,
    'Nombre': nombre,
    'Tipo': tipo,
    'Jugador': jugador,
    'Activo': activo,
    'Notas': notas,
  };
}

class Objeto {
  Objeto({
    String? id,
    required this.personaje,
    String? fecha,
    required this.nombre,
    this.cantidad = 1,
    this.estado = 'activo',
    this.tipo = '',
    this.equipado = false,
    this.bonus = '',
    this.descripcion = '',
    this.etiquetas = '',
    this.requiereVinculo = false,
    this.vinculado = false,
  }) : id = id ?? uid(),
       fecha = fecha ?? hoy();

  factory Objeto.deFila(Map<String, dynamic> f) => Objeto(
    id: _id(f['ID']),
    personaje: _texto(f['Personaje']),
    fecha: _fecha(f['Fecha']),
    nombre: _texto(f['Objeto']),
    cantidad: _entero(f['Cantidad'], siVacio: 1),
    estado: _texto(f['Estado']).isEmpty ? 'activo' : _texto(f['Estado']),
    tipo: paraBuscar(_texto(f['Tipo'])),
    equipado: _si(f['Equipado']),
    bonus: _texto(f['Bonus']),
    descripcion: _texto(f['Descripcion']),
    etiquetas: _texto(f['Etiquetas']),
    requiereVinculo: _si(f['RequiereVinculo']),
    vinculado: _si(f['Vinculado']),
  );

  final String id;
  String personaje;
  String fecha;
  String nombre;
  int cantidad;
  String estado;
  String tipo;
  bool equipado;
  String bonus;
  String descripcion;
  String etiquetas;

  /// El objeto pide sintonización / la tiene hecha ahora mismo. Son dos
  /// hechos distintos: se puede llevar algo que la pide sin haberla hecho.
  bool requiereVinculo;
  bool vinculado;

  bool get activo => estado == 'activo';

  /// Lo perdido manda: se mira el estado antes que si va equipado.
  Zona get zona => !activo
      ? Zona.historico
      : equipado
      ? Zona.equipado
      : Zona.sinEquipar;

  List<String> get listaEtiquetas => etiquetas
      .split(RegExp(r'[,;]'))
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  Objeto copia({String? personaje, int? cantidad}) => Objeto(
    personaje: personaje ?? this.personaje,
    fecha: fecha,
    nombre: nombre,
    cantidad: cantidad ?? this.cantidad,
    estado: estado,
    tipo: tipo,
    bonus: bonus,
    descripcion: descripcion,
    etiquetas: etiquetas,
    requiereVinculo: requiereVinculo,
  );

  Map<String, dynamic> aFila() => {
    'ID': id,
    'Personaje': personaje,
    'Fecha': fecha,
    'Objeto': nombre,
    'Cantidad': cantidad,
    'Estado': estado,
    'Tipo': tipo,
    'Equipado': equipado,
    'Bonus': bonus,
    'Descripcion': descripcion,
    'Etiquetas': etiquetas,
    'RequiereVinculo': requiereVinculo,
    'Vinculado': vinculado,
  };
}

/// Un movimiento de dinero, con signo: un gasto va en negativo. No hay
/// saldo guardado: el saldo es la suma.
class Movimiento {
  Movimiento({
    String? id,
    required this.personaje,
    String? fecha,
    required this.concepto,
    required this.cobre,
  }) : id = id ?? uid(),
       fecha = fecha ?? hoy();

  factory Movimiento.deFila(Map<String, dynamic> f) => Movimiento(
    id: _id(f['ID']),
    personaje: _texto(f['Personaje']),
    fecha: _fecha(f['Fecha']),
    concepto: _texto(f['Concepto']),
    cobre: aCobre(_entero(f['Oro']), _entero(f['Plata']), _entero(f['Cobre'])),
  );

  final String id;
  String personaje;
  String fecha;
  String concepto;

  /// El importe entero, en monedas de cobre.
  int cobre;

  Map<String, dynamic> aFila() {
    final m = deCobre(cobre);
    return {
      'ID': id,
      'Personaje': personaje,
      'Fecha': fecha,
      'Concepto': concepto,
      'Oro': m.oro,
      'Plata': m.plata,
      'Cobre': m.cobre,
    };
  }
}

// --- Conjuros ---------------------------------------------------------------

/// Las escuelas de magia, tal como se guardan (ASCII y minúsculas), con su
/// nombre para enseñar.
const escuelas = {
  'abjuracion': 'Abjuración',
  'adivinacion': 'Adivinación',
  'conjuracion': 'Conjuración',
  'encantamiento': 'Encantamiento',
  'evocacion': 'Evocación',
  'ilusion': 'Ilusión',
  'nigromancia': 'Nigromancia',
  'transmutacion': 'Transmutación',
};

String nombreNivel(int nivel) => nivel == 0 ? 'Trucos' : 'Nivel $nivel';

/// Un conjuro, tanto de un personaje como de la biblioteca: son la misma
/// ficha. En la biblioteca [personaje] va vacío y hay [clases] y [fuente].
class Conjuro {
  Conjuro({
    String? id,
    this.personaje = '',
    required this.nombre,
    this.nivel = 0,
    this.escuela = '',
    this.tiempo = '',
    this.alcance = '',
    this.componentes = '',
    this.duracion = '',
    this.concentracion = false,
    this.ritual = false,
    this.preparado = false,
    this.descripcion = '',
    this.etiquetas = '',
    this.nombreEN = '',
    this.ataqueSalvar = '',
    this.tipoDano = '',
    this.dado = '',
    this.area = '',
    this.materialNota = '',
    this.clases = '',
    this.fuente = '',
  }) : id = id ?? uid();

  factory Conjuro.deFila(Map<String, dynamic> f) => Conjuro(
    id: _id(f['ID']),
    personaje: _texto(f['Personaje']),
    nombre: _texto(f['Nombre']),
    nivel: _entero(f['Nivel']).clamp(0, 9),
    escuela: paraBuscar(_texto(f['Escuela'])),
    tiempo: _texto(f['Tiempo']),
    alcance: _texto(f['Alcance']),
    componentes: _texto(f['Componentes']),
    duracion: _texto(f['Duracion']),
    concentracion: _si(f['Concentracion']),
    ritual: _si(f['Ritual']),
    preparado: _si(f['Preparado']),
    descripcion: _texto(f['Descripcion']),
    etiquetas: _texto(f['Etiquetas']),
    nombreEN: _texto(f['NombreEN']),
    ataqueSalvar: _texto(f['AtaqueSalvar']),
    tipoDano: _texto(f['TipoDano']),
    dado: _texto(f['Dado']),
    area: _texto(f['Area']),
    materialNota: _texto(f['MaterialNota']),
    clases: _texto(f['Clases']),
    fuente: _texto(f['Fuente']),
  );

  final String id;
  String personaje;
  String nombre;

  /// 0 = truco.
  int nivel;
  String escuela;

  /// Texto libre a propósito («1 acción adicional», «60 pies», «V, S, M»):
  /// no hay nada que calcular y así se copian tal cual del manual.
  String tiempo;
  String alcance;
  String componentes;
  String duracion;
  bool concentracion;
  bool ritual;
  bool preparado;
  String descripcion;
  String etiquetas;

  /// El nombre en inglés: sirve para reconocer traducciones malas.
  String nombreEN;

  /// Lo que se lee en la mesa al lanzarlo.
  String ataqueSalvar;
  String tipoDano;
  String dado;
  String area;
  String materialNota;

  /// Solo en la biblioteca.
  String clases;
  String fuente;

  /// Una copia para dárselo a [personaje]. Copia la ficha entera, no la
  /// enlaza: borrar de la biblioteca no deja a nadie sin sus conjuros.
  Conjuro copiaPara(String personaje) => Conjuro(
    personaje: personaje,
    nombre: nombre,
    nivel: nivel,
    escuela: escuela,
    tiempo: tiempo,
    alcance: alcance,
    componentes: componentes,
    duracion: duracion,
    concentracion: concentracion,
    ritual: ritual,
    descripcion: descripcion,
    etiquetas: etiquetas,
    nombreEN: nombreEN,
    ataqueSalvar: ataqueSalvar,
    tipoDano: tipoDano,
    dado: dado,
    area: area,
    materialNota: materialNota,
  );

  Map<String, dynamic> aFila() => {
    'ID': id,
    'Personaje': personaje,
    'Nombre': nombre,
    'Nivel': nivel,
    'Escuela': escuela,
    'Tiempo': tiempo,
    'Alcance': alcance,
    'Componentes': componentes,
    'Duracion': duracion,
    'Concentracion': concentracion,
    'Ritual': ritual,
    'Preparado': preparado,
    'Descripcion': descripcion,
    'Etiquetas': etiquetas,
    'NombreEN': nombreEN,
    'AtaqueSalvar': ataqueSalvar,
    'TipoDano': tipoDano,
    'Dado': dado,
    'Area': area,
    'MaterialNota': materialNota,
  };

  /// La fila de la biblioteca, con sus columnas.
  Map<String, dynamic> aFilaDeCatalogo() => {
    'ID': id,
    'Nombre': nombre,
    'NombreEN': nombreEN,
    'Nivel': nivel,
    'Escuela': escuela,
    'Tiempo': tiempo,
    'Alcance': alcance,
    'Componentes': componentes,
    'MaterialNota': materialNota,
    'Duracion': duracion,
    'Concentracion': concentracion,
    'Ritual': ritual,
    'AtaqueSalvar': ataqueSalvar,
    'TipoDano': tipoDano,
    'Dado': dado,
    'Clases': clases,
    'Area': area,
    'Descripcion': descripcion,
    'Fuente': fuente,
  };
}

/// Los espacios de conjuro de un nivel. [usadas] son las GASTADAS, no las
/// libres: así bajar el total no deja números imposibles y el descanso
/// largo es poner [usadas] a 0.
class Ranura {
  Ranura({
    String? id,
    required this.personaje,
    required this.nivel,
    this.total = 0,
    this.usadas = 0,
  }) : id = id ?? uid();

  factory Ranura.deFila(Map<String, dynamic> f) => Ranura(
    id: _id(f['ID']),
    personaje: _texto(f['Personaje']),
    nivel: _entero(f['Nivel']),
    total: _entero(f['Total']),
    usadas: _entero(f['Usadas']),
  );

  final String id;
  String personaje;
  int nivel;
  int total;
  int usadas;

  int get libres => (total - usadas).clamp(0, total);

  Map<String, dynamic> aFila() => {
    'ID': id,
    'Personaje': personaje,
    'Nivel': nivel,
    'Total': total,
    'Usadas': usadas,
  };
}

// --- Notas ------------------------------------------------------------------

class Nota {
  Nota({
    String? id,
    required this.personaje,
    String? fecha,
    this.titulo = '',
    this.texto = '',
    this.etiquetas = '',
    this.fijada = false,
  }) : id = id ?? uid(),
       fecha = fecha ?? hoy();

  factory Nota.deFila(Map<String, dynamic> f) => Nota(
    id: _id(f['ID']),
    personaje: _texto(f['Personaje']),
    fecha: _fecha(f['Fecha']),
    titulo: _texto(f['Titulo']),
    texto: _texto(f['Texto']),
    etiquetas: _texto(f['Etiquetas']),
    fijada: _si(f['Fijada']),
  );

  final String id;
  String personaje;
  String fecha;
  String titulo;
  String texto;
  String etiquetas;
  bool fijada;

  Map<String, dynamic> aFila() => {
    'ID': id,
    'Personaje': personaje,
    'Fecha': fecha,
    'Titulo': titulo,
    'Texto': texto,
    'Etiquetas': etiquetas,
    'Fijada': fijada,
  };
}

// --- Ficha ------------------------------------------------------------------

/// Los bloques de la ficha, en el orden de la hoja de papel.
const bloquesDeFicha = [
  'Identidad',
  'Combate',
  'Atributos',
  'Tiradas de salvación',
  'Habilidades',
  'Ataques',
  'Conjuros',
  'Competencias e idiomas',
  'Rasgos y atributos',
  'Personalidad',
  'Aspecto',
  'Historia',
  'Otros',
];

/// Los campos de la ficha que la app toca por su cuenta (el resto son texto
/// libre). Tienen que llamarse igual que en la app web.
const pgMaximos = 'Puntos de golpe máximos';
const pgActuales = 'Puntos de golpe actuales';
const pgTemporales = 'Puntos de golpe temporales';
const exitosMuerte = 'Éxitos contra muerte';
const fallosMuerte = 'Fallos contra muerte';
const inspiracion = 'Inspiración';

/// Un dato de la ficha. **La ficha no calcula nada**: el valor es texto y
/// se enseña tal cual (la CA puede ser «15+1 capa»).
class DatoFicha {
  DatoFicha({
    String? id,
    required this.personaje,
    required this.bloque,
    required this.campo,
    this.valor = '',
    this.orden = 999,
    this.origen = 'mano',
  }) : id = id ?? uid();

  factory DatoFicha.deFila(Map<String, dynamic> f) {
    // Los números de la hoja llegan como «63.0»: se les quita el «.0», y
    // nada más. No se tocan los signos ni las sumas.
    var valor = _texto(f['Valor']);
    if (RegExp(r'^-?\d+\.0$').hasMatch(valor)) {
      valor = valor.substring(0, valor.length - 2);
    }
    return DatoFicha(
      id: _id(f['ID']),
      personaje: _texto(f['Personaje']),
      bloque: _texto(f['Bloque']).isEmpty ? 'Otros' : _texto(f['Bloque']),
      campo: _texto(f['Campo']),
      valor: valor,
      orden: _entero(f['Orden'], siVacio: 999),
      origen: _texto(f['Origen']).isEmpty ? 'mano' : _texto(f['Origen']),
    );
  }

  final String id;
  String personaje;
  String bloque;
  String campo;
  String valor;
  int orden;

  /// `pdf` (la trajo el importador) o `mano` (escrita o corregida a mano).
  /// Lo de mano no se pisa al volver a importar el PDF.
  String origen;

  bool get aMano => origen == 'mano';

  Map<String, dynamic> aFila() => {
    'ID': id,
    'Personaje': personaje,
    'Bloque': bloque,
    'Campo': campo,
    'Valor': valor,
    'Orden': orden,
    'Origen': origen,
  };
}

// --- Tiradas ----------------------------------------------------------------

final _separadorDeTirada = RegExp(r'\s*[·;|]\s*|\s*,\s*(?!\d)');
final _competente = RegExp(r'(^|\s)competentes?(\s|$)', caseSensitive: false);
final _numeroYResto = RegExp(r'^([+\-−]?\d+(?:[.,]\d+)?)\s*(.*)$');

/// Parte el valor de una salvación o de una habilidad en las tres cosas
/// que lleva: el modificador (que va grande), si es competente (la casilla
/// marcada) y lo anotado a mano («+1 capa»), que va aparte.
///
/// Es TOLERANTE a propósito, porque se escribe a mano y en el móvil: valen
/// «·», «;», «|» y la coma como separadores, «competente» se reconoce esté
/// donde esté, y «+6 competente +1 capa», sin separar, también se entiende.
/// No calcula nada: solo reparte lo que está escrito.
({String mod, bool competente, String extra}) partirTirada(String valor) {
  var competente = false;
  final piezas = <String>[];
  for (final trozo in valor.split(_separadorDeTirada)) {
    var x = trozo.trim();
    if (x.isEmpty) continue;
    final sin = x.replaceAll(_competente, ' ').trim();
    if (sin != x) {
      competente = true;
      x = sin;
    }
    if (x.isNotEmpty) piezas.add(x);
  }
  var mod = '';
  if (piezas.isNotEmpty) {
    final m = _numeroYResto.firstMatch(piezas.first);
    if (m != null) {
      mod = m.group(1)!;
      final resto = m.group(2)!;
      if (resto.isEmpty) {
        piezas.removeAt(0);
      } else {
        piezas[0] = resto;
      }
    } else {
      mod = piezas.removeAt(0);
    }
  }
  return (mod: mod, competente: competente, extra: piezas.join(' · '));
}

/// El nombre de una habilidad sin el «(Des)» del final, para ordenarlas
/// como en la hoja de papel en castellano.
String sinAtributo(String habilidad) =>
    habilidad.replaceFirst(RegExp(r'\s*\([^()]*\)\s*$'), '');

final _sumando = RegExp(r'([+\-−])\s*(\d+)(?![\d.,]*\d)(?!\s*d\d)');

/// Lo que suman los extras de una tirada, para cuando se tiran los dados:
/// «+1 capa · +1 anillo» → 2; «+3» → 3; «−1 maldición» → −1. Solo cuentan
/// los números con su signo delante, y no los dados («+1d4» no es un +1).
/// Es lo único que se suma en toda la ficha, y solo para proponer el
/// modificador de la tirada, que se puede cambiar antes de tirar.
/// Un número con extras detrás, como la CA o la CD de la hoja:
/// «15+1 capa» → (total 16, base 15, extra «+1 capa»). Si no empieza por
/// un número, null: se enseña tal cual.
({int total, int base, String extra})? numeroConExtras(String texto) {
  final m = RegExp(r'^\s*(\d+)\s*(.*)$').firstMatch(texto);
  if (m == null) return null;
  final base = int.parse(m.group(1)!);
  final extra = m.group(2)!.trim();
  return (total: base + sumaDeExtras(extra), base: base, extra: extra);
}

int sumaDeExtras(String extra) {
  var suma = 0;
  for (final m in _sumando.allMatches(extra)) {
    final n = int.parse(m.group(2)!);
    suma += m.group(1) == '+' ? n : -n;
  }
  return suma;
}
