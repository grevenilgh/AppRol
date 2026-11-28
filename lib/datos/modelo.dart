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
